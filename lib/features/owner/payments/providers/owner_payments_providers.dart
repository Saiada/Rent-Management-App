import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/runtime_env.dart';
import '../../../auth/providers/auth_providers.dart';
import 'owner_payments_repository.dart';

// UPDATED SECTION (Mini Phase 3.4 - Live Firestore Owner Payments when Firebase is active)
final ownerPaymentsRepositoryProvider = Provider<OwnerPaymentsRepository>(
  (ref) {
    if (!isFlutterTest && FirebaseBootstrap.isReady) {
      return FirebaseOwnerPaymentsRepository();
    }
    return MockOwnerPaymentsRepository();
  },
);

final _ownerPaymentsScopeProvider =
    Provider<({String id, String email})>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return (id: user?.id ?? '', email: user?.email ?? '');
});

final ownerPaymentsProvider =
    AsyncNotifierProvider<OwnerPaymentsNotifier, List<OwnerPaymentItem>>(
  OwnerPaymentsNotifier.new,
);

class OwnerPaymentsNotifier extends AsyncNotifier<List<OwnerPaymentItem>> {
  final Map<String, List<OwnerPaymentItem>> _overrides = {};

  @override
  Future<List<OwnerPaymentItem>> build() async {
    final scope = ref.watch(_ownerPaymentsScopeProvider);
    ref.watch(ownerPaymentsRepositoryProvider);
    if (_overrides.containsKey(scope.email)) {
      return _overrides[scope.email]!;
    }
    return ref.read(ownerPaymentsRepositoryProvider).getPayments(
          ownerId: scope.id,
          ownerEmail: scope.email,
        );
  }

  Future<void> refresh() async {
    final scope = ref.read(_ownerPaymentsScopeProvider);
    _overrides.remove(scope.email);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(ownerPaymentsRepositoryProvider).getPayments(
            ownerId: scope.id,
            ownerEmail: scope.email,
          ),
    );
  }

  Future<void> confirmPayment(String paymentId) async {
    final email = ref.read(_ownerPaymentsScopeProvider).email;
    final repo = ref.read(ownerPaymentsRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    if (!isDemoAccount(email)) {
      await repo.confirmPayment(paymentId);
    }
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
    final email = ref.read(_ownerPaymentsScopeProvider).email;
    final repo = ref.read(ownerPaymentsRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    if (!isDemoAccount(email)) {
      await repo.rejectPayment(paymentId, reason);
    }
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
