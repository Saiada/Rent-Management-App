import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/models/property_detail_models.dart';
import '../../../../core/services/property_firestore_mapper.dart';

abstract class PropertyDetailRepository {
  Future<PropertyDetail> getPropertyDetail(String propertyId);
}

// TEMPORARY — the backend teammate replaces this class with
// FirebasePropertyDetailRepository and changes ONE line in
// property_detail_providers.dart. Nothing else in the app changes.
class MockPropertyDetailRepository implements PropertyDetailRepository {
  // Small per-listing table; everything else is composed below.
  static const _titles = {
    'prop-001': ('Skyline Terrace', 'Unit 3B', 'Road 11, Block D, Banani, Dhaka - 1213', 78000.0, 150000.0),
    'prop-002': ('Greenwood Heights', 'Unit 2A', 'Road 8A, Dhanmondi Residential Area, Dhaka - 1205', 52000.0, 100000.0),
    'prop-003': ('Lakeview Horizon', 'Penthouse Suite', 'Gulshan 2, Near Park Road, Dhaka - 1212', 120000.0, 240000.0),
    'prop-004': ('Banani Crest', 'Unit 7A', 'Road 27, Banani, Dhaka - 1213', 65000.0, 130000.0),
    'prop-005': ('Gulshan Grande', 'Unit 12B', 'Road 90, Gulshan 2, Dhaka - 1212', 95000.0, 190000.0),
    'prop-006': ('Dhanmondi Residency', 'Unit 4C', 'Road 5, Dhanmondi, Dhaka - 1205', 45000.0, 90000.0),
  };

  @override
  Future<PropertyDetail> getPropertyDetail(String propertyId) async {
    // Simulates network delay so you can see the loading state for real
    await Future.delayed(const Duration(milliseconds: 500));

    final base = _titles[propertyId] ?? _titles.values.first;

    return PropertyDetail(
      id: propertyId,
      categoryLabel: 'Residential • ${base.$2}',
      moveInReady: true,
      title: '${base.$1} • ${base.$2}',
      address: base.$3,
      photoCount: 8,
      monthlyRent: base.$4,
      advanceDeposit: base.$5,
      // UPDATED SECTION (Remove Escrow Wording)
      depositNote: '(2 Months Security Deposit)',
      specs: const [
        PropertySpec(icon: SpecIcon.bed, label: 'Bedrooms', value: '3 Master Bed'),
        PropertySpec(icon: SpecIcon.bath, label: 'Bathrooms', value: '3 Attached'),
        PropertySpec(icon: SpecIcon.space, label: 'Floor Space', value: '2,100 SQFT'),
        PropertySpec(icon: SpecIcon.elevation, label: 'Elevation', value: '5th Fl (Lift Access)'),
      ],
      landlord: const LandlordSummary(
        name: 'Engr. Rafiqul Islam',
        avatarUrl: '',
        rating: 4.92,
        endorsements: 28,
        promptLabel: '98% PROMPT',
        promptDetail: 'Maintenance response within 24h',
        // UPDATED SECTION (Remove Escrow Wording)
        escrowLabel: '100% DEPOSIT',
        escrowDetail: 'Fair return of advance deposit',
      ),
      ledger: [
        LedgerBreakdownRow(
          label: 'Base Monthly Rent',
          trailing: '৳${base.$4.toStringAsFixed(0)}',
        ),
        const LedgerBreakdownRow(
          label: 'Monthly Building Service Charge',
          subtext: '24/7 Security guard, twin lift upkeep, waste clearance',
          trailing: '৳8,000',
        ),
        LedgerBreakdownRow(
          label: 'Refundable Security Deposit',
          // UPDATED SECTION (Remove Escrow Wording)
          subtext: 'Recorded in your signed rental agreement',
          trailing: '৳${base.$5.toStringAsFixed(0)}',
        ),
        const LedgerBreakdownRow(
          label: 'Utility Connections',
          subtext: 'Prepaid Smart Card + Flat Water meter',
          trailing: 'At Actual Meter',
          highlightTrailing: true,
        ),
      ],
      amenities: const [
        PropertyAmenity(icon: AmenityIcon.generator, title: '24/7 Generator Backup'),
        PropertyAmenity(icon: AmenityIcon.parking, title: 'Dedicated Parking', subtitle: 'Covered Slot B-4'),
        PropertyAmenity(icon: AmenityIcon.guard, title: '24/7 Guard & CCTV'),
        PropertyAmenity(icon: AmenityIcon.lift, title: 'Passenger Lifts (Twin)'),
        PropertyAmenity(icon: AmenityIcon.intercom, title: 'Direct Intercom System'),
        PropertyAmenity(icon: AmenityIcon.balcony, title: '3 South-facing Balconies'),
      ],
    );
  }
}

// NEW UPDATE (Mini Phase 3.2 - Live Firestore Property Detail synced with Owner listing & template)
class FirebasePropertyDetailRepository implements PropertyDetailRepository {
  final FirebaseFirestore? _firestoreOverride;
  final MockPropertyDetailRepository _demoFallback;

  FirebasePropertyDetailRepository({
    FirebaseFirestore? firestore,
    MockPropertyDetailRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _demoFallback = demoFallback ?? MockPropertyDetailRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<PropertyDetail> getPropertyDetail(String propertyId) async {
    final snap = await _firestore.collection('properties').doc(propertyId).get();
    if (snap.exists && snap.data() != null) {
      return detailFromFirestoreMap(snap.id, snap.data()!);
    }
    return _demoFallback.getPropertyDetail(propertyId);
  }
}