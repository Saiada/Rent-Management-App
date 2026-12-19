import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/application_model.dart';
import '../../../../core/models/tenant_history_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/runtime_env.dart';
import '../../../auth/providers/auth_providers.dart';
<<<<<<< HEAD
import '../../browse_properties/providers/browse_providers.dart';
import '../../tenant_dashboard/providers/dashboard_providers.dart';
=======
>>>>>>> parent of 9bcdfe7 (Samia 2)
import 'tenant_history_repository.dart';

// UPDATED SECTION (Mini Phase 3.3 - Live Firestore Tenant History when Firebase is active)
final tenantHistoryRepositoryProvider = Provider<TenantHistoryRepository>(
  (ref) {
    if (!isFlutterTest && FirebaseBootstrap.isReady) {
      return FirebaseTenantHistoryRepository();
    }
    return MockTenantHistoryRepository();
  },
);

final _historyScopeProvider = Provider<({String id, String email})>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return (id: user?.id ?? 'tenant-demo-001', email: user?.email ?? '');
});

final historyTenantIdProvider = Provider<String>((ref) {
  return ref.watch(_historyScopeProvider).id;
});

// NEW UPDATE (Feedback #4 - Open Tenant History directly on Requested Lease tab from notifications)
final tenantHistoryTabProvider = StateProvider<int>((ref) => 0);

// NEW UPDATE (Feedback #4 - Session store surviving AsyncNotifier rebuilds)
class TenantHistorySessionStore {
  final Map<String, List<RequestedLeaseItem>> addedByTenant = {};
  final Map<String, Set<String>> cancelledByTenant = {};
  final Map<String, bool> vacateNoticeByTenant = {};
  final Map<String, Set<String>> acceptedCounterByTenant = {};
  final Map<String, Map<String, List<LeaseNegotiationMessage>>>
      extraMessagesByTenant = {};
  final Map<String, Map<String, bool>> sharePhoneOverrideByTenant = {};
}

final tenantHistorySessionStoreProvider = Provider<TenantHistorySessionStore>(
  (ref) => TenantHistorySessionStore(),
);

final tenantHistoryProvider =
    AsyncNotifierProvider<TenantHistoryNotifier, TenantHistoryData>(
  TenantHistoryNotifier.new,
);

