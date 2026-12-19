import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/payment_submission_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/runtime_env.dart';
import '../../../auth/providers/auth_providers.dart';
import 'payment_submission_repository.dart';

// UPDATED SECTION (Mini Phase 3.4 - Live Firestore Payments when Firebase is active)
final _paymentUserScopeProvider =
    Provider<({String id, String name, String email})>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return (
    id: user?.id ?? '',
    name: user?.fullName ?? 'Tenant',
    email: user?.email ?? '',
  );
});

final paymentSubmissionRepositoryProvider =
    Provider<PaymentSubmissionRepository>((ref) {
  final scope = ref.watch(_paymentUserScopeProvider);
  final demo = isDemoAccount(scope.email);
  if (!isFlutterTest && FirebaseBootstrap.isReady && !demo) {
    return FirebasePaymentSubmissionRepository(
      tenantId: scope.id,
      tenantName: scope.name,
      tenantEmail: scope.email,
    );
  }
  return MockPaymentSubmissionRepository(isDemo: demo);
});

final paymentSubmissionProvider =
    AsyncNotifierProvider<PaymentSubmissionNotifier, PaymentSubmissionData>(
  PaymentSubmissionNotifier.new,
);

class PaymentSubmissionNotifier extends AsyncNotifier<PaymentSubmissionData> {
  @override
  Future<PaymentSubmissionData> build() {
    final repo = ref.watch(paymentSubmissionRepositoryProvider);
    return repo.getSubmissionData();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref.read(paymentSubmissionRepositoryProvider).getSubmissionData();
    });
  }

  Future<void> submitDigitalProof({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(paymentSubmissionRepositoryProvider)
          .submitDigitalProof(
            paidAtLabel: paidAtLabel,
            transactionRef: transactionRef,
            attachmentName: attachmentName,
          );
    });
  }

  Future<void> submitCashHandover({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(paymentSubmissionRepositoryProvider)
          .submitCashHandover(
            paidAtLabel: paidAtLabel,
            transactionRef: transactionRef,
            attachmentName: attachmentName,
          );
    });
  }

  Future<void> simulateOwnerDecision() async {
    final mock = ref.read(paymentSubmissionRepositoryProvider);
    if (mock is MockPaymentSubmissionRepository) {
      state = const AsyncLoading();
      state = await AsyncValue.guard(() => mock.simulateOwnerDecision());
    }
  }
}
