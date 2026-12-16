// JSON-ready from day one — when Firebase arrives,
// these same models parse Firestore data unchanged.

enum PropertyStatus { readyForLease, instantLease, newListing }

class PropertyListing {
  final String id;
  final String title;            // "Skyline Terrace"
  final String unitLabel;        // "Unit 3B"
  final String address;          // "Road 11, Block D, Banani, Dhaka"
  final String area;             // "Banani" — used for filter chips
  final String photoUrl;         // empty for now — Firebase Storage later
  final int beds;
  final int baths;
  final int sqft;
  final String extraSpec;        // "4th Floor" / "Generator Backup" / "2 Car Parking"
  final PropertyStatus status;
  final String landlordName;
  final double landlordRating;
  final double monthlyRent;
  final double serviceCharge;
  final String rentNote;         // "Service charge ৳8,000 extra"
  final bool isOccupied;
  final String contractInfo;

  const PropertyListing({
    required this.id,
    required this.title,
    required this.unitLabel,
    required this.address,
    required this.area,
    required this.photoUrl,
    required this.beds,
    required this.baths,
    required this.sqft,
    required this.extraSpec,
    required this.status,
    required this.landlordName,
    required this.landlordRating,
    required this.monthlyRent,
    required this.serviceCharge,
    required this.rentNote,
    this.isOccupied = false,
    this.contractInfo = '',
  });

  String get fullTitle => '$title • $unitLabel';

  factory PropertyListing.fromJson(Map<String, dynamic> json) {
    return PropertyListing(
      id: json['id'] as String,
      title: json['title'] as String,
      unitLabel: json['unitLabel'] as String,
      address: json['address'] as String,
      area: json['area'] as String,
      photoUrl: json['photoUrl'] as String? ?? '',
      beds: json['beds'] as int,
      baths: json['baths'] as int,
      sqft: json['sqft'] as int,
      extraSpec: json['extraSpec'] as String,
      status: PropertyStatus.values.byName(json['status'] as String),
      landlordName: json['landlordName'] as String,
      landlordRating: (json['landlordRating'] as num).toDouble(),
      monthlyRent: (json['monthlyRent'] as num).toDouble(),
      serviceCharge: (json['serviceCharge'] as num).toDouble(),
      rentNote: json['rentNote'] as String,
      isOccupied: json['isOccupied'] as bool? ?? false,
      contractInfo: json['contractInfo'] as String? ?? '',
    );
  }
}