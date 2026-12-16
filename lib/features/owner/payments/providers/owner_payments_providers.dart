import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/owner_workspace_models.dart';
import '../../../auth/providers/auth_providers.dart';
import 'owner_payments_repository.dart';

// TODO(Phase 3 - Member 3): Swap MockOwnerPaymentsRepository for FirebaseOwnerPaymentsRepository
final ownerPaymentsRepositoryProvider = Provider<OwnerPaymentsRepository>(
  (ref) => MockOwnerPaymentsRepository(),
);

final _ownerEmailProvider = Provider<String>((ref) {
  return ref.watch(authStateProvider).value?.user?.email ?? '';
});

final ownerPaymentsProvider =
    AsyncNotifierProvider<OwnerPaymentsNotifier, List<OwnerPaymentItem>>(
  OwnerPaymentsNotifier.new,
);

class OwnerPaymentsNotifier extends AsyncNotifier<List<OwnerPaymentItem>> {
  final Map<String, List<OwnerPaymentItem>> _overrides = {};

  @override
  Future<List<OwnerPaymentItem>> build() async {
    final email = ref.watch(_ownerEmailProvider);
    if (_overrides.containsKey(email)) {
      return _overrides[email]!;
    }
    return ref.watch(ownerPaymentsRepositoryProvider).getPayments(email);
  }

  Future<void> refresh() async {
    final email = ref.read(_ownerEmailProvider);
    _overrides.remove(email);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(ownerPaymentsRepositoryProvider).getPayments(email),
    );
  }

  Future<void> confirmPayment(String paymentId) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    final updated = [
      for (final p in current)
        if (p.id == paymentId)
          p.copyWith(status: OwnerPaymentStatus.confirmed, rejectionReason: '')
        else
          p,
    ];
    _overrides[email] = updated;
    state = AsyncData(updated);
  }

  Future<void> rejectPayment(String paymentId, String reason) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    final updated = [
      for (final p in current)
        if (p.id == paymentId)
          p.copyWith(
            status: OwnerPaymentStatus.rejected,
            rejectionReason: reason,
          )
        else
          p,
    ];
    _overrides[email] = updated;
    state = AsyncData(updated);
  }
}
