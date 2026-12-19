<<<<<<< HEAD
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/validators.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/models/payment_submission_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/cross_user_notification_service.dart';
import '../../../../core/services/image_compressor.dart';
import '../../../../core/services/payment_rating_mapper.dart';
import '../../../../core/services/storage_service.dart';
=======
import '../../../../core/models/payment_submission_models.dart';
>>>>>>> parent of 9bcdfe7 (Samia 2)

abstract class PaymentSubmissionRepository {
  Future<PaymentSubmissionData> getSubmissionData();
  Future<PaymentSubmissionData> submitDigitalProof({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
    int? customAmount,
    String? paymentCategory,
    Uint8List? attachmentBytes,
  });
  Future<PaymentSubmissionData> submitCashHandover({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
    int? customAmount,
    String? paymentCategory,
    Uint8List? attachmentBytes,
  });
  Future<PaymentSubmissionData> confirmDepositReturn(String paymentId);
  Future<PaymentSubmissionData> rejectDepositReturn(
    String paymentId,
    String reason,
  );
}

// TEMPORARY — the backend teammate replaces this with
// FirebasePaymentSubmissionRepository and changes ONE line in
// payment_submission_providers.dart. Nothing else changes.
class MockPaymentSubmissionRepository implements PaymentSubmissionRepository {
  final bool isDemo;
  final List<PaymentRecord> _records = [];
  int _seq = 0;

  MockPaymentSubmissionRepository({this.isDemo = false});

  PaymentRecord _add({
    required SubmissionMode mode,
    required String submittedAtLabel,
  }) {
    _seq++;
    final record = PaymentRecord(
      id: 'pay-$_seq',
      mode: mode,
      amountLabel: '৳83,000',
      submittedAtLabel: submittedAtLabel,
      status: PaymentRecordStatus.pendingApproval,
    );
    _records.insert(0, record);
    return record;
  }

  Future<PaymentSubmissionData> _data() async {
    await Future.delayed(const Duration(milliseconds: 350));
    // NEW UPDATE (Single Demo Account vs Clean User State)
    if (!isDemo) {
      return const PaymentSubmissionData(
        invoice: RentInvoice(
          id: '',
          monthLabel: '',
          propertyTitle: '',
          baseRent: 0,
          serviceCharge: 0,
          totalPayable: 0,
          landlordName: '',
          dueByLabel: '',
        ),
        records: [],
      );
    }

    return PaymentSubmissionData(
      invoice: const RentInvoice(
        id: 'inv-2026-12',
        monthLabel: 'December 2026',
        propertyTitle: 'Skyline Terrace • Apt 5C',
        baseRent: 75000,
        serviceCharge: 8000,
        totalPayable: 83000,
        landlordName: 'Engr. Rafiqul Islam',
        dueByLabel: '05 Dec 2026',
      ),
      records: List.unmodifiable(_records),
    );
  }

  @override
  Future<PaymentSubmissionData> getSubmissionData() => _data();

  @override
  Future<PaymentSubmissionData> submitDigitalProof({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
    int? customAmount,
    String? paymentCategory,
    Uint8List? attachmentBytes,
  }) async {
    _add(mode: SubmissionMode.digitalProof, submittedAtLabel: paidAtLabel);
    return _data();
  }

  @override
  Future<PaymentSubmissionData> submitCashHandover({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
    int? customAmount,
    String? paymentCategory,
    Uint8List? attachmentBytes,
  }) async {
    _add(mode: SubmissionMode.cashHandover, submittedAtLabel: paidAtLabel);
    return _data();
  }

  /// DEMO ONLY — owner approval/affirm lives in the OWNER app.
  Future<PaymentSubmissionData> simulateOwnerDecision() async {
    await Future.delayed(const Duration(milliseconds: 500));
    final idx = _records.indexWhere(
        (r) => r.status == PaymentRecordStatus.pendingApproval);
    if (idx != -1) {
      final r = _records[idx];
      _records[idx] = PaymentRecord(
        id: r.id,
        mode: r.mode,
        amountLabel: r.amountLabel,
        submittedAtLabel: r.submittedAtLabel,
        status: r.mode == SubmissionMode.cashHandover
            ? PaymentRecordStatus.cashConfirmed
            : PaymentRecordStatus.approved,
        direction: r.direction,
        proofBlobId: r.proofBlobId,
        proofDescription: r.proofDescription,
        reference: r.reference,
        rentMonth: r.rentMonth,
        propertyTitle: r.propertyTitle,
        method: r.method,
      );
    }
    return _data();
  }

  @override
  Future<PaymentSubmissionData> confirmDepositReturn(String paymentId) async {
    final idx = _records.indexWhere((r) => r.id == paymentId);
    if (idx != -1) {
      _records[idx] =
          _records[idx].copyWith(status: PaymentRecordStatus.approved);
    }
    return _data();
  }

