import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentley_app/core/models/auth_models.dart';
import 'package:rentley_app/core/models/owner_workspace_models.dart';
import 'package:rentley_app/core/models/payment_submission_models.dart';
import 'package:rentley_app/core/models/rating_model.dart';
import 'package:rentley_app/core/models/tenant_history_models.dart';
import 'package:rentley_app/core/services/image_compressor.dart';
import 'package:rentley_app/core/services/payment_rating_mapper.dart';
import 'package:rentley_app/features/auth/providers/auth_providers.dart';
import 'package:rentley_app/features/owner/payments/providers/owner_payments_providers.dart';
import 'package:rentley_app/features/owner/payments/providers/owner_payments_repository.dart';
import 'package:rentley_app/features/ratings/providers/ratings_providers.dart';

class _RecordingOwnerPaymentsRepo extends MockOwnerPaymentsRepository {
  final List<OwnerPaymentItem> seeded;
  String? lastConfirmedId;
  String? lastRejectedId;
  String? lastRejectedReason;

  _RecordingOwnerPaymentsRepo(this.seeded);

  @override
  Future<List<OwnerPaymentItem>> getPayments({
    required String ownerId,
    required String ownerEmail,
  }) async =>
      seeded;

  @override
  Future<void> confirmPayment(String paymentId) async {
    lastConfirmedId = paymentId;
  }

  @override
  Future<void> rejectPayment(String paymentId, String reason) async {
    lastRejectedId = paymentId;
    lastRejectedReason = reason;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
      'Canonical payment mappers sync pending, confirmed, and rejected payments across Owner & Tenant views',
      () {
    // 1. Digital proof submitted by Tenant (pending)
    final digitalDoc = paymentToFirestoreMap(
      id: 'pay-dig-1',
      agreementId: 'lease-prop-1',
      propertyId: 'prop-1',
      propertyTitle: 'Green View',
      unitLabel: 'Flat 2B',
      ownerId: 'uid-owner-1',
      ownerName: 'Rafiun Islam',
      tenantId: 'uid-tenant-1',
      tenantName: 'Samira Khan',
      amount: 40500,
      rentMonth: 'December 2026',
      method: 'bKash',
      mode: SubmissionMode.digitalProof,
      submittedAtLabel: '13 Dec 2026, 11:00 AM',
      proofDescription: 'bKash transfer slip',
      reference: 'TRX9901',
    );

    final ownerPending = ownerPaymentFromFirestoreMap('pay-dig-1', digitalDoc);
    expect(ownerPending.status, OwnerPaymentStatus.pending);
    expect(ownerPending.tenantName, 'Samira Khan');
    expect(ownerPending.amount, 40500);

    final tenantPending =
        tenantPaymentRecordFromFirestoreMap('pay-dig-1', digitalDoc);
    expect(tenantPending.status, PaymentRecordStatus.pendingApproval);
    expect(tenantPending.amountLabel, '৳ 40,500');

    // 2. Owner confirms digital proof -> both PaymentSubmission and History update
    digitalDoc['status'] = 'confirmed';
    final tenantApproved =
        tenantPaymentRecordFromFirestoreMap('pay-dig-1', digitalDoc);
    expect(tenantApproved.status, PaymentRecordStatus.approved);

    final historyApproved =
        tenantHistoryPaymentFromFirestoreMap('pay-dig-1', digitalDoc);
    expect(historyApproved.status, PaymentStatusKind.approved);
    expect(historyApproved.methodLabel, 'bKash • TRX9901');

    // 3. Cash handover confirmed by Owner -> cashConfirmed
    final cashDoc = paymentToFirestoreMap(
      id: 'pay-cash-1',
      agreementId: 'lease-prop-1',
      propertyId: 'prop-1',
      propertyTitle: 'Green View',
      ownerId: 'uid-owner-1',
      ownerName: 'Rafiun Islam',
      tenantId: 'uid-tenant-1',
      tenantName: 'Samira Khan',
      amount: 40500,
      rentMonth: 'January 2027',
      method: 'Cash',
      mode: SubmissionMode.cashHandover,
      submittedAtLabel: '02 Jan 2027',
      status: OwnerPaymentStatus.confirmed,
    );
    expect(
      tenantPaymentRecordFromFirestoreMap('pay-cash-1', cashDoc).status,
      PaymentRecordStatus.cashConfirmed,
    );
    expect(
      tenantHistoryPaymentFromFirestoreMap('pay-cash-1', cashDoc).status,
      PaymentStatusKind.cashConfirmed,
    );

    // 4. Rejected payment preserves rejection reason cleanly on Tenant record
    digitalDoc['status'] = 'rejected';
    digitalDoc['rejectionReason'] = 'Blurry TrxID';
    final tenantRejected =
        tenantPaymentRecordFromFirestoreMap('pay-dig-1', digitalDoc);
    expect(tenantRejected.submittedAtLabel, contains('Rejected: Blurry TrxID'));
    final historyRejected =
        tenantHistoryPaymentFromFirestoreMap('pay-dig-1', digitalDoc);
    expect(historyRejected.status, PaymentStatusKind.rejected);
    expect(historyRejected.rejectionReason, 'Blurry TrxID');
  });

