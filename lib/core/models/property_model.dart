enum PropertyStatus { available, occupied, archived }

class PropertyModel {
  final String id;
  final String ownerId;
  final String ownerName;
  final String title;
  final String unitLabel;
  final String floorLevel;
  final String description;
  final String address;
  final String area;
  final int bedrooms;
  final int bathrooms;
  final int balconies;
  final int sqft;
  final List<String> amenities;
  final List<String> photoIds;
  final int monthlyRent;
  final int securityDeposit;
  final int serviceCharge;
  final int rentDueDay;
  final int minDurationMonths;
  final int maxDurationMonths;
  final int noticePeriodDays;
  final String tenantPreference;
  final String houseRules;
  final PropertyStatus status;
  final String? activeAgreementId;
  final String leaseLinkToken;
  final DateTime? availableFrom;
  final DateTime createdAt;

  const PropertyModel({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.title,
    required this.unitLabel,
    this.floorLevel = '',
    this.description = '',
    required this.address,
    required this.area,
    required this.bedrooms,
    required this.bathrooms,
    this.balconies = 0,
    required this.sqft,
    this.amenities = const [],
    this.photoIds = const [],
    required this.monthlyRent,
    required this.securityDeposit,
    this.serviceCharge = 0,
    this.rentDueDay = 5,
    this.minDurationMonths = 6,
    this.maxDurationMonths = 24,
    this.noticePeriodDays = 60,
    this.tenantPreference = 'Any',
    this.houseRules = '',
    this.status = PropertyStatus.available,
    this.activeAgreementId,
    required this.leaseLinkToken,
    this.availableFrom,
    required this.createdAt,
  });

  String get leaseDeepLink => 'rentley://lease/$leaseLinkToken';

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

  factory PropertyModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return PropertyModel(
      id: id ?? (map['id'] as String? ?? ''),
      ownerId: map['ownerId'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? '',
      title: map['title'] as String? ?? '',
      unitLabel: map['unitLabel'] as String? ?? '',
      floorLevel: map['floorLevel'] as String? ?? '',
      description: map['description'] as String? ?? '',
      address: map['address'] as String? ?? '',
      area: map['area'] as String? ?? '',
      bedrooms: (map['bedrooms'] as num?)?.toInt() ?? 0,
      bathrooms: (map['bathrooms'] as num?)?.toInt() ?? 0,
      balconies: (map['balconies'] as num?)?.toInt() ?? 0,
      sqft: (map['sqft'] as num?)?.toInt() ?? 0,
      amenities: List<String>.from(map['amenities'] as List? ?? const []),
      photoIds: List<String>.from(map['photoIds'] as List? ?? const []),
      monthlyRent: (map['monthlyRent'] as num?)?.toInt() ?? 0,
      securityDeposit: (map['securityDeposit'] as num?)?.toInt() ?? 0,
      serviceCharge: (map['serviceCharge'] as num?)?.toInt() ?? 0,
      rentDueDay: (map['rentDueDay'] as num?)?.toInt() ?? 5,
      minDurationMonths: (map['minDurationMonths'] as num?)?.toInt() ?? 6,
      maxDurationMonths: (map['maxDurationMonths'] as num?)?.toInt() ?? 24,
      noticePeriodDays: (map['noticePeriodDays'] as num?)?.toInt() ?? 60,
      tenantPreference: map['tenantPreference'] as String? ?? 'Any',
      houseRules: map['houseRules'] as String? ?? '',
      status: PropertyStatus.values.byName(
        map['status'] as String? ?? PropertyStatus.available.name,
      ),
      activeAgreementId: map['activeAgreementId'] as String?,
      leaseLinkToken: map['leaseLinkToken'] as String? ?? '',
      availableFrom: _parseDate(map['availableFromMillis']),
      createdAt: _parseDate(map['createdAtMillis']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'title': title,
        'unitLabel': unitLabel,
        'floorLevel': floorLevel,
        'description': description,
        'address': address,
        'area': area,
        'bedrooms': bedrooms,
        'bathrooms': bathrooms,
        'balconies': balconies,
        'sqft': sqft,
        'amenities': amenities,
        'photoIds': photoIds,
        'monthlyRent': monthlyRent,
        'securityDeposit': securityDeposit,
        'serviceCharge': serviceCharge,
        'rentDueDay': rentDueDay,
        'minDurationMonths': minDurationMonths,
        'maxDurationMonths': maxDurationMonths,
        'noticePeriodDays': noticePeriodDays,
        'tenantPreference': tenantPreference,
        'houseRules': houseRules,
        'status': status.name,
        'activeAgreementId': activeAgreementId,
        'leaseLinkToken': leaseLinkToken,
        'availableFromMillis': availableFrom?.millisecondsSinceEpoch,
        'createdAtMillis': createdAt.millisecondsSinceEpoch,
      };
}
