enum ApplicationType { directApply, editRequest }

enum ApplicationStatus { pending, approved, rejected, withdrawn }

class RentalApplicationModel {
  final String id;
  final String propertyId;
  final String ownerId;
  final String tenantId;
  final String tenantName;
  final String tenantNidNumber;
  final String leaseLinkToken;
  final ApplicationType type;
  final int? proposedMonthlyRent;
  final int? proposedDeposit;
  final int? proposedDurationMonths;
  final String editNote;
  final String occupation;
  final int? monthlyIncome;
  final String householdSize;
  final DateTime? moveInDate;
  final ApplicationStatus status;
  final DateTime? tenantBiometricConfirmedAt;
  final DateTime? ownerDecisionAt;
  final String? rejectionReason;
  final String? agreementId;
  final DateTime createdAt;

  const RentalApplicationModel({
    required this.id,
    required this.propertyId,
    required this.ownerId,
    required this.tenantId,
    required this.tenantName,
    this.tenantNidNumber = '',
    this.leaseLinkToken = '',
    this.type = ApplicationType.directApply,
    this.proposedMonthlyRent,
    this.proposedDeposit,
    this.proposedDurationMonths,
    this.editNote = '',
    this.occupation = '',
    this.monthlyIncome,
    this.householdSize = '',
    this.moveInDate,
    this.status = ApplicationStatus.pending,
    this.tenantBiometricConfirmedAt,
    this.ownerDecisionAt,
    this.rejectionReason,
    this.agreementId,
    required this.createdAt,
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

  factory RentalApplicationModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return RentalApplicationModel(
      id: id ?? (map['id'] as String? ?? ''),
      propertyId: map['propertyId'] as String? ?? '',
      ownerId: map['ownerId'] as String? ?? '',
      tenantId: map['tenantId'] as String? ?? '',
      tenantName: map['tenantName'] as String? ?? '',
      tenantNidNumber: map['tenantNidNumber'] as String? ?? '',
      leaseLinkToken: map['leaseLinkToken'] as String? ?? '',
      type: ApplicationType.values.byName(
        map['type'] as String? ?? ApplicationType.directApply.name,
      ),
      proposedMonthlyRent: (map['proposedMonthlyRent'] as num?)?.toInt(),
      proposedDeposit: (map['proposedDeposit'] as num?)?.toInt(),
      proposedDurationMonths: (map['proposedDurationMonths'] as num?)?.toInt(),
      editNote: map['editNote'] as String? ?? '',
      occupation: map['occupation'] as String? ?? '',
      monthlyIncome: (map['monthlyIncome'] as num?)?.toInt(),
      householdSize: map['householdSize'] as String? ?? '',
      moveInDate: _parseDate(map['moveInDateMillis']),
      status: ApplicationStatus.values.byName(
        map['status'] as String? ?? ApplicationStatus.pending.name,
      ),
      tenantBiometricConfirmedAt:
          _parseDate(map['tenantBiometricConfirmedAtMillis']),
      ownerDecisionAt: _parseDate(map['ownerDecisionAtMillis']),
      rejectionReason: map['rejectionReason'] as String?,
      agreementId: map['agreementId'] as String?,
      createdAt: _parseDate(map['createdAtMillis']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'propertyId': propertyId,
        'ownerId': ownerId,
        'tenantId': tenantId,
        'tenantName': tenantName,
        'tenantNidNumber': tenantNidNumber,
        'leaseLinkToken': leaseLinkToken,
        'type': type.name,
        'proposedMonthlyRent': proposedMonthlyRent,
        'proposedDeposit': proposedDeposit,
        'proposedDurationMonths': proposedDurationMonths,
        'editNote': editNote,
        'occupation': occupation,
        'monthlyIncome': monthlyIncome,
        'householdSize': householdSize,
        'moveInDateMillis': moveInDate?.millisecondsSinceEpoch,
        'status': status.name,
        'tenantBiometricConfirmedAtMillis':
            tenantBiometricConfirmedAt?.millisecondsSinceEpoch,
        'ownerDecisionAtMillis': ownerDecisionAt?.millisecondsSinceEpoch,
        'rejectionReason': rejectionReason,
        'agreementId': agreementId,
        'createdAtMillis': createdAt.millisecondsSinceEpoch,
      };
}

// NEW UPDATE (Mini Phase 4.1 - Negotiation <-> Counter-Offer Communication Thread)
class LeaseNegotiationMessage {
  final String senderRole; // 'tenant' or 'owner'
  final String senderName;
  final String message;
  final int? proposedRent;
  final String timestampLabel;

  const LeaseNegotiationMessage({
    required this.senderRole,
    required this.senderName,
    required this.message,
    this.proposedRent,
    required this.timestampLabel,
  });

  factory LeaseNegotiationMessage.fromMap(Map<String, dynamic> map) =>
      LeaseNegotiationMessage(
        senderRole: map['senderRole'] as String? ?? 'tenant',
        senderName: map['senderName'] as String? ?? '',
        message: map['message'] as String? ?? '',
        proposedRent: (map['proposedRent'] as num?)?.toInt(),
        timestampLabel: map['timestampLabel'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'senderRole': senderRole,
        'senderName': senderName,
        'message': message,
        'proposedRent': proposedRent,
        'timestampLabel': timestampLabel,
      };
}
