import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/models/owner_models.dart';
import '../../../../core/services/profile_firestore_mapper.dart';

abstract class OwnerProfileRepository {
  Future<OwnerProfileData> getOwnerProfile(String ownerId);
}

// TEMPORARY — swap for FirebaseOwnerProfileRepository later;
// change ONE line in owner_profile_providers.dart.
class MockOwnerProfileRepository implements OwnerProfileRepository {
  static const _profiles = {
    'owner-rafiq': OwnerProfileData(
      id: 'owner-rafiq',
      name: 'Engr. Rafiqul Islam',
      nidNumber: '19635581234000179',
      area: 'Banani, Dhaka',
      rating: 4.92,
      reviewCount: 28,
      memberSinceLabel: '2021',
      responseRateLabel: '98%',
      properties: [
        OwnerPropertyItem(
          id: 'prop-001',
          title: 'Skyline Terrace • Unit 3B',
          address: 'Road 11, Block D, Banani',
          rentLabel: '৳78,000 / month',
        ),
        OwnerPropertyItem(
          id: 'prop-004',
          title: 'Banani Crest • Unit 7A',
          address: 'Road 27, Banani',
          rentLabel: '৳65,000 / month',
        ),
      ],
      reviews: [
        OwnerReviewItem(
          authorName: 'Tanvir Ahmed',
          contextLabel: 'Tenant • Skyline Terrace 3B • 24 months',
          rating: 5.0,
          text:
              'Genuine, responsive owner. Deposit returned in full within a week of handover.',
          verifiedLabel: 'Verified tenancy record',
        ),
        OwnerReviewItem(
          authorName: 'Sadia Rahman',
          contextLabel: 'Tenant • Banani Crest 7A • 12 months',
          rating: 4.8,
          text:
              'Repairs handled fast through the app. Rent receipts always on time.',
          verifiedLabel: 'Verified tenancy record',
        ),
      ],
    ),
    'owner-karim': OwnerProfileData(
      id: 'owner-karim',
      name: 'Dr. M. Karim',
      nidNumber: '19581234567000123',
      area: 'Dhanmondi, Dhaka',
      rating: 5.0,
      reviewCount: 19,
      memberSinceLabel: '2020',
      responseRateLabel: '100%',
      properties: [
        OwnerPropertyItem(
          id: 'prop-002',
          title: 'Greenwood Heights • Unit 2A',
          address: 'Road 8A, Dhanmondi',
          rentLabel: '৳52,000 / month',
        ),
      ],
      reviews: [
        OwnerReviewItem(
          authorName: 'Kamrul Hassan',
          contextLabel: 'Tenant • Greenwood Heights 2A • 24 months',
          rating: 5.0,
          text:
              'Dr. Karim is an exceptional landlord. Very respectful, handles maintenance issues promptly, and keeps the building immaculate.',
          verifiedLabel: 'Blockchain-anchored tenancy completion',
        ),
        OwnerReviewItem(
          authorName: 'Nusrat Jahan',
          contextLabel: 'Tenant • Greenwood Heights 4B • 18 months',
          rating: 5.0,
          text:
              'Extremely transparent with utility bills and lease terms. Never faced any issues during my stay.',
          verifiedLabel: 'Verified tenancy record',
        ),
      ],
    ),
    'owner-farhana': OwnerProfileData(
      id: 'owner-farhana',
      name: 'Farhana Chowdhury',
      nidNumber: '19667778899000123',
      area: 'Gulshan, Dhaka',
      rating: 4.9,
      reviewCount: 34,
      memberSinceLabel: '2019',
      responseRateLabel: '97%',
      properties: [
        OwnerPropertyItem(
          id: 'prop-003',
          title: 'Lakeview Horizon • Penthouse',
          address: 'Gulshan 2, Near Park Road',
          rentLabel: '৳1,20,000 / month',
        ),
      ],
      reviews: [
        OwnerReviewItem(
          authorName: 'Imran Khan',
          contextLabel: 'Tenant • Lakeview Horizon • 36 months',
          rating: 4.9,
          text:
              'Wonderful property management and a very professional landlord. Any minor appliance fix was sorted within 24 hours.',
          verifiedLabel: 'Formal check-out audit signed',
        ),
      ],
    ),
  };

  @override
  Future<OwnerProfileData> getOwnerProfile(String ownerId) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final profile = _profiles[ownerId];
    if (profile == null) throw Exception('Owner not found.');
    return profile;
  }
}

// NEW UPDATE (Mini Phase 4.2 - Live Firestore Owner Profile for Tenant inspection)
class FirebaseOwnerProfileRepository implements OwnerProfileRepository {
  final FirebaseFirestore? _firestoreOverride;
  final MockOwnerProfileRepository _demoFallback;

  FirebaseOwnerProfileRepository({
    FirebaseFirestore? firestore,
    MockOwnerProfileRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _demoFallback = demoFallback ?? MockOwnerProfileRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<OwnerProfileData> getOwnerProfile(String ownerId) async {
    if (ownerId.startsWith('owner-')) {
      return _demoFallback.getOwnerProfile(ownerId);
    }
    final userSnap = await _firestore.collection('users').doc(ownerId).get();
    if (!userSnap.exists || userSnap.data() == null) {
      return OwnerProfileData(
        id: ownerId,
        name: 'Verified Owner',
        nidNumber: '',
        area: 'Dhaka',
        rating: 0.0,
        reviewCount: 0,
        memberSinceLabel: '2026',
        responseRateLabel: '—',
        properties: const [],
        reviews: const [],
      );
    }
    final propsSnap = await _firestore
        .collection('properties')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    final ratingsSnap = await _firestore
        .collection('ratings')
        .where('toUid', isEqualTo: ownerId)
        .get();
    final tenantRatings = ratingsSnap.docs
        .map((d) => d.data())
        .where((r) => r['fromRole'] == 'tenant')
        .toList();

    return ownerProfileFromFirestore(
      ownerId: ownerId,
      userData: userSnap.data()!,
      propertyDocs: propsSnap.docs
          .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
          .toList(),
      tenantRatings: tenantRatings,
    );
  }
}