  @override
  Future<PaymentSubmissionData> rejectDepositReturn(
    String paymentId,
    String reason,
  ) async {
    final idx = _records.indexWhere((r) => r.id == paymentId);
    if (idx != -1) {
      _records[idx] = _records[idx].copyWith(
        rejectionReason: reason,
        isRejected: true,
      );
    }
    return _data();
  }
}
<<<<<<< HEAD

// NEW UPDATE (Mini Phase 3.4 - Live Firestore Tenant Payment Submissions)
class FirebasePaymentSubmissionRepository
    implements PaymentSubmissionRepository {
  final String tenantId;
  final String tenantName;
  final String tenantEmail;
  final FirebaseFirestore? _firestoreOverride;

  FirebasePaymentSubmissionRepository({
    required this.tenantId,
    required this.tenantName,
    required this.tenantEmail,
    FirebaseFirestore? firestore,
  }) : _firestoreOverride = firestore;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Future<Map<String, dynamic>?> _loadActiveAgreement() async {
    if (tenantId.trim().isEmpty) return null;
    final snap = await _firestore
        .collection('agreements')
        .where('tenantId', isEqualTo: tenantId)
        .get();
    for (final doc in snap.docs) {
      final data = doc.data();
      if ((data['status'] as String? ?? 'active') == 'active') {
        return <String, dynamic>{...data, 'id': doc.id};
      }
    }
    return null;
  }

  @override
  Future<PaymentSubmissionData> getSubmissionData() async {
    final active = await _loadActiveAgreement();
    if (active == null) {
      return const PaymentSubmissionData(
        invoice: RentInvoice(
          id: '',
          monthLabel: '',
          propertyTitle: '',
          baseRent: 0,
          serviceCharge: 0,
          totalPayable: 0,
          landlordName: '',
          dueByLabel: '',
        ),
        records: [],
      );
    }

    final now = DateTime.now();
    final startMillis = (active['startDateMillis'] as num?)?.toInt();
    final leaseStart = startMillis != null
        ? DateTime.fromMillisecondsSinceEpoch(startMillis)
        : now;
    final billingBase = leaseStart.isAfter(now) ? leaseStart : now;
    final baseRent = (active['monthlyRent'] as num?)?.toDouble() ?? 0;
    final serviceCharge = (active['serviceCharge'] as num?)?.toDouble() ?? 0;
    final securityDeposit =
        (active['securityDeposit'] as num?)?.toDouble() ?? baseRent * 2;
    final monthLabel = DateFormat('MMMM yyyy').format(billingBase);
    final dueByLabel = '05 ${DateFormat('MMM yyyy').format(billingBase)}';

    final paymentsSnap = await _firestore
        .collection('payments')
        .where('tenantId', isEqualTo: tenantId)
        .get();
    final records = paymentsSnap.docs
        .map((d) => tenantPaymentRecordFromFirestoreMap(d.id, d.data()))
        .toList();

    return PaymentSubmissionData(
      invoice: RentInvoice(
        id: 'inv-${active['id']}-${DateFormat('yyyy-MM').format(billingBase)}',
        monthLabel: monthLabel,
        propertyTitle: active['propertyTitle'] as String? ?? 'Active Lease',
        baseRent: baseRent,
        serviceCharge: serviceCharge,
        securityDeposit: securityDeposit,
        totalPayable: baseRent + serviceCharge,
        landlordName: active['ownerName'] as String? ?? 'Property Owner',
        dueByLabel: dueByLabel,
      ),
      records: records,
    );
  }

  Future<PaymentSubmissionData> _submit({
    required SubmissionMode mode,
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
    int? customAmount,
    String? paymentCategory,
    Uint8List? attachmentBytes,
  }) async {
    final active = await _loadActiveAgreement();
    if (active == null) {
      throw Exception('No active lease found for submitting rent payment.');
    }
    final ownerId = active['ownerId'] as String? ?? '';
    final partyErr =
        validateDistinctParties(ownerId: ownerId, tenantId: tenantId);
    if (partyErr != null) throw Exception(partyErr);

    final rawTitle = active['propertyTitle'] as String? ?? 'Active Property';
    final parts = rawTitle.split('•');
    final propertyTitle = parts.first.trim();
    final unitLabel = parts.length > 1 ? parts.sublist(1).join('•').trim() : '';

    final baseRent = (active['monthlyRent'] as num?)?.toInt() ?? 0;
    final serviceCharge = (active['serviceCharge'] as num?)?.toInt() ?? 0;
    final total =
        (customAmount != null && customAmount > 0) ? customAmount : (baseRent + serviceCharge);
    final now = DateTime.now();
    final startMillis = (active['startDateMillis'] as num?)?.toInt();
    final leaseStart = startMillis != null
        ? DateTime.fromMillisecondsSinceEpoch(startMillis)
        : now;
    final billingBase = leaseStart.isAfter(now) ? leaseStart : now;
    final monthStr = DateFormat('MMMM yyyy').format(billingBase);
    final cat = (paymentCategory ?? '').trim();
    final effectiveRentMonth = (cat.isNotEmpty && cat != 'Monthly Rent + Service')
        ? '$cat • $monthStr'
        : monthStr;

    final paymentId = 'pay-${now.millisecondsSinceEpoch}';
    final propertyId = active['propertyId'] as String? ?? '';
    var proofBlobId = '';
    if (attachmentBytes != null && attachmentBytes.isNotEmpty) {
      final compressed = await ImageCompressor.compressToLimit(attachmentBytes);
      final sizeErr = FirestoreBlobStorageService.validateBytes(compressed);
      if (sizeErr != null) {
        throw Exception(sizeErr);
      }
      proofBlobId = await FirestoreBlobStorageService(firestore: _firestore)
          .uploadBlob(
        collection: RentleyMediaCollection.paymentProofs,
        documentId: paymentId,
        bytes: compressed,
        ownerUid: tenantId,
        metadata: {
          'partnerUid': ownerId,
          'propertyId': propertyId,
        },
      );
    }
    final isCash = mode == SubmissionMode.cashHandover;

    final payload = paymentToFirestoreMap(
      id: paymentId,
      agreementId: active['id'] as String? ?? '',
      propertyId: propertyId,
      propertyTitle: propertyTitle,
      unitLabel: unitLabel,
      ownerId: ownerId,
      ownerName: active['ownerName'] as String? ?? 'Property Owner',
      tenantId: tenantId,
      tenantName: tenantName,
      amount: total,
      rentMonth: effectiveRentMonth,
      method: isCash ? 'Cash' : 'Digital Proof',
      mode: mode,
      submittedAtLabel: paidAtLabel,
      proofDescription: (attachmentName ?? '').trim().isNotEmpty
          ? attachmentName!.trim()
          : (isCash ? 'Cash handover confirmation' : 'Digital payment proof'),
      reference: (transactionRef ?? '').trim(),
      proofBlobId: proofBlobId,
      status: OwnerPaymentStatus.pending,
    );

    await _firestore.collection('payments').doc(paymentId).set({
      ...payload,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await CrossUserNotificationService.notifyUser(
      recipientUid: ownerId,
      title: isCash ? 'Cash Rent Handover Submitted' : 'New Rent Payment Proof',
      body:
          '$tenantName submitted ৳$total ($effectiveRentMonth) proof for $rawTitle.',
      route: AppRoutes.ownerPayments,
      firestore: _firestore,
    );

    return getSubmissionData();
  }

  @override
  Future<PaymentSubmissionData> submitDigitalProof({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
    int? customAmount,
    String? paymentCategory,
    Uint8List? attachmentBytes,
  }) =>
      _submit(
        mode: SubmissionMode.digitalProof,
        paidAtLabel: paidAtLabel,
        transactionRef: transactionRef,
        attachmentName: attachmentName,
        customAmount: customAmount,
        paymentCategory: paymentCategory,
        attachmentBytes: attachmentBytes,
      );

  @override
  Future<PaymentSubmissionData> submitCashHandover({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
    int? customAmount,
    String? paymentCategory,
    Uint8List? attachmentBytes,
  }) =>
      _submit(
        mode: SubmissionMode.cashHandover,
        paidAtLabel: paidAtLabel,
        transactionRef: transactionRef,
        attachmentName: attachmentName,
        customAmount: customAmount,
        paymentCategory: paymentCategory,
        attachmentBytes: attachmentBytes,
      );

  @override
  Future<PaymentSubmissionData> confirmDepositReturn(String paymentId) async {
    final docRef = _firestore.collection('payments').doc(paymentId);
    final snap = await docRef.get();
    await docRef.set({
      'status': OwnerPaymentStatus.confirmed.name,
      'rejectionReason': '',
      'verifiedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final ownerId = snap.data()?['ownerId'] as String? ?? '';
    final propTitle = snap.data()?['propertyTitle'] as String? ?? 'your lease';
    if (ownerId.isNotEmpty) {
      await CrossUserNotificationService.notifyUser(
        recipientUid: ownerId,
        title: 'Security Deposit Return Confirmed',
        body: '$tenantName confirmed receipt of the returned security deposit for $propTitle.',
        route: AppRoutes.ownerPayments,
        firestore: _firestore,
      );
    }
    return getSubmissionData();
  }

  @override
  Future<PaymentSubmissionData> rejectDepositReturn(
    String paymentId,
    String reason,
  ) async {
    final docRef = _firestore.collection('payments').doc(paymentId);
    final snap = await docRef.get();
    await docRef.set({
      'status': OwnerPaymentStatus.rejected.name,
      'rejectionReason': reason,
      'verifiedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final ownerId = snap.data()?['ownerId'] as String? ?? '';
    final propTitle = snap.data()?['propertyTitle'] as String? ?? 'your lease';
    if (ownerId.isNotEmpty) {
      await CrossUserNotificationService.notifyUser(
        recipientUid: ownerId,
        title: 'Deposit Return Disputed by Tenant',
        body: '$tenantName disputed the security deposit return for $propTitle: $reason',
        route: AppRoutes.ownerPayments,
        firestore: _firestore,
      );
    }
    return getSubmissionData();
  }
}
=======
>>>>>>> parent of 9bcdfe7 (Samia 2)
