import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/agreement_model.dart';
import '../../../../core/models/notification_model.dart';
import '../../../../core/models/payment_model.dart';
import '../../../../core/services/storage_service.dart';

abstract class TenantPaymentFirestoreRepository {
  Stream<List<PaymentModel>> watchTenantPayments(String tenantId);
  Future<PaymentModel> submitPaymentProof({
    required RentalAgreementModel agreement,
    required String tenantId,
    required String tenantName,
    required String billingMonth,
    required int amount,
    required PaymentMethod method,
    required String transactionRef,
    Uint8List? proofBytes,
  });
}

class FirebaseTenantPaymentRepository
    implements TenantPaymentFirestoreRepository {
  final FirebaseFirestore _firestore;
  final MediaStorageService _storage;

  FirebaseTenantPaymentRepository({
    FirebaseFirestore? firestore,
    required MediaStorageService storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage;

  @override
  Stream<List<PaymentModel>> watchTenantPayments(String tenantId) {
    return _firestore
        .collection('payments')
        .where('tenantId', isEqualTo: tenantId)
        .orderBy('submittedAtMillis', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => PaymentModel.fromMap(d.data(), id: d.id))
              .toList(),
        );
  }

  @override
  Future<PaymentModel> submitPaymentProof({
    required RentalAgreementModel agreement,
    required String tenantId,
    required String tenantName,
    required String billingMonth,
    required int amount,
    required PaymentMethod method,
    required String transactionRef,
    Uint8List? proofBytes,
  }) async {
    if (agreement.tenantId != tenantId) {
      throw Exception('You can only submit payment proof for your own lease.');
    }
    if (agreement.status != AgreementStatus.active) {
      throw Exception('Payments can only be submitted for active agreements.');
    }
    if (amount <= 0) {
      throw Exception('Payment amount must be greater than 0.');
    }
    if (method != PaymentMethod.cash && proofBytes == null) {
      throw Exception('Please attach your bKash/bank receipt screenshot.');
    }

    // Prevent submitting another proof if this billing month is already confirmed or pending.
    // Includes tenantId filter to satisfy Firestore Security Rules on payments reads.
    final existing = await _firestore
        .collection('payments')
        .where('tenantId', isEqualTo: tenantId)
        .where('agreementId', isEqualTo: agreement.id)
        .where('billingMonth', isEqualTo: billingMonth)
        .get();

    for (final doc in existing.docs) {
      final status = doc.data()['status'] as String?;
      if (status == PaymentStatus.confirmed.name) {
        throw Exception('Rent for $billingMonth is already confirmed.');
      }
      if (status == PaymentStatus.pending.name) {
        throw Exception(
          'A payment proof for $billingMonth is already awaiting owner review.',
        );
      }
    }

    final payRef = _firestore.collection('payments').doc();
    String proofDocId = '';
    if (proofBytes != null) {
      proofDocId = await _storage.uploadBytes(
        category: MediaCategory.paymentProof,
        docId: payRef.id,
        bytes: proofBytes,
        metadata: {
          'paymentId': payRef.id,
          'agreementId': agreement.id,
          'ownerId': agreement.ownerId,
          'tenantId': tenantId,
        },
      );
    }

    final now = DateTime.now();
    final payment = PaymentModel(
      id: payRef.id,
      agreementId: agreement.id,
      propertyId: agreement.propertyId,
      propertyTitle: agreement.propertyTitle,
      ownerId: agreement.ownerId,
      tenantId: tenantId,
      tenantName: tenantName,
      billingMonth: billingMonth,
      amount: amount,
      method: method,
      transactionRef: transactionRef.trim(),
      proofDocId: proofDocId,
      status: PaymentStatus.pending,
      submittedAt: now,
    );

    await payRef.set(payment.toMap());

    final notifRef = _firestore.collection('notifications').doc();
    await notifRef.set(
      AppNotificationModel(
        id: notifRef.id,
        recipientUid: agreement.ownerId,
        type: NotificationType.payment,
        title: 'Payment Proof Submitted',
        body:
            '$tenantName submitted ${payment.billingMonth} payment proof for ${agreement.propertyTitle}.',
        targetRoute: '/owner/payments',
        entityId: payRef.id,
        createdAt: now,
      ).toMap(),
    );

    return payment;
  }
}

final tenantPaymentFirestoreRepositoryProvider =
    Provider<TenantPaymentFirestoreRepository>((ref) {
  return FirebaseTenantPaymentRepository(
    storage: ref.watch(mediaStorageServiceProvider),
  );
});
