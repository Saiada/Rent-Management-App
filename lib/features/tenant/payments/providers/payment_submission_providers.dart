import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/payment_submission_models.dart';
import '../../../auth/providers/auth_providers.dart';
import 'payment_submission_repository.dart';

// When Firebase is ready: swap MockPaymentSubmissionRepository for
// FirebasePaymentSubmissionRepository here. That is the ONLY change needed.
final paymentSubmissionRepositoryProvider =
    Provider<PaymentSubmissionRepository>((ref) {
  // UPDATED SECTION (Single Demo Account vs Clean User State)
  final email = ref.watch(authStateProvider).value?.user?.email;
  return MockPaymentSubmissionRepository(isDemo: isDemoAccount(email));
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
