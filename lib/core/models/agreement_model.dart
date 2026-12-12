enum AgreementStatus {
  pendingTenant,
  pendingOwner,
  active,
  completed,
  terminated,
  rejected,
}

class RentalAgreementModel {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String unitLabel;
  final String ownerId;
  final String ownerName;
  final String tenantId;
  final String tenantName;
  final String? applicationId;
  final int monthlyRent;
  final int securityDeposit;
  final int serviceCharge;
  final int rentDueDay;
  final int durationMonths;
  final DateTime startDate;
  final DateTime endDate;
  final int noticePeriodDays;
  final List<String> terms;
  final AgreementStatus status;
  final DateTime? tenantConfirmedAt;
  final String? tenantAuthMethod;
  final DateTime? ownerConfirmedAt;
  final String? ownerAuthMethod;
  final bool wasEditedFromRequest;
  final DateTime createdAt;

  const RentalAgreementModel({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    this.unitLabel = '',
    required this.ownerId,
    required this.ownerName,
    required this.tenantId,
    required this.tenantName,
    this.applicationId,
    required this.monthlyRent,
    required this.securityDeposit,
    this.serviceCharge = 0,
    this.rentDueDay = 5,
    this.durationMonths = 12,
    required this.startDate,
    required this.endDate,
    this.noticePeriodDays = 60,
    this.terms = const [],
    this.status = AgreementStatus.pendingTenant,
    this.tenantConfirmedAt,
    this.tenantAuthMethod,
    this.ownerConfirmedAt,
    this.ownerAuthMethod,
    this.wasEditedFromRequest = false,
    required this.createdAt,
  });

  int get totalMonthlyDue => monthlyRent + serviceCharge;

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

  factory RentalAgreementModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return RentalAgreementModel(
      id: id ?? (map['id'] as String? ?? ''),
      propertyId: map['propertyId'] as String? ?? '',
      propertyTitle: map['propertyTitle'] as String? ?? '',
      unitLabel: map['unitLabel'] as String? ?? '',
      ownerId: map['ownerId'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? '',
      tenantId: map['tenantId'] as String? ?? '',
      tenantName: map['tenantName'] as String? ?? '',
      applicationId: map['applicationId'] as String?,
      monthlyRent: (map['monthlyRent'] as num?)?.toInt() ?? 0,
      securityDeposit: (map['securityDeposit'] as num?)?.toInt() ?? 0,
      serviceCharge: (map['serviceCharge'] as num?)?.toInt() ?? 0,
      rentDueDay: (map['rentDueDay'] as num?)?.toInt() ?? 5,
      durationMonths: (map['durationMonths'] as num?)?.toInt() ?? 12,
      startDate: _parseDate(map['startDateMillis']) ?? DateTime.now(),
      endDate: _parseDate(map['endDateMillis']) ?? DateTime.now(),
      noticePeriodDays: (map['noticePeriodDays'] as num?)?.toInt() ?? 60,
      terms: List<String>.from(map['terms'] as List? ?? const []),
      status: AgreementStatus.values.byName(
        map['status'] as String? ?? AgreementStatus.pendingTenant.name,
      ),
      tenantConfirmedAt: _parseDate(map['tenantConfirmedAtMillis']),
      tenantAuthMethod: map['tenantAuthMethod'] as String?,
      ownerConfirmedAt: _parseDate(map['ownerConfirmedAtMillis']),
      ownerAuthMethod: map['ownerAuthMethod'] as String?,
      wasEditedFromRequest: map['wasEditedFromRequest'] as bool? ?? false,
      createdAt: _parseDate(map['createdAtMillis']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'propertyId': propertyId,
        'propertyTitle': propertyTitle,
        'unitLabel': unitLabel,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'tenantId': tenantId,
        'tenantName': tenantName,
        'applicationId': applicationId,
        'monthlyRent': monthlyRent,
        'securityDeposit': securityDeposit,
        'serviceCharge': serviceCharge,
        'rentDueDay': rentDueDay,
        'durationMonths': durationMonths,
        'startDateMillis': startDate.millisecondsSinceEpoch,
        'endDateMillis': endDate.millisecondsSinceEpoch,
        'noticePeriodDays': noticePeriodDays,
        'terms': terms,
        'status': status.name,
        'tenantConfirmedAtMillis': tenantConfirmedAt?.millisecondsSinceEpoch,
        'tenantAuthMethod': tenantAuthMethod,
        'ownerConfirmedAtMillis': ownerConfirmedAt?.millisecondsSinceEpoch,
        'ownerAuthMethod': ownerAuthMethod,
        'wasEditedFromRequest': wasEditedFromRequest,
        'createdAtMillis': createdAt.millisecondsSinceEpoch,
      };
}
