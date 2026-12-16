// JSON-ready from day one — when Firebase arrives,
// these same models parse Firestore data unchanged.

enum SpecIcon { bed, bath, space, elevation }

enum AmenityIcon { generator, parking, guard, lift, intercom, balcony }

class PropertyDetail {
  final String id;
  // NEW UPDATE (Mini Phase 3.2 - Preserve real Owner UID for self-rental guard & profile routing)
  final String ownerId;
  final String categoryLabel; // "Residential • Apt 5C"
  final bool moveInReady;
  final String title;
  final String address;
  final int photoCount;
  final double monthlyRent;
  final double advanceDeposit;
  final String depositNote; // "(2 Months Security Deposit)"
  final List<PropertySpec> specs;
  final LandlordSummary landlord;
  final List<LedgerBreakdownRow> ledger;
  final List<PropertyAmenity> amenities;
  final bool isOccupied;
  final String contractInfo;

  const PropertyDetail({
    required this.id,
    this.ownerId = 'owner-rafiq',
    required this.categoryLabel,
    required this.moveInReady,
    required this.title,
    required this.address,
    required this.photoCount,
    required this.monthlyRent,
    required this.advanceDeposit,
    required this.depositNote,
    required this.specs,
    required this.landlord,
    required this.ledger,
    required this.amenities,
    this.isOccupied = false,
    this.contractInfo = '',
  });

  factory PropertyDetail.fromJson(Map<String, dynamic> json) {
    return PropertyDetail(
      id: json['id'] as String,
      ownerId: json['ownerId'] as String? ?? 'owner-rafiq',
      categoryLabel: json['categoryLabel'] as String,
      moveInReady: json['moveInReady'] as bool,
      title: json['title'] as String,
      address: json['address'] as String,
      photoCount: json['photoCount'] as int,
      monthlyRent: (json['monthlyRent'] as num).toDouble(),
      advanceDeposit: (json['advanceDeposit'] as num).toDouble(),
      depositNote: json['depositNote'] as String,
      specs: (json['specs'] as List<dynamic>)
          .map((e) => PropertySpec.fromJson(e as Map<String, dynamic>))
          .toList(),
      landlord: LandlordSummary.fromJson(json['landlord'] as Map<String, dynamic>),
      ledger: (json['ledger'] as List<dynamic>)
          .map((e) => LedgerBreakdownRow.fromJson(e as Map<String, dynamic>))
          .toList(),
      amenities: (json['amenities'] as List<dynamic>)
          .map((e) => PropertyAmenity.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PropertySpec {
  final SpecIcon icon;
  final String label; // "Bedrooms"
  final String value; // "3 Master Bed"

  const PropertySpec({required this.icon, required this.label, required this.value});

  factory PropertySpec.fromJson(Map<String, dynamic> json) => PropertySpec(
        icon: SpecIcon.values.byName(json['icon'] as String),
        label: json['label'] as String,
        value: json['value'] as String,
      );
}

class LandlordSummary {
  final String name;
  final String avatarUrl; // empty for now — Firebase Storage later
  final double rating;
  final int endorsements;
  final String promptLabel;   // "98% PROMPT"
  final String promptDetail;  // "Maintenance response within 24h"
  final String escrowLabel;   // "100% DEPOSIT"
  final String escrowDetail;  // "Fair return of advance deposit"

  const LandlordSummary({
    required this.name,
    required this.avatarUrl,
    required this.rating,
    required this.endorsements,
    required this.promptLabel,
    required this.promptDetail,
    required this.escrowLabel,
    required this.escrowDetail,
  });

  factory LandlordSummary.fromJson(Map<String, dynamic> json) => LandlordSummary(
        name: json['name'] as String,
        avatarUrl: json['avatarUrl'] as String? ?? '',
        rating: (json['rating'] as num).toDouble(),
        endorsements: json['endorsements'] as int,
        promptLabel: json['promptLabel'] as String,
        promptDetail: json['promptDetail'] as String,
        escrowLabel: json['escrowLabel'] as String,
        escrowDetail: json['escrowDetail'] as String,
      );
}

class LedgerBreakdownRow {
  final String label;   // "Base Monthly Rent"
  final String? subtext; // optional description line
  final String trailing; // "৳75,000" or "At Actual Meter"
  final bool highlightTrailing; // blue highlight (non-amount values)

  const LedgerBreakdownRow({
    required this.label,
    this.subtext,
    required this.trailing,
    this.highlightTrailing = false,
  });

  factory LedgerBreakdownRow.fromJson(Map<String, dynamic> json) =>
      LedgerBreakdownRow(
        label: json['label'] as String,
        subtext: json['subtext'] as String?,
        trailing: json['trailing'] as String,
        highlightTrailing: json['highlightTrailing'] as bool? ?? false,
      );
}

class PropertyAmenity {
  final AmenityIcon icon;
  final String title;
  final String? subtitle; // "Covered Slot B-4"

  const PropertyAmenity({required this.icon, required this.title, this.subtitle});

  factory PropertyAmenity.fromJson(Map<String, dynamic> json) => PropertyAmenity(
        icon: AmenityIcon.values.byName(json['icon'] as String),
        title: json['title'] as String,
        subtitle: json['subtitle'] as String?,
      );
}