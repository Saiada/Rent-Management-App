import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/owner_workspace_models.dart';
import '../../../auth/providers/auth_providers.dart';
import 'owner_properties_repository.dart';

// TODO(Phase 3 - Member 3): Swap MockOwnerPropertiesRepository for FirebaseOwnerPropertiesRepository
final ownerPropertiesRepositoryProvider = Provider<OwnerPropertiesRepository>(
  (ref) => MockOwnerPropertiesRepository(),
);

final ownerPropertyFilterProvider = StateProvider<String>((ref) => 'All');
final ownerPropertySearchProvider = StateProvider<String>((ref) => '');

final _ownerEmailProvider = Provider<String>((ref) {
  return ref.watch(authStateProvider).value?.user?.email ?? '';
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
    final tplMap = _templateOverrides[email] ?? const <String, OwnerLeaseTemplate>{};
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
    final email = ref.watch(_ownerEmailProvider);
    final base =
        await ref.watch(ownerPropertiesRepositoryProvider).getProperties(email);
    return _merge(email, base);
  }

  Future<void> refresh() async {
    final email = ref.read(_ownerEmailProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final base =
          await ref.read(ownerPropertiesRepositoryProvider).getProperties(email);
      return _merge(email, base);
    });
  }

  Future<void> addProperty(OwnerPropertyItem item) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    final list = _addedByOwner.putIfAbsent(email, () => []);
    list.removeWhere((p) => p.id == item.id);
    list.insert(0, item);
    state = AsyncData(_merge(email, current));
  }

  Future<void> markOccupied(String propertyId, String tenantName) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    _occupiedByOwner.putIfAbsent(email, () => {})[propertyId] = tenantName;
    state = AsyncData(_merge(email, current));
  }

  // NEW UPDATE (Feedback #7 - Sync Vacant Property when Owner Edits Template)
  Future<void> updatePropertyFromTemplate(OwnerLeaseTemplate tpl) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    _templateOverrides.putIfAbsent(email, () => {})[tpl.propertyId] = tpl;
    state = AsyncData(_merge(email, current));
  }
}
