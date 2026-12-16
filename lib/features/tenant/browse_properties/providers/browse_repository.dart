import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/browse_properties_models.dart';
import '../../../../core/models/owner_models.dart';
import '../../../../core/services/property_firestore_mapper.dart';

abstract class BrowseRepository {
  Future<List<PropertyListing>> getVacantProperties({
    String? excludeOwnerId,
    String? userEmail,
  });

  /// Exact-match NID lookup. Returns [] for anything that is not a
  /// full 17-digit NID so partial typing never hits the "backend".
  Future<List<OwnerSummary>> searchOwnersByNid(String nidDigits);
}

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
  Future<List<PropertyListing>> getVacantProperties({
    String? excludeOwnerId,
    String? userEmail,
  }) async {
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

// NEW UPDATE (Mini Phase 3.2 - Live Firestore Browse with No Self-Rental Filter)
class FirebaseBrowseRepository implements BrowseRepository {
  final FirebaseFirestore? _firestoreOverride;
  final MockBrowseRepository _demoFallback;

  FirebaseBrowseRepository({
    FirebaseFirestore? firestore,
    MockBrowseRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _demoFallback = demoFallback ?? MockBrowseRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<List<PropertyListing>> getVacantProperties({
    String? excludeOwnerId,
    String? userEmail,
  }) async {
    if (isDemoAccount(userEmail)) {
      return _demoFallback.getVacantProperties(
        excludeOwnerId: excludeOwnerId,
        userEmail: userEmail,
      );
    }
    final snap = await _firestore.collection('properties').get();
    final excluded = (excludeOwnerId ?? '').trim();
    final listings = snap.docs
        .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
        .where((data) {
          final ownerId = (data['ownerId'] as String? ?? '').trim();
          if (excluded.isNotEmpty && ownerId == excluded) return false;
          return true;
        })
        .map((data) => listingFromFirestoreMap(data['id'] as String, data))
        .toList()
      ..sort((a, b) {
        if (a.isOccupied == b.isOccupied) return 0;
        return a.isOccupied ? 1 : -1;
      });
    return listings;
  }

  @override
  Future<List<OwnerSummary>> searchOwnersByNid(String nidDigits) async {
    if (nidDigits.length != 17) return const [];
    final snap = await _firestore
        .collection('users')
        .where('nid.nidNumber', isEqualTo: nidDigits)
        .get();
    final results = <OwnerSummary>[];
    for (final doc in snap.docs) {
      final data = doc.data();
      final roles = (data['roles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[];
      if (!roles.contains('propertyOwner') &&
          data['accountType'] != 'propertyOwner') {
        continue;
      }
      final nid = data['nid'] as Map<String, dynamic>?;
      final address = (nid?['address'] as String? ?? '').trim();
      final area = address.isNotEmpty ? address.split(',').last.trim() : 'Dhaka';
      results.add(
        OwnerSummary(
          id: doc.id,
          name: (data['fullName'] as String? ?? '').trim().isNotEmpty
              ? data['fullName'] as String
              : 'Verified Owner',
          nidNumber: nid?['nidNumber'] as String? ?? nidDigits,
          area: area.isEmpty ? 'Dhaka' : area,
          propertyCount: 0,
          rating: (data['avgRating'] as num?)?.toDouble() ?? 0.0,
          reviewCount: (data['ratingCount'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return results;
  }
}