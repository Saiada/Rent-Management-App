import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/constants/validators.dart';
// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import '../../../../core/models/application_model.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/runtime_env.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../properties/providers/owner_properties_providers.dart';
import 'owner_leases_repository.dart';

// UPDATED SECTION (Mini Phase 3.3 - Live Firestore Owner Leases when Firebase is active)
final ownerLeasesRepositoryProvider = Provider<OwnerLeasesRepository>(
  (ref) {
    if (!isFlutterTest && FirebaseBootstrap.isReady) {
      return FirebaseOwnerLeasesRepository();
    }
    return MockOwnerLeasesRepository();
  },
);

/// Active sub-tab in OwnerLeasesScreen: 0 = Active Leases, 1 = Applications, 2 = Templates.
final ownerLeasesTabProvider = StateProvider<int>((ref) => 0);

final _ownerIdentityProvider =
    Provider<({String id, String email})>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return (id: user?.id ?? '', email: user?.email ?? '');
});

final _ownerEmailProvider = Provider<String>((ref) {
  return ref.watch(_ownerIdentityProvider).email;
});

final ownerLeasesProvider =
    AsyncNotifierProvider<OwnerLeasesNotifier, OwnerLeasesWorkspace>(
  OwnerLeasesNotifier.new,
);

class OwnerLeasesNotifier extends AsyncNotifier<OwnerLeasesWorkspace> {
  final Map<String, OwnerLeasesWorkspace> _overrides = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _appsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _agreementsSub;

  Future<OwnerLeasesWorkspace> _loadWithLiveTemplates(
    String ownerId,
    String email,
  ) async {
    final workspace = await ref
        .read(ownerLeasesRepositoryProvider)
        .getWorkspace(ownerId: ownerId, ownerEmail: email);
    final liveTemplates =
        await ref.read(ownerPropertiesRepositoryProvider).getTemplatesForOwner(
              ownerId: ownerId,
              ownerEmail: email,
            );
    if (liveTemplates.isEmpty) return workspace;
    final liveIds = liveTemplates.map((t) => t.id).toSet();
    return workspace.copyWith(
      templates: [
        ...liveTemplates,
        ...workspace.templates.where((t) => !liveIds.contains(t.id)),
      ],
    );
  }

  @override
  Future<OwnerLeasesWorkspace> build() async {
    final identity = ref.watch(_ownerIdentityProvider);
    ref.watch(ownerLeasesRepositoryProvider);
    ref.watch(ownerPropertiesRepositoryProvider);
    _appsSub?.cancel();
    _agreementsSub?.cancel();
    if (!isFlutterTest &&
        FirebaseBootstrap.isReady &&
        !isDemoAccount(identity.email) &&
        identity.id.isNotEmpty) {
      Future<void> silentReload() async {
        _overrides.remove(identity.email);
        try {
          final fresh =
              await _loadWithLiveTemplates(identity.id, identity.email);
          state = AsyncData(fresh);
        } catch (_) {}
      }

      _appsSub = FirebaseFirestore.instance
          .collection('applications')
          .where('ownerId', isEqualTo: identity.id)
          .snapshots()
          .listen((_) => silentReload());
      _agreementsSub = FirebaseFirestore.instance
          .collection('agreements')
          .where('ownerId', isEqualTo: identity.id)
          .snapshots()
          .listen((_) => silentReload());
      ref.onDispose(() {
        _appsSub?.cancel();
        _agreementsSub?.cancel();
      });
    }
    if (_overrides.containsKey(identity.email)) {
      return _overrides[identity.email]!;
    }
    return _loadWithLiveTemplates(identity.id, identity.email);
  }

