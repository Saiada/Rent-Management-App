// Models are JSON-ready from day one — when Firebase arrives,
// these same models parse Firestore data unchanged.

enum LedgerEntryType { payment, notice }

class TenantDashboardData {
  final String tenantFullName;
  final String propertyName;
  final String unitName;
  final String area;
  final double monthlyRent;
  final double serviceCharge;
  final DateTime rentDueDate;
  final bool rentPaid;
  final LeaseDetails? activeLease;
  final List<LedgerEntry> ledger;

  const TenantDashboardData({
    required this.tenantFullName,
    required this.propertyName,
    required this.unitName,
    required this.area,
    required this.monthlyRent,
    required this.serviceCharge,
    required this.rentDueDate,
    required this.rentPaid,
    required this.activeLease,
    required this.ledger,
  });

  factory TenantDashboardData.fromJson(Map<String, dynamic> json) {
    return TenantDashboardData(
      tenantFullName: json['tenantFullName'] as String,
      propertyName: json['propertyName'] as String,
      unitName: json['unitName'] as String,
      area: json['area'] as String,
      monthlyRent: (json['monthlyRent'] as num).toDouble(),
      serviceCharge: (json['serviceCharge'] as num).toDouble(),
      rentDueDate: DateTime.parse(json['rentDueDate'] as String),
      rentPaid: json['rentPaid'] as bool,
      activeLease: json['activeLease'] == null
          ? null
          : LeaseDetails.fromJson(json['activeLease'] as Map<String, dynamic>),
      ledger: (json['ledger'] as List<dynamic>)
          .map((e) => LedgerEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class LeaseDetails {
  final String propertyPhotoUrl; // empty for now — Firebase Storage later
  final String title;
  final String specs;
  final String address;
  final String leaseLengthLabel;
  final String ownerId;
  final String landlordName;
  final String landlordPhone;
  final String landlordPhotoUrl;
  final double landlordRating;
  final DateTime leaseStart;
  final DateTime leaseEnd;
  final double securityDeposit;
  final bool vacateAcceptedByOwner;

  const LeaseDetails({
    required this.propertyPhotoUrl,
    required this.title,
    required this.specs,
    required this.address,
    required this.leaseLengthLabel,
    this.ownerId = '',
    required this.landlordName,
    this.landlordPhone = '',
    required this.landlordPhotoUrl,
    required this.landlordRating,
    required this.leaseStart,
    required this.leaseEnd,
    required this.securityDeposit,
    this.vacateAcceptedByOwner = false,
  });

  factory LeaseDetails.fromJson(Map<String, dynamic> json) {
    return LeaseDetails(
      propertyPhotoUrl: json['propertyPhotoUrl'] as String? ?? '',
      title: json['title'] as String,
      specs: json['specs'] as String,
      address: json['address'] as String,
      leaseLengthLabel: json['leaseLengthLabel'] as String,
      ownerId: json['ownerId'] as String? ?? '',
      landlordName: json['landlordName'] as String,
      landlordPhone: json['landlordPhone'] as String? ?? '',
      landlordPhotoUrl: json['landlordPhotoUrl'] as String? ?? '',
      landlordRating: (json['landlordRating'] as num).toDouble(),
      leaseStart: DateTime.parse(json['leaseStart'] as String),
      leaseEnd: DateTime.parse(json['leaseEnd'] as String),
      securityDeposit: (json['securityDeposit'] as num).toDouble(),
      vacateAcceptedByOwner: json['vacateAcceptedByOwner'] as bool? ?? false,
    );
  }
}

class LedgerEntry {
  final LedgerEntryType type;
  final String title;
  final String detail;
  final DateTime? date;

  const LedgerEntry({
    required this.type,
    required this.title,
    required this.detail,
    this.date,
  });

  factory LedgerEntry.fromJson(Map<String, dynamic> json) {
    return LedgerEntry(
      type: LedgerEntryType.values.byName(json['type'] as String),
      title: json['title'] as String,
      detail: json['detail'] as String,
      date: json['date'] == null ? null : DateTime.parse(json['date'] as String),
    );
  }
}