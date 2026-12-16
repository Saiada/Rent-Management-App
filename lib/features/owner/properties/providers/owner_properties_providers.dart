import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/runtime_env.dart';
import '../../../auth/providers/auth_providers.dart';
import 'owner_properties_repository.dart';

// UPDATED SECTION (Mini Phase 3.2 - Live Firestore Owner Properties when Firebase is active)
final ownerPropertiesRepositoryProvider = Provider<OwnerPropertiesRepository>(
  (ref) {
    if (!isFlutterTest && FirebaseBootstrap.isReady) {
      return FirebaseOwnerPropertiesRepository();
    }
    return MockOwnerPropertiesRepository();
  },
);

final ownerPropertyFilterProvider = StateProvider<String>((ref) => 'All');
final ownerPropertySearchProvider = StateProvider<String>((ref) => '');

final _ownerKeyProvider =
    Provider<({String id, String email})>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return (id: user?.id ?? '', email: user?.email ?? '');
});

final ownerPropertiesProvider =
    AsyncNotifierProvider<OwnerPropertiesNotifier, List<OwnerPropertyItem>>(
  OwnerPropertiesNotifier.new,
);

class OwnerPropertiesNotifier extends AsyncNotifier<List<OwnerPropertyItem>> {
  final Map<String, List<OwnerPropertyItem>> _addedByOwner = {};
  final Map<String, Map<String, String>> _occupiedByOwner = {};
  // NEW UPDATE (Feedback #7 - Sync Vacant Property when Owner Edits Template)
  final Map<String, Map<String, OwnerLeaseTemplate>> _templateOverrides = {};

  List<OwnerPropertyItem> _merge(
    String email,
    List<OwnerPropertyItem> base,
  ) {
    final added = _addedByOwner[email] ?? const [];
    final addedIds = added.map((e) => e.id).toSet();
    final occupiedMap = _occupiedByOwner[email] ?? const <String, String>{};
    final tplMap =
        _templateOverrides[email] ?? const <String, OwnerLeaseTemplate>{};
    final combined = [
      ...added,
      ...base.where((e) => !addedIds.contains(e.id)),
    ];
    return combined.map((p) {
      final tenantName = occupiedMap[p.id];
      var next = tenantName != null
          ? p.copyWith(
              occupied: true,
              tenantName: tenantName,
              statusNote: 'Active Lease',
            )
          : p;
      final tpl = tplMap[p.id];
      if (!next.occupied && tpl != null) {
        final noticeMonths = (tpl.noticeDays / 30).round().clamp(1, 12);
        next = next.copyWith(
          monthlyRent: tpl.monthlyRent,
          securityDeposit: tpl.securityDeposit,
          serviceCharge: tpl.serviceCharge,
          minLeaseDuration: '${tpl.leaseDurationMonths} Months',
          noticePeriod:
              '$noticeMonths ${noticeMonths == 1 ? 'Month' : 'Months'}',
        );
      }
      return next;
    }).toList();
  }

  @override
  Future<List<OwnerPropertyItem>> build() async {
    final ownerKey = ref.watch(_ownerKeyProvider);
    final base = await ref.watch(ownerPropertiesRepositoryProvider).getProperties(
          ownerId: ownerKey.id,
          ownerEmail: ownerKey.email,
        );
    return _merge(ownerKey.email, base);
  }

  Future<void> refresh() async {
    final ownerKey = ref.read(_ownerKeyProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final base = await ref
          .read(ownerPropertiesRepositoryProvider)
          .getProperties(
            ownerId: ownerKey.id,
            ownerEmail: ownerKey.email,
          );
      return _merge(ownerKey.email, base);
    });
  }

  Future<void> addProperty(
    OwnerPropertyItem item, {
    OwnerLeaseTemplate? template,
  }) async {
    final user = ref.read(authStateProvider).value?.user;
    final email = user?.email ?? '';
    final ownerId = user?.id ?? email;
    final repo = ref.read(ownerPropertiesRepositoryProvider);
    final current = state.valueOrNull ?? await future;

    await repo.saveProperty(
      property: item,
      ownerId: ownerId,
      ownerName: user?.fullName ?? 'Property Owner',
      ownerEmail: email,
      ownerPhone: user?.phone ?? '',
      ownerRating: user?.avgRating ?? 0.0,
      ownerRatingCount: user?.ratingCount ?? 0,
      template: template,
    );

    final list = _addedByOwner.putIfAbsent(email, () => []);
    list.removeWhere((p) => p.id == item.id);
    list.insert(0, item);
    state = AsyncData(_merge(email, current));
  }

  Future<void> markOccupied(String propertyId, String tenantName) async {
    final email = ref.read(_ownerKeyProvider).email;
    final repo = ref.read(ownerPropertiesRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    await repo.markPropertyOccupied(
      propertyId: propertyId,
      tenantName: tenantName,
    );
    _occupiedByOwner.putIfAbsent(email, () => {})[propertyId] = tenantName;
    state = AsyncData(_merge(email, current));
  }

  // NEW UPDATE (Feedback #7 - Sync Vacant Property when Owner Edits Template)
  Future<void> updatePropertyFromTemplate(OwnerLeaseTemplate tpl) async {
    final email = ref.read(_ownerKeyProvider).email;
    final repo = ref.read(ownerPropertiesRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    await repo.updateTemplateForVacantProperty(template: tpl);
    _templateOverrides.putIfAbsent(email, () => {})[tpl.propertyId] = tpl;
    state = AsyncData(_merge(email, current));
  }
}