  Future<void> refresh() async {
    final identity = ref.read(_ownerIdentityProvider);
    _overrides.remove(identity.email);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _loadWithLiveTemplates(identity.id, identity.email),
    );
  }

  Future<String?> approveApplication(String applicationId) async {
    final user = ref.read(authStateProvider).value?.user;
    final email = user?.email ?? '';
    final ownerId = user?.id ?? email;
    final ownerName = user?.fullName ?? 'Property Owner';
    final repo = ref.read(ownerLeasesRepositoryProvider);
    final propNotifier = ref.read(ownerPropertiesProvider.notifier);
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

    final isLiveFirebase =
        !isFlutterTest && FirebaseBootstrap.isReady && !isDemoAccount(email);
    if (!isDemoAccount(email)) {
      final repoErr = await repo.approveApplication(
        app: app,
        ownerId: ownerId,
        ownerName: ownerName,
        ownerPhone: user?.phone ?? '',
      );
      if (repoErr != null) return repoErr;
    }

    if (isLiveFirebase) {
      final updated = current.copyWith(
        applications: [
          for (final a in current.applications)
            if (a.id == applicationId)
              a.copyWith(
                status: OwnerApplicationStatus.ownerApproved,
                ownerPhone: user?.phone ?? '',
              )
            else
              a,
        ],
      );
      _overrides[email] = updated;
      state = AsyncData(updated);
      return null;
    }

    final updatedApps = [
      for (final a in current.applications)
        if (a.id == applicationId)
          a.copyWith(status: OwnerApplicationStatus.approved)
        else
          a,
    ];

    final propsList = ref.read(ownerPropertiesProvider).valueOrNull ?? const [];
    final propMatch =
        propsList.where((p) => p.id == app.propertyId).firstOrNull;
    final agreedRent = app.proposedRent ?? app.monthlyRent;
    final parsedNoticeDays = propMatch != null
        ? (int.tryParse(RegExp(r'\d+')
                    .firstMatch(propMatch.noticePeriod)
                    ?.group(0) ??
                '') ??
            2) *
            30
        : 60;
    final parsedDurationMonths = propMatch != null
        ? (int.tryParse(RegExp(r'\d+')
                    .firstMatch(propMatch.minLeaseDuration)
                    ?.group(0) ??
                '') ??
            12)
        : 12;

    final now = DateTime.now();
    final newLease = OwnerActiveLease(
      id: 'lease-${app.propertyId}',
      propertyId: app.propertyId,
      propertyTitle: '${app.propertyTitle} ${app.unitLabel}'.trim(),
      address: propMatch?.address ?? 'Dhaka',
      tenantId: app.tenantId,
      tenantName: app.tenantName,
      tenantOccupation: app.tenantOccupation,
      tenantPhone: app.tenantPhone,
      tenantEmail: app.tenantEmail,
      tenantNid: app.nidNumber,
      monthlyRent: agreedRent,
      securityDeposit: propMatch?.securityDeposit ?? agreedRent * 2,
      serviceCharge: propMatch?.serviceCharge ?? 2000,
      startDate: now,
      endDate: DateTime(now.year, now.month + parsedDurationMonths, now.day),
      paymentMethod: 'Bank Transfer / bKash',
      noticeDays: parsedNoticeDays,
    );

    final updated = current.copyWith(
      applications: updatedApps,
      activeLeases: [newLease, ...current.activeLeases],
    );
    _overrides[email] = updated;
    state = AsyncData(updated);
    await propNotifier.markOccupied(app.propertyId, app.tenantName);
    return null;
  }

  Future<void> rejectApplication(String applicationId) async {
    final email = ref.read(_ownerEmailProvider);
    final repo = ref.read(ownerLeasesRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    if (!isDemoAccount(email)) {
      await repo.rejectApplication(applicationId);
    }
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
    bool sharePhone = false,
  }) async {
    final user = ref.read(authStateProvider).value?.user;
    final email = user?.email ?? '';
    final ownerName = user?.fullName ?? 'Owner';
    final sharedPhone = sharePhone ? (user?.phone ?? '').trim() : '';
    final repo = ref.read(ownerLeasesRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    if (!isDemoAccount(email)) {
      await repo.counterOfferApplication(
        applicationId: applicationId,
        proposedRent: proposedRent,
        note: note,
        ownerName: ownerName,
        ownerPhone: sharedPhone.isNotEmpty ? sharedPhone : null,
      );
    }
    final updated = current.copyWith(
      applications: [
        for (final a in current.applications)
          if (a.id == applicationId)
            a.copyWith(
              proposedRent: proposedRent,
              negotiationNote: 'Owner counter-offer: $note',
              status: OwnerApplicationStatus.negotiating,
              ownerPhone: sharedPhone.isNotEmpty ? sharedPhone : a.ownerPhone,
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

  Future<void> sendOwnerMessage(
    String applicationId, {
    required String message,
    int? proposedRent,
    bool sharePhone = false,
  }) async {
    final user = ref.read(authStateProvider).value?.user;
    final email = user?.email ?? '';
    final ownerName = user?.fullName ?? 'Owner';
    final sharedPhone = sharePhone ? (user?.phone ?? '').trim() : '';
    final repo = ref.read(ownerLeasesRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    if (!isDemoAccount(email)) {
      await repo.sendOwnerMessage(
        applicationId: applicationId,
        message: message,
        proposedRent: proposedRent,
        ownerName: ownerName,
        ownerPhone: sharedPhone.isNotEmpty ? sharedPhone : null,
      );
    }
    final updated = current.copyWith(
      applications: [
        for (final a in current.applications)
          if (a.id == applicationId)
            a.copyWith(
              proposedRent: proposedRent ?? a.proposedRent,
              negotiationNote: proposedRent != null
                  ? 'Owner counter-offer: $message'
                  : message,
              status: a.status == OwnerApplicationStatus.pending ||
                      proposedRent != null
                  ? OwnerApplicationStatus.negotiating
                  : a.status,
              ownerPhone: sharedPhone.isNotEmpty ? sharedPhone : a.ownerPhone,
              messages: [
                ...a.messages,
                LeaseNegotiationMessage(
                  senderRole: 'owner',
                  senderName: ownerName,
                  message: message,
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

  Future<void> acceptVacateNotice(
    String agreementId, {
    DateTime? updatedEndDate,
  }) async {
    final email = ref.read(_ownerEmailProvider);
    final repo = ref.read(ownerLeasesRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    if (!isDemoAccount(email)) {
      await repo.acceptVacateNotice(
        agreementId: agreementId,
        updatedEndDate: updatedEndDate,
      );
    }
    final updated = current.copyWith(
      activeLeases: [
        for (final l in current.activeLeases)
          if (l.id == agreementId)
            l.copyWith(
              vacateNoticeSubmitted: true,
              vacateAcceptedByOwner: true,
              endDate: updatedEndDate ?? l.endDate,
            )
          else
            l,
      ],
    );
    _overrides[email] = updated;
    state = AsyncData(updated);
  }

  Future<void> completeLeaseHandover(OwnerActiveLease lease) async {
    final email = ref.read(_ownerEmailProvider);
    final repo = ref.read(ownerLeasesRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    if (!isDemoAccount(email)) {
      await repo.completeLeaseHandover(
        agreementId: lease.id,
        propertyId: lease.propertyId,
        tenantId: lease.tenantId,
      );
    }
    final updated = current.copyWith(
      activeLeases: current.activeLeases.where((l) => l.id != lease.id).toList(),
    );
    _overrides[email] = updated;
    state = AsyncData(updated);
    ref.invalidate(ownerPropertiesProvider);
  }

  Future<void> markNidReviewed(String applicationId) async {
    final email = ref.read(_ownerEmailProvider);
    final repo = ref.read(ownerLeasesRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    if (!isDemoAccount(email)) {
      await repo.markNidReviewed(applicationId);
    }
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
    final propNotifier = ref.read(ownerPropertiesProvider.notifier);
    final updated = current.copyWith(
      templates: [
        for (final t in current.templates)
          if (t.id == template.id) template else t,
      ],
    );
    _overrides[email] = updated;
    state = AsyncData(updated);
    // NEW UPDATE (Feedback #7 - Sync edited template terms back to vacant property)
    await propNotifier.updatePropertyFromTemplate(template);
  }
}
