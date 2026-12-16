import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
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
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _paymentsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _agreementsSub;

  @override
  Future<PaymentSubmissionData> build() {
    final repo = ref.watch(paymentSubmissionRepositoryProvider);
    final scope = ref.watch(_paymentUserScopeProvider);
    _paymentsSub?.cancel();
    _agreementsSub?.cancel();
    if (!isFlutterTest &&
        FirebaseBootstrap.isReady &&
        !isDemoAccount(scope.email) &&
        scope.id.isNotEmpty) {
      Future<void> silentReload() async {
        try {
          final latest = await repo.getSubmissionData();
          state = AsyncData(latest);
        } catch (_) {}
      }

      _paymentsSub = FirebaseFirestore.instance
          .collection('payments')
          .where('tenantId', isEqualTo: scope.id)
          .snapshots()
          .listen((_) => silentReload());
      _agreementsSub = FirebaseFirestore.instance
          .collection('agreements')
          .where('tenantId', isEqualTo: scope.id)
          .snapshots()
          .listen((_) => silentReload());
      ref.onDispose(() {
        _paymentsSub?.cancel();
        _agreementsSub?.cancel();
      });
    }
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
    int? customAmount,
    String? paymentCategory,
    Uint8List? attachmentBytes,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(paymentSubmissionRepositoryProvider)
          .submitDigitalProof(
            paidAtLabel: paidAtLabel,
            transactionRef: transactionRef,
            attachmentName: attachmentName,
            customAmount: customAmount,
            paymentCategory: paymentCategory,
            attachmentBytes: attachmentBytes,
          );
    });
  }

  Future<void> submitCashHandover({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
    int? customAmount,
    String? paymentCategory,
    Uint8List? attachmentBytes,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(paymentSubmissionRepositoryProvider)
          .submitCashHandover(
            paidAtLabel: paidAtLabel,
            transactionRef: transactionRef,
            attachmentName: attachmentName,
            customAmount: customAmount,
            paymentCategory: paymentCategory,
            attachmentBytes: attachmentBytes,
          );
    });
  }

  Future<void> confirmDepositReturn(String paymentId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(paymentSubmissionRepositoryProvider)
          .confirmDepositReturn(paymentId);
    });
  }

  Future<void> rejectDepositReturn(String paymentId, String reason) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(paymentSubmissionRepositoryProvider)
          .rejectDepositReturn(paymentId, reason);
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
