import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/lease_review_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/runtime_env.dart';
import 'lease_review_repository.dart';

// UPDATED SECTION (Mini Phase 3.2 - Live Firestore Lease Review when Firebase is active)
final leaseReviewRepositoryProvider = Provider<LeaseReviewRepository>((ref) {
  if (!isFlutterTest && FirebaseBootstrap.isReady) {
    return FirebaseLeaseReviewRepository();
  }
  return MockLeaseReviewRepository();
});

/// Negotiation lifecycle for the CURRENT lease document.
/// none → requested → (counterOffer | rejected) → none.
enum NegotiationStatus { none, requested, counterOffer, rejected }

// NEW UPDATE (Request Negotiation State)
// UPDATED SECTION (Mini Phase 2.1 - Requested Move-In Month support)
// UPDATED SECTION (Mini Phase 4.1 - Safe Phone Sharing opt-in)
class NegotiationRequest {
  final String message;
  final int? proposedRent;
  final String requestedMoveInMonth;
  final bool sharePhoneBeforeApproval;
  // NEW UPDATE (Phone Number Input When Sharing Phone)
  final String? phoneNumber;

  const NegotiationRequest({
    required this.message,
    this.proposedRent,
    this.requestedMoveInMonth = 'Immediate',
    this.sharePhoneBeforeApproval = false,
    this.phoneNumber,
  });
}

final negotiationStatusProvider =
    StateProvider<NegotiationStatus>((ref) => NegotiationStatus.none);

// NEW UPDATE (Request Negotiation State)
final negotiationRequestProvider =
    StateProvider<NegotiationRequest?>((ref) => null);

// NEW UPDATE (Feedback #3 - Active Property Target for Multi-Lease Requests)
final activeLeaseTargetProvider =
    StateProvider<LeaseReviewTarget?>((ref) => null);

final leaseReviewProvider =
    AsyncNotifierProvider<LeaseReviewNotifier, LeaseReviewData>(
  LeaseReviewNotifier.new,
);

class LeaseReviewNotifier extends AsyncNotifier<LeaseReviewData> {
  @override
  Future<LeaseReviewData> build() {
    final repo = ref.watch(leaseReviewRepositoryProvider);
    final target = ref.watch(activeLeaseTargetProvider);
    return repo.getLeaseReview(target: target);
  }

  Future<void> refresh() async {
    final target = ref.read(activeLeaseTargetProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(leaseReviewRepositoryProvider)
          .getLeaseReview(target: target);
    });
  }

  Future<void> signAsTenant() async {
    final target = ref.read(activeLeaseTargetProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(leaseReviewRepositoryProvider)
          .signAsTenant(target: target);
    });
    if (!state.hasError) {
      ref.read(negotiationStatusProvider.notifier).state =
          NegotiationStatus.none;
      ref.read(negotiationRequestProvider.notifier).state = null;
    }
  }

  // UPDATED SECTION (Request Negotiation Input Support)
  // UPDATED SECTION (Mini Phase 2.1 - Requested Move-In Month)
  // UPDATED SECTION (Mini Phase 4.1 - Safe Phone Sharing)
  /// Tenant asks to negotiate with an explicit message, optional proposed rent, and requested move-in month.
  Future<void> requestNegotiation({
    required String message,
    int? proposedRent,
    String requestedMoveInMonth = 'Immediate',
    bool sharePhoneBeforeApproval = false,
  }) async {
    await AsyncValue.guard(() {
      return ref.read(leaseReviewRepositoryProvider).requestNegotiation();
    });
    ref.read(negotiationRequestProvider.notifier).state = NegotiationRequest(
      message: message,
      proposedRent: proposedRent,
      requestedMoveInMonth: requestedMoveInMonth,
      sharePhoneBeforeApproval: sharePhoneBeforeApproval,
    );
    ref.read(negotiationStatusProvider.notifier).state =
        NegotiationStatus.requested;
  }

  /// DEMO ONLY — stands in for the owner app choosing "Edit lease".
  Future<void> ownerEditLeaseDemo() async {
    final target = ref.read(activeLeaseTargetProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(leaseReviewRepositoryProvider)
          .ownerEditLease(target: target);
    });
    if (!state.hasError) {
      ref.read(negotiationStatusProvider.notifier).state =
          NegotiationStatus.counterOffer;
    }
  }

  /// DEMO ONLY — stands in for the owner app choosing "Reject request".
  Future<void> ownerRejectNegotiationDemo() async {
    await AsyncValue.guard(() {
      return ref
          .read(leaseReviewRepositoryProvider)
          .ownerRejectNegotiation();
    });
    ref.read(negotiationStatusProvider.notifier).state =
        NegotiationStatus.rejected;
  }

  void dismissNegotiation() {
    ref.read(negotiationStatusProvider.notifier).state =
        NegotiationStatus.none;
    ref.read(negotiationRequestProvider.notifier).state = null;
  }
}
