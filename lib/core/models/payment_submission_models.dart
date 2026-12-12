// JSON-ready from day one — the owner's monthly invoice arrives
// as this exact shape from Firestore later. Nothing here changes
// when the backend lands.

enum SubmissionMode { digitalProof, cashHandover }

enum PaymentRecordStatus { pendingApproval, approved, cashConfirmed }

class RentInvoice {
  final String id;
  final String monthLabel;     // "May 2025"
  final String propertyTitle;  // "Skyline Terrace • Apt 5C"
  final double baseRent;
  final double serviceCharge;
  final double totalPayable;
  final String landlordName;
  final String dueByLabel;     // "05 May 2025"

  const RentInvoice({
    required this.id,
    required this.monthLabel,
    required this.propertyTitle,
    required this.baseRent,
    required this.serviceCharge,
    required this.totalPayable,
    required this.landlordName,
    required this.dueByLabel,
  });

  factory RentInvoice.fromJson(Map<String, dynamic> json) => RentInvoice(
        id: json['id'] as String,
        monthLabel: json['monthLabel'] as String,
        propertyTitle: json['propertyTitle'] as String,
        baseRent: (json['baseRent'] as num).toDouble(),
        serviceCharge: (json['serviceCharge'] as num).toDouble(),
        totalPayable: (json['totalPayable'] as num).toDouble(),
        landlordName: json['landlordName'] as String,
        dueByLabel: json['dueByLabel'] as String,
      );
}

class PaymentRecord {
  final String id;
  final SubmissionMode mode;
  final String amountLabel;      // "৳83,000"
  final String submittedAtLabel; // "01 May 2025, 11:30 AM"
  final PaymentRecordStatus status;

  const PaymentRecord({
    required this.id,
    required this.mode,
    required this.amountLabel,
    required this.submittedAtLabel,
    required this.status,
  });

  factory PaymentRecord.fromJson(Map<String, dynamic> json) => PaymentRecord(
        id: json['id'] as String,
        mode: SubmissionMode.values.byName(json['mode'] as String),
        amountLabel: json['amountLabel'] as String,
        submittedAtLabel: json['submittedAtLabel'] as String,
        status: PaymentRecordStatus.values.byName(json['status'] as String),
      );
}

class PaymentSubmissionData {
  final RentInvoice? invoice; // null when no active lease / no invoice yet
  final List<PaymentRecord> records;

  const PaymentSubmissionData({required this.invoice, required this.records});

  factory PaymentSubmissionData.fromJson(Map<String, dynamic> json) =>
      PaymentSubmissionData(
        invoice: json['invoice'] == null
            ? null
            : RentInvoice.fromJson(json['invoice'] as Map<String, dynamic>),
        records: (json['records'] as List<dynamic>)
            .map((e) => PaymentRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}