// JSON-ready from day one — the OWNER-side flow (amenity checkboxes,
// amounts, fill-ins) produces this exact document shape in Firestore.
// This screen only renders + signs it; nothing here changes when
// the backend lands.

enum LeaseReviewStatus {
  awaitingTenantSignature,
  sentToLandlord, // tenant signed, waiting for landlord
  active,         // landlord signed — becomes the active lease
  rejected,
}

enum SignatureStatus { awaiting, signed }

class LeaseClause {
  final int number;
  final String title;
  final String body;

  const LeaseClause(
      {required this.number, required this.title, required this.body});

  factory LeaseClause.fromJson(Map<String, dynamic> json) => LeaseClause(
        number: json['number'] as int,
        title: json['title'] as String,
        body: json['body'] as String,
      );
}

class LeaseSignature {
  final String role;         // "Owner" / "Tenant"
  final String name;
  final String methodLabel;  // "Smart NID"
  final String nidNumber;    // "#42910543"
  final SignatureStatus status;
  final String? dateLabel;   // "24 APR" — null while awaiting

  const LeaseSignature({
    required this.role,
    required this.name,
    required this.methodLabel,
    required this.nidNumber,
    required this.status,
    this.dateLabel,
  });

  factory LeaseSignature.fromJson(Map<String, dynamic> json) =>
      LeaseSignature(
        role: json['role'] as String,
        name: json['name'] as String,
        methodLabel: json['methodLabel'] as String,
        nidNumber: json['nidNumber'] as String,
        status: SignatureStatus.values.byName(json['status'] as String),
        dateLabel: json['dateLabel'] as String?,
      );
}

class LeaseReviewData {
  final String id;
  final LeaseReviewStatus status;
  // NEW UPDATE (Feedback #2 - Clickable Owner Profile on Lease Review)
  final String ownerId;
  final String landlordName;
  final String propertyTitle;  // "Skyline Terrace • Apt 5C, Banani"
  final String zoneLabel;      // "Dhaka Zone 1213"
  final double agreedMonthlyRent;
  final double securityDeposit;
  final String depositNote;    // "Refundable Security Deposit"
  final String tenancyDuration;      // "12 Months"
  final String tenancyPeriod;        // "01 May '25 – 30 Apr '26"
  final String rentPaymentWindow;    // "1st to 5th"
  final String rentPaymentNote;      // "Every Calendar Month"
  final String deedTitle;            // "RESIDENTIAL TENANCY AGREEMENT DEED"
  final String deedSubtitle;         // "Under DMP Citizen Verification Registry..."
  final List<LeaseClause> clauses;
  final List<LeaseSignature> signatures;

  const LeaseReviewData({
    required this.id,
    required this.status,
    this.ownerId = 'owner-rafiq',
    required this.landlordName,
    required this.propertyTitle,
    required this.zoneLabel,
    required this.agreedMonthlyRent,
    required this.securityDeposit,
    required this.depositNote,
    required this.tenancyDuration,
    required this.tenancyPeriod,
    required this.rentPaymentWindow,
    required this.rentPaymentNote,
    required this.deedTitle,
    required this.deedSubtitle,
    required this.clauses,
    required this.signatures,
  });

  factory LeaseReviewData.fromJson(Map<String, dynamic> json) =>
      LeaseReviewData(
        id: json['id'] as String,
        status: LeaseReviewStatus.values.byName(json['status'] as String),
        ownerId: json['ownerId'] as String? ?? 'owner-rafiq',
        landlordName: json['landlordName'] as String,
        propertyTitle: json['propertyTitle'] as String,
        zoneLabel: json['zoneLabel'] as String,
        agreedMonthlyRent: (json['agreedMonthlyRent'] as num).toDouble(),
        securityDeposit: (json['securityDeposit'] as num).toDouble(),
        depositNote: json['depositNote'] as String,
        tenancyDuration: json['tenancyDuration'] as String,
        tenancyPeriod: json['tenancyPeriod'] as String,
        rentPaymentWindow: json['rentPaymentWindow'] as String,
        rentPaymentNote: json['rentPaymentNote'] as String,
        deedTitle: json['deedTitle'] as String,
        deedSubtitle: json['deedSubtitle'] as String,
        clauses: (json['clauses'] as List<dynamic>)
            .map((e) => LeaseClause.fromJson(e as Map<String, dynamic>))
            .toList(),
        signatures: (json['signatures'] as List<dynamic>)
            .map((e) => LeaseSignature.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}