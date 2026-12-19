<<<<<<< HEAD
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/models/payment_submission_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/cross_user_notification_service.dart';
import '../../../../core/services/image_compressor.dart';
import '../../../../core/services/payment_rating_mapper.dart';
import '../../../../core/services/storage_service.dart';

abstract class OwnerPaymentsRepository {
  Future<List<OwnerPaymentItem>> getPayments({
    required String ownerId,
    required String ownerEmail,
  });

  Future<void> confirmPayment(String paymentId);

  Future<void> rejectPayment(String paymentId, String reason);

  Future<OwnerPaymentItem> submitDepositReturn({
    required OwnerActiveLease lease,
    required String ownerId,
    required String ownerName,
    required int amount,
    required String method,
    required String paidAtLabel,
    String? reference,
    required String attachmentName,
    Uint8List? attachmentBytes,
  });
=======
import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/owner_workspace_models.dart';

abstract class OwnerPaymentsRepository {
  Future<List<OwnerPaymentItem>> getPayments(String ownerEmail);
>>>>>>> parent of 9bcdfe7 (Samia 2)
}

// TODO(Phase 3 - Member 3): Swap MockOwnerPaymentsRepository for FirebaseOwnerPaymentsRepository
class MockOwnerPaymentsRepository implements OwnerPaymentsRepository {
  @override
  Future<List<OwnerPaymentItem>> getPayments(String ownerEmail) async {
    await Future.delayed(const Duration(milliseconds: 350));
    if (!isDemoAccount(ownerEmail)) {
      return const [];
    }
    return const [
      OwnerPaymentItem(
        id: 'opay-1',
        propertyTitle: 'Green View Residency',
        unitLabel: 'Flat 2B',
        tenantName: 'Samira Khan',
        tenantId: 'tenant-samira-002',
        amount: 38000,
        rentMonth: 'December 2026',
        method: 'bKash',
        submittedAt: 'Today, 12:48 PM',
        proofDescription: 'bKash payment screenshot',
        reference: 'TXN8A9201',
        status: OwnerPaymentStatus.pending,
      ),
      OwnerPaymentItem(
        id: 'opay-2',
        propertyTitle: 'Meadow Park',
        unitLabel: 'Flat 3A',
        tenantName: 'Rahim Hasan',
        tenantId: 'tenant-rahim-003',
        amount: 35000,
        rentMonth: 'December 2026',
        method: 'Cash',
        submittedAt: 'Yesterday, 6:15 PM',
        proofDescription: 'Caretaker signed cash receipt',
        reference: 'Caretaker: Abdul',
        status: OwnerPaymentStatus.pending,
      ),
      OwnerPaymentItem(
        id: 'opay-3',
        propertyTitle: 'Royal Orchid',
        unitLabel: 'Flat 6B',
        tenantName: 'Sadia Islam',
        tenantId: 'tenant-sadia-006',
        amount: 45000,
        rentMonth: 'December 2026',
        method: 'Bank Transfer',
        submittedAt: '02 Dec 2026',
        proofDescription: 'CityTouch bank transfer slip',
        reference: 'BANK-8931100',
        status: OwnerPaymentStatus.confirmed,
      ),
      OwnerPaymentItem(
        id: 'opay-4',
        propertyTitle: 'Royal Orchid',
        unitLabel: 'Flat 6B',
        tenantName: 'Sadia Islam',
        tenantId: 'tenant-sadia-006',
        amount: 45000,
        rentMonth: 'November 2026',
        method: 'bKash',
        submittedAt: '01 Nov 2026',
        proofDescription: 'bKash payment screenshot',
        reference: 'MB782001',
        status: OwnerPaymentStatus.rejected,
        rejectionReason: 'The submitted screenshot was blurry. Please re-upload.',
      ),
    ];
  }
<<<<<<< HEAD

  @override
  Future<void> confirmPayment(String paymentId) async {}

  @override
  Future<void> rejectPayment(String paymentId, String reason) async {}

  @override
  Future<OwnerPaymentItem> submitDepositReturn({
    required OwnerActiveLease lease,
    required String ownerId,
    required String ownerName,
    required int amount,
    required String method,
    required String paidAtLabel,
    String? reference,
    required String attachmentName,
    Uint8List? attachmentBytes,
  }) async {
    return OwnerPaymentItem(
      id: 'dep-${DateTime.now().millisecondsSinceEpoch}',
      propertyTitle: lease.propertyTitle,
      unitLabel: '',
      tenantName: lease.tenantName,
      tenantId: lease.tenantId,
      amount: amount,
      rentMonth: 'Security Deposit Return',
      method: method,
      submittedAt: paidAtLabel,
      proofDescription: attachmentName,
      reference: reference ?? '',
      direction: 'ownerToTenant',
      status: OwnerPaymentStatus.pending,
    );
  }
}

// NEW UPDATE (Mini Phase 3.4 - Live Firestore Owner Payment Verification)
class FirebaseOwnerPaymentsRepository implements OwnerPaymentsRepository {
  final FirebaseFirestore? _firestoreOverride;
  final MockOwnerPaymentsRepository _demoFallback;

