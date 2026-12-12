import '../../../../core/models/payment_submission_models.dart';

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
