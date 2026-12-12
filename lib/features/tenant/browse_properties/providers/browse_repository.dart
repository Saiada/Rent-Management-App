import '../../../../core/models/browse_properties_models.dart';
import '../../../../core/models/owner_models.dart';

abstract class BrowseRepository {
  Future<List<PropertyListing>> getVacantProperties();

  /// Exact-match NID lookup. Returns [] for anything that is not a
  /// full 17-digit NID so partial typing never hits the "backend".
  Future<List<OwnerSummary>> searchOwnersByNid(String nidDigits);
}

// TEMPORARY — the backend teammate replaces this class with
// FirebaseBrowseRepository and changes ONE line in browse_providers.dart.
class MockBrowseRepository implements BrowseRepository {
  // Owners are keyed by NID so both search and the owner profile
  // page read from the same source of truth.
  //
  // DEMO NIDs you can type into the browse search box (17 digits):
  //   Rafiqul Islam : 19635581234000179
  //   Dr. M. Karim  : 19581234567000123
  //   Farhana C.    : 19667778899000123
  static const _owners = [
    OwnerSummary(
      id: 'owner-rafiq',
      name: 'Engr. Rafiqul Islam',
      nidNumber: '19635581234000179',
      area: 'Banani',
      propertyCount: 3,
      rating: 4.92,
      reviewCount: 28,
    ),
    OwnerSummary(
      id: 'owner-karim',
      name: 'Dr. M. Karim',
      nidNumber: '19581234567000123',
      area: 'Dhanmondi',
      propertyCount: 2,
      rating: 5.0,
      reviewCount: 19,
    ),
    OwnerSummary(
      id: 'owner-farhana',
      name: 'Farhana Chowdhury',
      nidNumber: '19667778899000123',
      area: 'Gulshan',
      propertyCount: 4,
      rating: 4.9,
      reviewCount: 34,
    ),
  ];

  @override
  Future<List<OwnerSummary>> searchOwnersByNid(String nidDigits) async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (nidDigits.length != 17) return const [];
    return _owners.where((o) => o.nidNumber == nidDigits).toList();
  }

  @override
  Future<List<PropertyListing>> getVacantProperties() async {
    await Future.delayed(const Duration(milliseconds: 800));

    return const [
      PropertyListing(
        id: 'prop-001',
        title: 'Skyline Terrace',
        unitLabel: 'Unit 3B',
        address: 'Road 11, Block D, Banani, Dhaka',
        area: 'Banani',
        photoUrl: '',
        beds: 3,
        baths: 3,
        sqft: 2100,
        extraSpec: '4th Floor',
        status: PropertyStatus.readyForLease,
        landlordName: 'Engr. Rafiqul Islam',
        landlordRating: 4.92,
        monthlyRent: 78000,
        serviceCharge: 8000,
        rentNote: 'Service charge ৳8,000 extra',
      ),
      PropertyListing(
        id: 'prop-002',
        title: 'Greenwood Heights',
        unitLabel: 'Unit 2A',
        address: 'Road 8A, Dhanmondi Residential Area, Dhaka',
        area: 'Dhanmondi',
        photoUrl: '',
        beds: 2,
        baths: 2,
        sqft: 1450,
        extraSpec: 'Generator Backup',
        status: PropertyStatus.instantLease,
        landlordName: 'Dr. M. Karim',
        landlordRating: 5.0,
        monthlyRent: 52000,
        serviceCharge: 0,
        rentNote: 'All utility sub-meters separate',
      ),
      PropertyListing(
        id: 'prop-003',
        title: 'Lakeview Horizon',
        unitLabel: 'Penthouse Suite',
        address: 'Gulshan 2, Near Park Road, Dhaka',
        area: 'Gulshan',
        photoUrl: '',
        beds: 4,
        baths: 4,
        sqft: 3200,
        extraSpec: '2 Car Parking',
        status: PropertyStatus.newListing,
        landlordName: 'Farhana Chowdhury',
        landlordRating: 4.9,
        monthlyRent: 120000,
        serviceCharge: 0,
        rentNote: 'Exclusive rooftop access included',
      ),
      PropertyListing(
        id: 'prop-004',
        title: 'Banani Crest',
        unitLabel: 'Unit 7A',
        address: 'Road 27, Banani, Dhaka',
        area: 'Banani',
        photoUrl: '',
        beds: 3,
        baths: 2,
        sqft: 1800,
        extraSpec: '6th Floor',
        status: PropertyStatus.readyForLease,
        landlordName: 'Mahmudul Hasan',
        landlordRating: 4.7,
        monthlyRent: 65000,
        serviceCharge: 6000,
        rentNote: 'Service charge ৳6,000 extra',
      ),
      PropertyListing(
        id: 'prop-005',
        title: 'Gulshan Grande',
        unitLabel: 'Unit 12B',
        address: 'Road 90, Gulshan 2, Dhaka',
        area: 'Gulshan',
        photoUrl: '',
        beds: 3,
        baths: 3,
        sqft: 2400,
        extraSpec: 'Lift + Generator Backup',
        status: PropertyStatus.instantLease,
        landlordName: 'Nasrin Akter',
        landlordRating: 4.85,
        monthlyRent: 95000,
        serviceCharge: 10000,
        rentNote: 'Service charge ৳10,000 extra',
      ),
      PropertyListing(
        id: 'prop-006',
        title: 'Dhanmondi Residency',
        unitLabel: 'Unit 4C',
        address: 'Road 5, Dhanmondi, Dhaka',
        area: 'Dhanmondi',
        photoUrl: '',
        beds: 2,
        baths: 2,
        sqft: 1250,
        extraSpec: '3rd Floor',
        status: PropertyStatus.readyForLease,
        landlordName: 'Tanvir Ahmed',
        landlordRating: 4.6,
        monthlyRent: 45000,
        serviceCharge: 5000,
        rentNote: 'Service charge ৳5,000 extra',
      ),
    ];
  }
}