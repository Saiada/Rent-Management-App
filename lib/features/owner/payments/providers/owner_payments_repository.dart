import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/notification_model.dart';
import '../../../../core/models/payment_model.dart';

abstract class OwnerPaymentsRepository {
  Stream<List<PaymentModel>> watchOwnerPayments(String ownerId);
  Future<void> approvePayment({
    required String paymentId,
    required String ownerId,
  });
  Future<void> rejectPayment({
    required String paymentId,
    required String ownerId,
    required String reason,
  });
}

class FirebaseOwnerPaymentsRepository implements OwnerPaymentsRepository {
  final FirebaseFirestore _firestore;

  FirebaseOwnerPaymentsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<PaymentModel>> watchOwnerPayments(String ownerId) {
    return _firestore
        .collection('payments')
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('submittedAtMillis', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => PaymentModel.fromMap(d.data(), id: d.id))
              .toList(),
        );
  }

  @override
  Future<void> approvePayment({
    required String paymentId,
    required String ownerId,
  }) async {
    await _firestore.runTransaction((tx) async {
      final payRef = _firestore.collection('payments').doc(paymentId);
      final paySnap = await tx.get(payRef);
      if (!paySnap.exists || paySnap.data() == null) {
        throw Exception('Payment record not found.');
      }
      final payment = PaymentModel.fromMap(paySnap.data()!, id: paySnap.id);

      if (payment.ownerId != ownerId) {
        throw Exception('Only the property owner can confirm this payment.');
      }
      if (payment.status != PaymentStatus.pending) {
        throw Exception('Payment has already been reviewed.');
      }

      // Lock document prevents confirming two payments for the same billing month.
      final lockId = '${payment.agreementId}_${payment.billingMonth}';
      final lockRef = _firestore.collection('agreement_month_locks').doc(lockId);
      final lockSnap = await tx.get(lockRef);
      if (lockSnap.exists) {
        throw Exception(
          'A confirmed payment already exists for ${payment.billingMonth}.',
        );
      }

      final now = DateTime.now();
      tx.set(lockRef, {
        'agreementId': payment.agreementId,
        'billingMonth': payment.billingMonth,
        'paymentId': payment.id,
        'ownerId': ownerId,
        'tenantId': payment.tenantId,
        'confirmedAtMillis': now.millisecondsSinceEpoch,
      });

      tx.update(payRef, {
        'status': PaymentStatus.confirmed.name,
        'reviewedAtMillis': now.millisecondsSinceEpoch,
        'reviewedBy': ownerId,
      });

      final notifRef = _firestore.collection('notifications').doc();
      tx.set(
        notifRef,
        AppNotificationModel(
          id: notifRef.id,
          recipientUid: payment.tenantId,
          type: NotificationType.payment,
          title: 'Rent Payment Confirmed',
          body:
              'Your ${payment.billingMonth} payment for ${payment.propertyTitle} was confirmed.',
          targetRoute: '/tenant/history',
          entityId: payment.id,
          createdAt: now,
        ).toMap(),
      );
    });
  }

  @override
  Future<void> rejectPayment({
    required String paymentId,
    required String ownerId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw Exception('Please provide a rejection reason.');
    }

    await _firestore.runTransaction((tx) async {
      final payRef = _firestore.collection('payments').doc(paymentId);
      final paySnap = await tx.get(payRef);
      if (!paySnap.exists || paySnap.data() == null) {
        throw Exception('Payment record not found.');
      }
      final payment = PaymentModel.fromMap(paySnap.data()!, id: paySnap.id);

      if (payment.ownerId != ownerId) {
        throw Exception('Unauthorized.');
      }
      if (payment.status != PaymentStatus.pending) {
        throw Exception('Payment has already been reviewed.');
      }

      final now = DateTime.now();
      tx.update(payRef, {
        'status': PaymentStatus.rejected.name,
        'rejectionReason': reason.trim(),
        'reviewedAtMillis': now.millisecondsSinceEpoch,
        'reviewedBy': ownerId,
      });

      final notifRef = _firestore.collection('notifications').doc();
      tx.set(
        notifRef,
        AppNotificationModel(
          id: notifRef.id,
          recipientUid: payment.tenantId,
          type: NotificationType.payment,
          title: 'Payment Proof Rejected',
          body:
              'Your ${payment.billingMonth} proof was rejected: ${reason.trim()}',
          targetRoute: '/tenant/payments',
          entityId: payment.id,
          createdAt: now,
        ).toMap(),
      );
    });
  }
}

final ownerPaymentsRepositoryProvider =
    Provider<OwnerPaymentsRepository>((ref) {
  return FirebaseOwnerPaymentsRepository();
});