  test('recomputeUserRatingStats & RatingsNotifier enforce valid mutual ratings',
      () {
    final emptyStats = recomputeUserRatingStats(const []);
    expect(emptyStats.avgRating, 0.0);
    expect(emptyStats.ratingCount, 0);

    final r1 = RatingModel(
      agreementId: 'lease-1',
      propertyId: 'prop-1',
      fromUid: 'tenant-1',
      fromName: 'Tenant One',
      toUid: 'owner-1',
      fromRole: AccountType.tenant,
      score: 5,
      facilityScore: 5,
      comment: 'Great maintenance.',
      createdAt: DateTime(2026, 12, 1),
    );
    final r2 = RatingModel(
      agreementId: 'lease-2',
      propertyId: 'prop-2',
      fromUid: 'tenant-2',
      fromName: 'Tenant Two',
      toUid: 'owner-1',
      fromRole: AccountType.tenant,
      score: 4,
      facilityScore: 4,
      comment: 'Good communication.',
      createdAt: DateTime(2026, 12, 5),
    );

    final stats = recomputeUserRatingStats([r1, r2]);
    expect(stats.avgRating, 4.5);
    expect(stats.ratingCount, 2);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    final ratingsNotifier = container.read(ratingsListProvider.notifier);
    expect(ratingsNotifier.submitRating(r1), isNull);
    expect(
      ratingsNotifier.submitRating(r1),
      contains('already submitted'),
    );
    expect(
      ratingsNotifier.submitRating(
        RatingModel(
          agreementId: 'lease-3',
          propertyId: 'prop-3',
          fromUid: 'same-user',
          toUid: 'same-user',
          fromRole: AccountType.tenant,
          score: 5,
          comment: 'Self',
          createdAt: DateTime.now(),
        ),
      ),
      contains('yourself'),
    );
  });

  test('OwnerPaymentsNotifier forwards confirm & reject cleanly to repository',
      () async {
    final repo = _RecordingOwnerPaymentsRepo(const [
      OwnerPaymentItem(
        id: 'opay-live-1',
        propertyTitle: 'Banani Crest',
        unitLabel: 'Unit 7A',
        tenantName: 'Arif',
        tenantId: 'tenant-arif',
        amount: 65000,
        rentMonth: 'December 2026',
        method: 'bKash',
        submittedAt: 'Today',
        proofDescription: 'bKash screenshot',
        reference: 'BK1234',
        status: OwnerPaymentStatus.pending,
      ),
      OwnerPaymentItem(
        id: 'opay-live-2',
        propertyTitle: 'Banani Crest',
        unitLabel: 'Unit 7A',
        tenantName: 'Arif',
        tenantId: 'tenant-arif',
        amount: 65000,
        rentMonth: 'November 2026',
        method: 'Cash',
        submittedAt: 'Yesterday',
        proofDescription: 'Cash slip',
        reference: 'CASH12',
        status: OwnerPaymentStatus.pending,
      ),
    ]);

    final container = ProviderContainer(
      overrides: [ownerPaymentsRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await container.read(authStateProvider.notifier).signIn(
          email: 'owner.pay34@rentley.app',
          password: 'Password1',
          accountType: AccountType.propertyOwner,
        );

    final notifier = container.read(ownerPaymentsProvider.notifier);
    await notifier.confirmPayment('opay-live-1');
    expect(repo.lastConfirmedId, 'opay-live-1');

    await notifier.rejectPayment('opay-live-2', 'Unclear signature');
    expect(repo.lastRejectedId, 'opay-live-2');
    expect(repo.lastRejectedReason, 'Unclear signature');

    final items = await container.read(ownerPaymentsProvider.future);
    expect(
      items.firstWhere((i) => i.id == 'opay-live-1').status,
      OwnerPaymentStatus.confirmed,
    );
    expect(
      items.firstWhere((i) => i.id == 'opay-live-2').status,
      OwnerPaymentStatus.rejected,
    );
    expect(
      items.firstWhere((i) => i.id == 'opay-live-2').rejectionReason,
      'Unclear signature',
    );
  });

  test(
      'Deposit return direction ownerToTenant & ImageCompressor preserve slip fields and size cap',
      () async {
    final depDoc = paymentToFirestoreMap(
      id: 'dep-101',
      agreementId: 'lease-prop-1',
      propertyId: 'prop-1',
      propertyTitle: 'Moon House',
      unitLabel: '9B',
      ownerId: 'uid-owner-1',
      ownerName: 'Rafi Un Nisa',
      tenantId: 'uid-tenant-1',
      tenantName: 'Sara Hasan',
      amount: 28000,
      rentMonth: 'Security Deposit Return',
      method: 'bKash / Nagad',
      mode: SubmissionMode.digitalProof,
      submittedAtLabel: '14 Dec 2026',
      proofDescription: 'deposit_slip.jpg',
      reference: 'BK99120',
      proofBlobId: 'dep-101',
      direction: 'ownerToTenant',
      status: OwnerPaymentStatus.pending,
    );

    final ownerItem = ownerPaymentFromFirestoreMap('dep-101', depDoc);
    expect(ownerItem.isDepositReturn, isTrue);
    expect(ownerItem.proofBlobId, 'dep-101');
    expect(ownerItem.rentMonth, 'Security Deposit Return');

    final tenantRecord = tenantPaymentRecordFromFirestoreMap('dep-101', depDoc);
    expect(tenantRecord.isDepositReturn, isTrue);
    expect(tenantRecord.proofBlobId, 'dep-101');
    expect(tenantRecord.propertyTitle, 'Moon House (9B)');
    expect(tenantRecord.reference, 'BK99120');
    expect(tenantRecord.status, PaymentRecordStatus.pendingApproval);

    depDoc['status'] = 'confirmed';
    expect(
      tenantPaymentRecordFromFirestoreMap('dep-101', depDoc).status,
      PaymentRecordStatus.approved,
    );

    final smallBytes = Uint8List.fromList([1, 2, 3, 4, 5]);
    final out = await ImageCompressor.compressToLimit(smallBytes);
    expect(out.length, 5);
  });
}
