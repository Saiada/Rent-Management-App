enum PaymentMethod { bkash, nagad, bank, cash }

enum PaymentStatus { pending, confirmed, rejected }

class PaymentModel {
  final String id;
  final String agreementId;
  final String propertyId;
  final String propertyTitle;
  final String ownerId;
  final String tenantId;
  final String tenantName;
  /// Format `YYYY-MM`, e.g. `2026-12`.
  final String billingMonth;
  final int amount;
  final PaymentMethod method;
  final String transactionRef;
  final String proofDocId;
  final PaymentStatus status;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? rejectionReason;

  const PaymentModel({
    required this.id,
    required this.agreementId,
    required this.propertyId,
    this.propertyTitle = '',
    required this.ownerId,
    required this.tenantId,
    this.tenantName = '',
    required this.billingMonth,
    required this.amount,
    required this.method,
    this.transactionRef = '',
    this.proofDocId = '',
    this.status = PaymentStatus.pending,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.rejectionReason,
  });

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String) return DateTime.tryParse(v);
    if (v is DateTime) return v;
    try {
      return (v as dynamic).toDate() as DateTime;
    } catch (_) {
      return null;
    }
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return PaymentModel(
      id: id ?? (map['id'] as String? ?? ''),
      agreementId: map['agreementId'] as String? ?? '',
      propertyId: map['propertyId'] as String? ?? '',
      propertyTitle: map['propertyTitle'] as String? ?? '',
      ownerId: map['ownerId'] as String? ?? '',
      tenantId: map['tenantId'] as String? ?? '',
      tenantName: map['tenantName'] as String? ?? '',
      billingMonth: map['billingMonth'] as String? ?? '',
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      method: PaymentMethod.values.byName(
        map['method'] as String? ?? PaymentMethod.bkash.name,
      ),
      transactionRef: map['transactionRef'] as String? ?? '',
      proofDocId: map['proofDocId'] as String? ?? '',
      status: PaymentStatus.values.byName(
        map['status'] as String? ?? PaymentStatus.pending.name,
      ),
      submittedAt: _parseDate(map['submittedAtMillis']) ?? DateTime.now(),
      reviewedAt: _parseDate(map['reviewedAtMillis']),
      reviewedBy: map['reviewedBy'] as String?,
      rejectionReason: map['rejectionReason'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'agreementId': agreementId,
        'propertyId': propertyId,
        'propertyTitle': propertyTitle,
        'ownerId': ownerId,
        'tenantId': tenantId,
        'tenantName': tenantName,
        'billingMonth': billingMonth,
        'amount': amount,
        'method': method.name,
        'transactionRef': transactionRef,
        'proofDocId': proofDocId,
        'status': status.name,
        'submittedAtMillis': submittedAt.millisecondsSinceEpoch,
        'reviewedAtMillis': reviewedAt?.millisecondsSinceEpoch,
        'reviewedBy': reviewedBy,
        'rejectionReason': rejectionReason,
      };
}