  FirebaseOwnerPaymentsRepository({
    FirebaseFirestore? firestore,
    MockOwnerPaymentsRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _demoFallback = demoFallback ?? MockOwnerPaymentsRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<List<OwnerPaymentItem>> getPayments({
    required String ownerId,
    required String ownerEmail,
  }) async {
    if (isDemoAccount(ownerEmail)) {
      return _demoFallback.getPayments(
        ownerId: ownerId,
        ownerEmail: ownerEmail,
      );
    }
    if (ownerId.trim().isEmpty) return const [];
    final snap = await _firestore
        .collection('payments')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    return snap.docs
        .map((d) => ownerPaymentFromFirestoreMap(d.id, d.data()))
        .toList();
  }

  @override
  Future<void> confirmPayment(String paymentId) async {
    final docRef = _firestore.collection('payments').doc(paymentId);
    final snap = await docRef.get();
    await docRef.set({
      'status': OwnerPaymentStatus.confirmed.name,
      'rejectionReason': '',
      'verifiedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final tenantId = snap.data()?['tenantId'] as String? ?? '';
    final propTitle = snap.data()?['propertyTitle'] as String? ?? 'your lease';
    final rentMonth = snap.data()?['rentMonth'] as String? ?? '';
    await CrossUserNotificationService.notifyUser(
      recipientUid: tenantId,
      title: 'Rent Payment Confirmed',
      body: 'Your $rentMonth payment for $propTitle has been verified by the owner.',
      route: AppRoutes.payments,
      firestore: _firestore,
    );
  }

  @override
  Future<void> rejectPayment(String paymentId, String reason) async {
    final docRef = _firestore.collection('payments').doc(paymentId);
    final snap = await docRef.get();
    await docRef.set({
      'status': OwnerPaymentStatus.rejected.name,
      'rejectionReason': reason,
      'verifiedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final tenantId = snap.data()?['tenantId'] as String? ?? '';
    final propTitle = snap.data()?['propertyTitle'] as String? ?? 'your lease';
    await CrossUserNotificationService.notifyUser(
      recipientUid: tenantId,
      title: 'Rent Payment Needs Attention',
      body: 'Your payment proof for $propTitle was rejected: $reason',
      route: AppRoutes.payments,
      firestore: _firestore,
    );
  }

  @override
  Future<OwnerPaymentItem> submitDepositReturn({
    required OwnerActiveLease lease,
    required String ownerId,
    required String ownerName,
    required int amount,
    required String method,
    required String paidAtLabel,
    String? reference,
    required String attachmentName,
    Uint8List? attachmentBytes,
  }) async {
    final now = DateTime.now();
    final paymentId = 'dep-${now.millisecondsSinceEpoch}';
    var proofBlobId = '';
    if (attachmentBytes != null && attachmentBytes.isNotEmpty) {
      final compressed = await ImageCompressor.compressToLimit(attachmentBytes);
      final sizeErr = FirestoreBlobStorageService.validateBytes(compressed);
      if (sizeErr != null) {
        throw Exception(sizeErr);
      }
      proofBlobId =
          await FirestoreBlobStorageService(firestore: _firestore).uploadBlob(
        collection: RentleyMediaCollection.paymentProofs,
        documentId: paymentId,
        bytes: compressed,
        ownerUid: ownerId,
        metadata: {
          'partnerUid': lease.tenantId,
          'propertyId': lease.propertyId,
        },
      );
    }

    final isCash = method.toLowerCase().contains('cash');
    final mode = isCash ? SubmissionMode.cashHandover : SubmissionMode.digitalProof;
    final cleanRef = (reference ?? '').trim();
    final cleanDesc = attachmentName.trim().isNotEmpty
        ? attachmentName.trim()
        : 'Security deposit return slip';
    final effectiveLabel =
        paidAtLabel.trim().isNotEmpty ? paidAtLabel.trim() : 'Just now';

    final payload = paymentToFirestoreMap(
      id: paymentId,
      agreementId: lease.id,
      propertyId: lease.propertyId,
      propertyTitle: lease.propertyTitle,
      unitLabel: '',
      ownerId: ownerId,
      ownerName: ownerName,
      tenantId: lease.tenantId,
      tenantName: lease.tenantName,
      amount: amount,
      rentMonth: 'Security Deposit Return',
      method: method,
      mode: mode,
      submittedAtLabel: effectiveLabel,
      proofDescription: cleanDesc,
      reference: cleanRef,
      proofBlobId: proofBlobId,
      direction: 'ownerToTenant',
      status: OwnerPaymentStatus.pending,
    );

    await _firestore.collection('payments').doc(paymentId).set({
      ...payload,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await CrossUserNotificationService.notifyUser(
      recipientUid: lease.tenantId,
      title: 'Security Deposit Return Uploaded',
      body:
          '$ownerName uploaded a ৳$amount deposit return slip for ${lease.propertyTitle}. Open Payments to verify and confirm receipt.',
      route: AppRoutes.payments,
      firestore: _firestore,
    );

    return OwnerPaymentItem(
      id: paymentId,
      propertyTitle: lease.propertyTitle,
      unitLabel: '',
      tenantName: lease.tenantName,
      tenantId: lease.tenantId,
      amount: amount,
      rentMonth: 'Security Deposit Return',
      method: method,
      submittedAt: effectiveLabel,
      proofDescription: cleanDesc,
      reference: cleanRef,
      proofBlobId: proofBlobId,
      direction: 'ownerToTenant',
      status: OwnerPaymentStatus.pending,
    );
  }
=======
>>>>>>> parent of 9bcdfe7 (Samia 2)
}
