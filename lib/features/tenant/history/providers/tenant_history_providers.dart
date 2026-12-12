import 'package:flutter_riverpod/flutter_riverpod.dart';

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

final tenantHistoryProvider =
    AsyncNotifierProvider<TenantHistoryNotifier, TenantHistoryData>(
  TenantHistoryNotifier.new,
);

class TenantHistoryNotifier extends AsyncNotifier<TenantHistoryData> {
  // NEW UPDATE (Requested Lease Panel)
  final Map<String, List<RequestedLeaseItem>> _addedByTenant = {};
  final Map<String, Set<String>> _cancelledByTenant = {};

  TenantHistoryData _applySessionChanges(
    String tenantId,
    TenantHistoryData base,
  ) {
    final added = _addedByTenant[tenantId] ?? const [];
    final addedIds = added.map((e) => e.id).toSet();
    final cancelled = _cancelledByTenant[tenantId] ?? const <String>{};
    final combined = [
      ...added,
      ...base.requestedLeases.where((e) => !addedIds.contains(e.id)),
    ];
    final updated = combined
        .map((item) => cancelled.contains(item.id)
            ? item.copyWith(status: LeaseRequestStatus.cancelled)
            : item)
        .toList();
    return base.copyWith(requestedLeases: updated);
  }

  @override
  Future<TenantHistoryData> build() async {
    final tenantId = ref.watch(historyTenantIdProvider);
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
    final list = _addedByTenant.putIfAbsent(tenantId, () => []);
    list.removeWhere((e) => e.id == item.id);
    list.insert(0, item);
    state = AsyncData(_applySessionChanges(tenantId, current));
  }

  // NEW UPDATE (Requested Lease Panel — Cancel Lease Request)
  Future<void> cancelRequestedLease(String requestId) async {
    final tenantId = ref.read(historyTenantIdProvider);
    final current = state.valueOrNull ?? await future;
    _cancelledByTenant.putIfAbsent(tenantId, () => <String>{}).add(requestId);
    state = AsyncData(_applySessionChanges(tenantId, current));
  }
}