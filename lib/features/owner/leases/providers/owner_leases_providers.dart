import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/validators.dart';
// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import '../../../../core/models/application_model.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../properties/providers/owner_properties_providers.dart';
import 'owner_leases_repository.dart';

// TODO(Phase 3 - Member 3): Swap MockOwnerLeasesRepository for FirebaseOwnerLeasesRepository
final ownerLeasesRepositoryProvider = Provider<OwnerLeasesRepository>(
  (ref) => MockOwnerLeasesRepository(),
);

/// Active sub-tab in OwnerLeasesScreen: 0 = Active Leases, 1 = Applications, 2 = Templates.
final ownerLeasesTabProvider = StateProvider<int>((ref) => 0);

final _ownerEmailProvider = Provider<String>((ref) {
  return ref.watch(authStateProvider).value?.user?.email ?? '';
});

final ownerLeasesProvider =
    AsyncNotifierProvider<OwnerLeasesNotifier, OwnerLeasesWorkspace>(
  OwnerLeasesNotifier.new,
);

class OwnerLeasesNotifier extends AsyncNotifier<OwnerLeasesWorkspace> {
  final Map<String, OwnerLeasesWorkspace> _overrides = {};

  @override
  Future<OwnerLeasesWorkspace> build() async {
    final email = ref.watch(_ownerEmailProvider);
    if (_overrides.containsKey(email)) {
      return _overrides[email]!;
    }
    return ref.watch(ownerLeasesRepositoryProvider).getWorkspace(email);
  }

  Future<void> refresh() async {
    final email = ref.read(_ownerEmailProvider);
    _overrides.remove(email);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(ownerLeasesRepositoryProvider).getWorkspace(email),
    );
  }

  Future<String?> approveApplication(String applicationId) async {
    final user = ref.read(authStateProvider).value?.user;
    final email = user?.email ?? '';
    final ownerId = user?.id ?? email;
    final current = state.valueOrNull ?? await future;

    final idx = current.applications.indexWhere((a) => a.id == applicationId);
    if (idx == -1) return 'Application not found.';
    final app = current.applications[idx];

    final partyError =
        validateDistinctParties(ownerId: ownerId, tenantId: app.tenantId);
    if (partyError != null) return partyError;

    // NEW UPDATE (Mini Phase 2.1 Single Active Lease Safeguard)
    if (!app.canActivateNow) {
      return 'Cannot approve yet: ${app.tenantName} is on an active lease until ${app.currentLeaseEndLabel ?? 'end date'} and has not submitted 2-month vacate notice.';
    }

    final updatedApps = [
      for (final a in current.applications)
        if (a.id == applicationId)
          a.copyWith(status: OwnerApplicationStatus.approved)
        else
          a,
    ];

    final now = DateTime.now();
    final newLease = OwnerActiveLease(
      id: 'lease-${app.propertyId}',
      propertyId: app.propertyId,
      propertyTitle: '${app.propertyTitle} ${app.unitLabel}',
      address: 'Dhaka',
      tenantId: app.tenantId,
      tenantName: app.tenantName,
      tenantOccupation: app.tenantOccupation,
      tenantPhone: app.tenantPhone,
      tenantEmail: app.tenantEmail,
      tenantNid: app.nidNumber,
      monthlyRent: app.proposedRent ?? app.monthlyRent,
      securityDeposit: (app.proposedRent ?? app.monthlyRent) * 2,
      serviceCharge: 2000,
      startDate: now,
      endDate: DateTime(now.year + 1, now.month, now.day),
      paymentMethod: 'Bank Transfer / bKash',
      noticeDays: 30,
    );

    final updated = current.copyWith(
      applications: updatedApps,
      activeLeases: [newLease, ...current.activeLeases],
    );
    _overrides[email] = updated;
    state = AsyncData(updated);
    await ref
        .read(ownerPropertiesProvider.notifier)
        .markOccupied(app.propertyId, app.tenantName);
    return null;
  }

  Future<void> rejectApplication(String applicationId) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    final updated = current.copyWith(
      applications: [
        for (final a in current.applications)
          if (a.id == applicationId)
            a.copyWith(status: OwnerApplicationStatus.rejected)
          else
            a,
      ],
    );
    _overrides[email] = updated;
    state = AsyncData(updated);
  }

  Future<void> counterOfferApplication(
    String applicationId, {
    required int proposedRent,
    required String note,
  }) async {
    final user = ref.read(authStateProvider).value?.user;
    final email = user?.email ?? '';
    final ownerName = user?.fullName ?? 'Owner';
    final current = state.valueOrNull ?? await future;
    final updated = current.copyWith(
      applications: [
        for (final a in current.applications)
          if (a.id == applicationId)
            a.copyWith(
              proposedRent: proposedRent,
              negotiationNote: 'Owner counter-offer: $note',
              status: OwnerApplicationStatus.negotiating,
              messages: [
                ...a.messages,
                LeaseNegotiationMessage(
                  senderRole: 'owner',
                  senderName: ownerName,
                  message: note,
                  proposedRent: proposedRent,
                  timestampLabel: 'Just now',
                ),
              ],
            )
          else
            a,
      ],
    );
    _overrides[email] = updated;
    state = AsyncData(updated);
  }

  Future<void> markNidReviewed(String applicationId) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    final updated = current.copyWith(
      applications: [
        for (final a in current.applications)
          if (a.id == applicationId) a.copyWith(nidReviewed: true) else a,
      ],
    );
    _overrides[email] = updated;
    state = AsyncData(updated);
  }

  Future<void> addTemplate(OwnerLeaseTemplate template) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    final updated = current.copyWith(
      templates: [
        template,
        ...current.templates.where((t) => t.id != template.id),
      ],
    );
    _overrides[email] = updated;
    state = AsyncData(updated);
  }

  Future<void> updateTemplate(OwnerLeaseTemplate template) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    final updated = current.copyWith(
      templates: [
        for (final t in current.templates)
          if (t.id == template.id) template else t,
      ],
    );
    _overrides[email] = updated;
    state = AsyncData(updated);
    // NEW UPDATE (Feedback #7 - Sync edited template terms back to vacant property)
    await ref
        .read(ownerPropertiesProvider.notifier)
        .updatePropertyFromTemplate(template);
  }
}