class TenantHistoryNotifier extends AsyncNotifier<TenantHistoryData> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _appsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _agreementsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _paymentsSub;

  TenantHistorySessionStore get _session =>
      ref.read(tenantHistorySessionStoreProvider);

  TenantHistoryData _applySessionChanges(
    String tenantId,
    TenantHistoryData base,
  ) {
    final added = _session.addedByTenant[tenantId] ?? const [];
    final addedIds = added.map((e) => e.id).toSet();
    final cancelled = _session.cancelledByTenant[tenantId] ?? const <String>{};
    final acceptedCounter =
        _session.acceptedCounterByTenant[tenantId] ?? const <String>{};
    final extraMsgs = _session.extraMessagesByTenant[tenantId] ?? const {};
    final phoneOverrides =
        _session.sharePhoneOverrideByTenant[tenantId] ?? const {};
    final vacateSubmitted =
        _session.vacateNoticeByTenant[tenantId] ?? base.vacateNoticeSubmitted;
    final combined = [
      ...added,
      ...base.requestedLeases.where((e) => !addedIds.contains(e.id)),
    ];
    final updated = combined.map((item) {
      final appendedMsgs =
          extraMsgs[item.id] ?? const <LeaseNegotiationMessage>[];
      final mergedMsgs = appendedMsgs.isEmpty
          ? item.messages
          : [...item.messages, ...appendedMsgs];
      final sharePhone =
          phoneOverrides[item.id] ?? item.sharePhoneBeforeApproval;
      final baseWithThread = appendedMsgs.isEmpty &&
              !phoneOverrides.containsKey(item.id)
          ? item
          : item.copyWith(
              messages: mergedMsgs,
              sharePhoneBeforeApproval: sharePhone,
              status: appendedMsgs.isNotEmpty
                  ? LeaseRequestStatus.negotiating
                  : item.status,
              note: appendedMsgs.isNotEmpty
                  ? appendedMsgs.last.message
                  : item.note,
            );
      if (cancelled.contains(item.id)) {
        return baseWithThread.copyWith(status: LeaseRequestStatus.cancelled);
      }
      if (acceptedCounter.contains(item.id)) {
        return baseWithThread.copyWith(
          status: LeaseRequestStatus.approved,
          note:
              'Counter-offer accepted (${item.counterOfferNote ?? 'Updated terms'}) • Move-in: ${item.requestedMoveInMonth}',
        );
      }
      return baseWithThread;
    }).toList();
    return base.copyWith(
      requestedLeases: updated,
      vacateNoticeSubmitted: vacateSubmitted,
    );
  }

  @override
  Future<TenantHistoryData> build() async {
    final scope = ref.watch(_historyScopeProvider);
    ref.watch(tenantHistorySessionStoreProvider);
    final repo = ref.watch(tenantHistoryRepositoryProvider);
    _appsSub?.cancel();
    _agreementsSub?.cancel();
    _paymentsSub?.cancel();
    if (!isFlutterTest &&
        FirebaseBootstrap.isReady &&
        !isDemoAccount(scope.email) &&
        scope.id.isNotEmpty) {
      Future<void> silentReload() async {
        try {
          final latest = await repo.getHistory(scope.id, email: scope.email);
          state = AsyncData(_applySessionChanges(scope.id, latest));
        } catch (_) {}
      }

      final db = FirebaseFirestore.instance;
      _appsSub = db
          .collection('applications')
          .where('tenantId', isEqualTo: scope.id)
          .snapshots()
          .listen((_) => silentReload());
      _agreementsSub = db
          .collection('agreements')
          .where('tenantId', isEqualTo: scope.id)
          .snapshots()
          .listen((_) => silentReload());
      _paymentsSub = db
          .collection('payments')
          .where('tenantId', isEqualTo: scope.id)
          .snapshots()
          .listen((_) => silentReload());
      ref.onDispose(() {
        _appsSub?.cancel();
        _agreementsSub?.cancel();
        _paymentsSub?.cancel();
      });
    }
    final data = await repo.getHistory(scope.id, email: scope.email);
    return _applySessionChanges(scope.id, data);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final scope = ref.read(_historyScopeProvider);
    state = await AsyncValue.guard(() async {
      final data = await ref
          .read(tenantHistoryRepositoryProvider)
          .getHistory(scope.id, email: scope.email);
      return _applySessionChanges(scope.id, data);
    });
  }

  // NEW UPDATE (Requested Lease Panel — Multi-Apply Support)
  Future<void> addRequestedLease(RequestedLeaseItem item) async {
    final user = ref.read(authStateProvider).value?.user;
    final tenantId = user?.id ?? 'tenant-demo-001';
    final repo = ref.read(tenantHistoryRepositoryProvider);
    TenantHistoryData current;
    try {
      current = state.valueOrNull ?? await future;
    } catch (_) {
      current = const TenantHistoryData();
    }
    final active = current.activeLease;
    final endLabel = active == null
        ? null
        : '${active.leaseEnd.day}/${active.leaseEnd.month}/${active.leaseEnd.year}';

    await repo.submitApplication(
      item: item,
      tenantId: tenantId,
      tenantName: user?.fullName ?? 'Tenant',
      tenantEmail: user?.email ?? '',
      tenantPhone: user?.phone ?? '',
      tenantNid: user?.nid?.nidNumber ?? '',
      tenantRating: user?.avgRating ?? 4.8,
      hasCurrentActiveLease: active != null,
      currentLeaseEndLabel: endLabel,
      vacateNoticeSubmitted: current.vacateNoticeSubmitted,
    );

    final list = _session.addedByTenant.putIfAbsent(tenantId, () => []);
    list.removeWhere((e) => e.id == item.id);
    list.insert(0, item);
    state = AsyncData(_applySessionChanges(tenantId, current));
  }

  // NEW UPDATE (Requested Lease Panel — Cancel Lease Request)
  Future<void> cancelRequestedLease(String requestId) async {
    final tenantId = ref.read(historyTenantIdProvider);
    final repo = ref.read(tenantHistoryRepositoryProvider);
    TenantHistoryData current;
    try {
      current = state.valueOrNull ?? await future;
    } catch (_) {
      current = const TenantHistoryData();
    }
    await repo.cancelApplication(requestId: requestId, tenantId: tenantId);
    _session.cancelledByTenant
        .putIfAbsent(tenantId, () => <String>{})
        .add(requestId);
    state = AsyncData(_applySessionChanges(tenantId, current));
  }

  // NEW UPDATE (Mini Phase 2.1 — Submit 2-Month Vacate Notice)
  Future<void> submitVacateNotice() async {
    final tenantId = ref.read(historyTenantIdProvider);
    final repo = ref.read(tenantHistoryRepositoryProvider);
    TenantHistoryData current;
    try {
      current = state.valueOrNull ?? await future;
    } catch (_) {
      current = const TenantHistoryData();
    }
    await repo.submitVacateNotice(tenantId);
    _session.vacateNoticeByTenant[tenantId] = true;
    state = AsyncData(_applySessionChanges(tenantId, current));
  }

  Future<String?> confirmApprovedLease(String requestId) async {
    final user = ref.read(authStateProvider).value?.user;
    final tenantId = user?.id ?? 'tenant-demo-001';
    final repo = ref.read(tenantHistoryRepositoryProvider);
    TenantHistoryData current;
    try {
      current = state.valueOrNull ?? await future;
    } catch (_) {
      current = const TenantHistoryData();
    }
    if (current.activeLease != null && !current.vacateNoticeSubmitted) {
      return 'One Active Lease Rule: Please submit your 2-month Notice to Vacate on your current active lease (${current.activeLease!.title}) before confirming a new lease.';
    }
    final err = await repo.confirmOwnerApproval(
      requestId: requestId,
      tenantId: tenantId,
      tenantName: user?.fullName ?? 'Tenant',
      tenantEmail: user?.email ?? '',
      tenantPhone: user?.phone ?? '',
      tenantNid: user?.nid?.nidNumber ?? '',
    );
    if (err != null) return err;
    _session.acceptedCounterByTenant
        .putIfAbsent(tenantId, () => <String>{})
        .add(requestId);
    state = AsyncData(_applySessionChanges(tenantId, current));
    await refresh();
    ref.invalidate(tenantDashboardProvider);
    ref.invalidate(browsePropertiesProvider);
    return null;
  }

  Future<void> declineApprovedLease(String requestId) async {
    final tenantId = ref.read(historyTenantIdProvider);
    final repo = ref.read(tenantHistoryRepositoryProvider);
    TenantHistoryData current;
    try {
      current = state.valueOrNull ?? await future;
    } catch (_) {
      current = const TenantHistoryData();
    }
    await repo.declineOwnerApproval(requestId: requestId, tenantId: tenantId);
    _session.cancelledByTenant
        .putIfAbsent(tenantId, () => <String>{})
        .add(requestId);
    state = AsyncData(_applySessionChanges(tenantId, current));
  }

  // NEW UPDATE (Mini Phase 2.1 — Accept Owner Counter-Offer with One Active Lease Gate)
  /// Returns null if accepted, or a human-readable block reason when the
  /// One Active Lease Rule prevents accepting without a vacate notice.
  Future<String?> acceptCounterOffer(String requestId) async {
    final user = ref.read(authStateProvider).value?.user;
    final tenantId = user?.id ?? 'tenant-demo-001';
    final repo = ref.read(tenantHistoryRepositoryProvider);
    TenantHistoryData current;
    try {
      current = state.valueOrNull ?? await future;
    } catch (_) {
      current = const TenantHistoryData();
    }
    if (current.activeLease != null && !current.vacateNoticeSubmitted) {
      return 'One Active Lease Rule: Please submit your 2-month Notice to Vacate on your current active lease (${current.activeLease!.title}) before accepting a new lease counter-offer.';
    }
    final err = await repo.acceptCounterOffer(
      requestId: requestId,
      tenantId: tenantId,
      tenantName: user?.fullName ?? 'Tenant',
      tenantEmail: user?.email ?? '',
      tenantPhone: user?.phone ?? '',
      tenantNid: user?.nid?.nidNumber ?? '',
    );
    if (err != null) return err;
    _session.acceptedCounterByTenant
        .putIfAbsent(tenantId, () => <String>{})
        .add(requestId);
    state = AsyncData(_applySessionChanges(tenantId, current));
<<<<<<< HEAD
    await refresh();
    ref.invalidate(tenantDashboardProvider);
    ref.invalidate(browsePropertiesProvider);
=======
>>>>>>> parent of 9bcdfe7 (Samia 2)
    return null;
  }

  // NEW UPDATE (Mini Phase 4.1 — Reply in Negotiation Thread & Safe Phone Toggle)
  Future<void> replyToNegotiation({
    required String requestId,
    required String message,
    int? proposedRent,
    bool? sharePhone,
  }) async {
    final user = ref.read(authStateProvider).value?.user;
    final tenantId = user?.id ?? 'tenant-demo-001';
    final tenantName = user?.fullName ?? 'Tenant';
    final repo = ref.read(tenantHistoryRepositoryProvider);
    TenantHistoryData current;
    try {
      current = state.valueOrNull ?? await future;
    } catch (_) {
      current = const TenantHistoryData();
    }
    final msg = LeaseNegotiationMessage(
      senderRole: 'tenant',
      senderName: tenantName,
      message: message,
      proposedRent: proposedRent,
      timestampLabel: 'Just now',
    );
    await repo.replyToApplication(
      requestId: requestId,
      tenantId: tenantId,
      message: msg,
      proposedRent: proposedRent,
      sharePhoneBeforeApproval: sharePhone,
    );
    final msgMap =
        _session.extraMessagesByTenant.putIfAbsent(tenantId, () => {});
    msgMap.putIfAbsent(requestId, () => []).add(msg);
    if (sharePhone != null) {
      _session.sharePhoneOverrideByTenant
          .putIfAbsent(tenantId, () => {})[requestId] = sharePhone;
    }
    state = AsyncData(_applySessionChanges(tenantId, current));
  }
}
