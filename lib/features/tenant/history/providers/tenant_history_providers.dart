import 'package:flutter_riverpod/flutter_riverpod.dart';

// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import '../../../../core/models/application_model.dart';
import '../../../../core/models/tenant_history_models.dart';
import '../../../auth/providers/auth_providers.dart';
import 'tenant_history_repository.dart';

// When Firebase is ready: swap the mock here. ONLY change needed.
final tenantHistoryRepositoryProvider = Provider<TenantHistoryRepository>(
  (ref) => MockTenantHistoryRepository(),
);

final historyTenantIdProvider = Provider<String>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return user?.id ?? 'tenant-demo-001';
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
    final tenantId = ref.watch(historyTenantIdProvider);
    ref.watch(tenantHistorySessionStoreProvider);
    final repo = ref.watch(tenantHistoryRepositoryProvider);
    final data = await repo.getHistory(tenantId);
    return _applySessionChanges(tenantId, data);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final tenantId = ref.read(historyTenantIdProvider);
    state = await AsyncValue.guard(() async {
      final data =
          await ref.read(tenantHistoryRepositoryProvider).getHistory(tenantId);
      return _applySessionChanges(tenantId, data);
    });
  }

  // NEW UPDATE (Requested Lease Panel — Multi-Apply Support)
  Future<void> addRequestedLease(RequestedLeaseItem item) async {
    final tenantId = ref.read(historyTenantIdProvider);
    final current = state.valueOrNull ?? await future;
    final list = _session.addedByTenant.putIfAbsent(tenantId, () => []);
    list.removeWhere((e) => e.id == item.id);
    list.insert(0, item);
    state = AsyncData(_applySessionChanges(tenantId, current));
  }

  // NEW UPDATE (Requested Lease Panel — Cancel Lease Request)
  Future<void> cancelRequestedLease(String requestId) async {
    final tenantId = ref.read(historyTenantIdProvider);
    final current = state.valueOrNull ?? await future;
    _session.cancelledByTenant
        .putIfAbsent(tenantId, () => <String>{})
        .add(requestId);
    state = AsyncData(_applySessionChanges(tenantId, current));
  }

  // NEW UPDATE (Mini Phase 2.1 — Submit 2-Month Vacate Notice)
  Future<void> submitVacateNotice() async {
    final tenantId = ref.read(historyTenantIdProvider);
    final current = state.valueOrNull ?? await future;
    _session.vacateNoticeByTenant[tenantId] = true;
    state = AsyncData(_applySessionChanges(tenantId, current));
  }

  // NEW UPDATE (Mini Phase 2.1 — Accept Owner Counter-Offer with One Active Lease Gate)
  /// Returns null if accepted, or a human-readable block reason when the
  /// One Active Lease Rule prevents accepting without a vacate notice.
  Future<String?> acceptCounterOffer(String requestId) async {
    final tenantId = ref.read(historyTenantIdProvider);
    final current = state.valueOrNull ?? await future;
    if (current.activeLease != null && !current.vacateNoticeSubmitted) {
      return 'One Active Lease Rule: Please submit your 2-month Notice to Vacate on your current active lease (${current.activeLease!.title}) before accepting a new lease counter-offer.';
    }
    _session.acceptedCounterByTenant
        .putIfAbsent(tenantId, () => <String>{})
        .add(requestId);
    state = AsyncData(_applySessionChanges(tenantId, current));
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
    final current = state.valueOrNull ?? await future;
    final msgMap = _session.extraMessagesByTenant.putIfAbsent(tenantId, () => {});
    msgMap.putIfAbsent(requestId, () => []).add(
          LeaseNegotiationMessage(
            senderRole: 'tenant',
            senderName: tenantName,
            message: message,
            proposedRent: proposedRent,
            timestampLabel: 'Just now',
          ),
        );
    if (sharePhone != null) {
      _session.sharePhoneOverrideByTenant
          .putIfAbsent(tenantId, () => {})[requestId] = sharePhone;
    }
    state = AsyncData(_applySessionChanges(tenantId, current));
  }
}
