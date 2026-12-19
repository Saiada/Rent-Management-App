import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/validators.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/models/payment_submission_models.dart';
import '../../../../core/services/payment_rating_mapper.dart';

abstract class PaymentSubmissionRepository {
  Future<PaymentSubmissionData> getSubmissionData();
  Future<PaymentSubmissionData> submitDigitalProof({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
  });
  Future<PaymentSubmissionData> submitCashHandover({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
  });
}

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
  }) async {
    _add(mode: SubmissionMode.digitalProof, submittedAtLabel: paidAtLabel);
    return _data();
  }

  @override
  Future<PaymentSubmissionData> submitCashHandover({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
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
      );
    }
    return _data();
  }
}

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
    final baseRent = (active['monthlyRent'] as num?)?.toDouble() ?? 0;
    final serviceCharge = (active['serviceCharge'] as num?)?.toDouble() ?? 0;
    final monthLabel = DateFormat('MMMM yyyy').format(now);
    final dueByLabel = '05 ${DateFormat('MMM yyyy').format(now)}';

    final paymentsSnap = await _firestore
        .collection('payments')
        .where('tenantId', isEqualTo: tenantId)
        .get();
    final records = paymentsSnap.docs
        .map((d) => tenantPaymentRecordFromFirestoreMap(d.id, d.data()))
        .toList();

    return PaymentSubmissionData(
      invoice: RentInvoice(
        id: 'inv-${active['id']}-${DateFormat('yyyy-MM').format(now)}',
        monthLabel: monthLabel,
        propertyTitle: active['propertyTitle'] as String? ?? 'Active Lease',
        baseRent: baseRent,
        serviceCharge: serviceCharge,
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
    final total = baseRent + serviceCharge;
    final now = DateTime.now();
    final paymentId = 'pay-${now.millisecondsSinceEpoch}';
    final isCash = mode == SubmissionMode.cashHandover;

    final payload = paymentToFirestoreMap(
      id: paymentId,
      agreementId: active['id'] as String? ?? '',
      propertyId: active['propertyId'] as String? ?? '',
      propertyTitle: propertyTitle,
      unitLabel: unitLabel,
      ownerId: ownerId,
      ownerName: active['ownerName'] as String? ?? 'Property Owner',
      tenantId: tenantId,
      tenantName: tenantName,
      amount: total,
      rentMonth: DateFormat('MMMM yyyy').format(now),
      method: isCash ? 'Cash' : 'Digital Proof',
      mode: mode,
      submittedAtLabel: paidAtLabel,
      proofDescription: (attachmentName ?? '').trim().isNotEmpty
          ? attachmentName!.trim()
          : (isCash ? 'Cash handover confirmation' : 'Digital payment proof'),
      reference: (transactionRef ?? '').trim(),
      status: OwnerPaymentStatus.pending,
    );

    await _firestore.collection('payments').doc(paymentId).set({
      ...payload,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return getSubmissionData();
  }

  @override
  Future<PaymentSubmissionData> submitDigitalProof({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
  }) =>
      _submit(
        mode: SubmissionMode.digitalProof,
        paidAtLabel: paidAtLabel,
        transactionRef: transactionRef,
        attachmentName: attachmentName,
      );

  @override
  Future<PaymentSubmissionData> submitCashHandover({
    required String paidAtLabel,
    String? transactionRef,
    String? attachmentName,
  }) =>
      _submit(
        mode: SubmissionMode.cashHandover,
        paidAtLabel: paidAtLabel,
        transactionRef: transactionRef,
        attachmentName: attachmentName,
      );
}
