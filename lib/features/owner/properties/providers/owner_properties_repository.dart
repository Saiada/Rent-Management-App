import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/services/property_firestore_mapper.dart';

abstract class OwnerPropertiesRepository {
  Future<List<OwnerPropertyItem>> getProperties({
    required String ownerId,
    required String ownerEmail,
  });

  Future<void> saveProperty({
    required OwnerPropertyItem property,
    required String ownerId,
    required String ownerName,
    String ownerEmail = '',
    String ownerPhone = '',
    double ownerRating = 0.0,
    int ownerRatingCount = 0,
    OwnerLeaseTemplate? template,
  });

  Future<void> updateTemplateForVacantProperty({
    required OwnerLeaseTemplate template,
  });

  Future<void> markPropertyOccupied({
    required String propertyId,
    required String tenantName,
  });

  Future<List<OwnerLeaseTemplate>> getTemplatesForOwner({
    required String ownerId,
    required String ownerEmail,
  });
}

class MockOwnerPropertiesRepository implements OwnerPropertiesRepository {
  @override
  Future<List<OwnerPropertyItem>> getProperties({
    required String ownerId,
    required String ownerEmail,
  }) async {
    await Future.delayed(const Duration(milliseconds: 350));
    if (!isDemoAccount(ownerEmail)) {
      return const [];
    }
    return const [
      OwnerPropertyItem(
        id: 'prop-owner-2b',
        title: 'Green View Residency',
        unitLabel: 'Flat 2B',
        address: 'Road 5, Dhanmondi, Dhaka',
        area: 'Dhanmondi',
        bedrooms: 3,
        bathrooms: 2,
        balconies: 2,
        sqft: 1550,
        monthlyRent: 38000,
        securityDeposit: 76000,
        serviceCharge: 2500,
        amenities: ['Generator Backup', 'Lift / Elevator', '24/7 Security Guard'],
        occupied: true,
        tenantName: 'Samira Khan',
        tenantRating: 4.9,
        statusNote: 'Payment Pending Review',
        leaseLinkToken: 'gv-2b-demo',
      ),
      OwnerPropertyItem(
        id: 'prop-owner-3a',
        title: 'Meadow Park',
        unitLabel: 'Flat 3A',
        address: 'Road 12, Uttara Sector 7, Dhaka',
        area: 'Uttara',
        bedrooms: 2,
        bathrooms: 2,
        balconies: 1,
        sqft: 1200,
        monthlyRent: 35000,
        securityDeposit: 70000,
        serviceCharge: 2000,
        amenities: ['Generator Backup', 'CCTV Coverage'],
        occupied: true,
        tenantName: 'Rahim Hasan',
        tenantRating: 4.8,
        statusNote: 'Cash Proof Pending',
        leaseLinkToken: 'mp-3a-demo',
      ),
      OwnerPropertyItem(
        id: 'prop-owner-6b',
        title: 'Royal Orchid',
        unitLabel: 'Flat 6B',
        address: 'Avenue 3, Mirpur DOHS, Dhaka',
        area: 'Mirpur DOHS',
        bedrooms: 3,
        bathrooms: 2,
        balconies: 2,
        sqft: 1600,
        monthlyRent: 45000,
        securityDeposit: 90000,
        serviceCharge: 3000,
        amenities: ['Lift / Elevator', 'Car Parking', 'CCTV Coverage'],
        occupied: true,
        tenantName: 'Sadia Islam',
        tenantRating: 4.9,
        statusNote: 'Rent Paid',
        leaseLinkToken: 'ro-6b-demo',
      ),
      OwnerPropertyItem(
        id: 'prop-owner-1c',
        title: 'Palm Residency',
        unitLabel: 'Flat 1C',
        address: 'Block E, Bashundhara R/A, Dhaka',
        area: 'Bashundhara R/A',
        bedrooms: 2,
        bathrooms: 2,
        balconies: 1,
        sqft: 1150,
        monthlyRent: 30000,
        securityDeposit: 60000,
        serviceCharge: 2000,
        amenities: ['Generator Backup', '24/7 Security Guard'],
        occupied: false,
        statusNote: 'Ready to Share',
        leaseLinkToken: 'palm-1c-demo',
      ),
    ];
  }

  @override
  Future<void> saveProperty({
    required OwnerPropertyItem property,
    required String ownerId,
    required String ownerName,
    String ownerEmail = '',
    String ownerPhone = '',
    double ownerRating = 0.0,
    int ownerRatingCount = 0,
    OwnerLeaseTemplate? template,
  }) async {}

  @override
  Future<void> updateTemplateForVacantProperty({
    required OwnerLeaseTemplate template,
  }) async {}

  @override
  Future<void> markPropertyOccupied({
    required String propertyId,
    required String tenantName,
  }) async {}

  @override
  Future<List<OwnerLeaseTemplate>> getTemplatesForOwner({
    required String ownerId,
    required String ownerEmail,
  }) async =>
      const [];
}

// NEW UPDATE (Mini Phase 3.2 - Live Cloud Firestore Owner Properties & Template Sync)
class FirebaseOwnerPropertiesRepository implements OwnerPropertiesRepository {
  final FirebaseFirestore? _firestoreOverride;
  final FirebaseAuth? _authOverride;
  final MockOwnerPropertiesRepository _demoFallback;

  FirebaseOwnerPropertiesRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    MockOwnerPropertiesRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _authOverride = auth,
        _demoFallback = demoFallback ?? MockOwnerPropertiesRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _properties =>
      _firestore.collection('properties');

  String _resolveOwnerUid(String fallbackOwnerId) {
    if (_firestoreOverride != null) return fallbackOwnerId;
    final liveUid = (_authOverride ?? FirebaseAuth.instance).currentUser?.uid;
    if (liveUid == null || liveUid.trim().isEmpty) {
      throw Exception('Your session expired. Please sign out and sign in again.');
    }
    return liveUid;
  }

  @override
  Future<List<OwnerPropertyItem>> getProperties({
    required String ownerId,
    required String ownerEmail,
  }) async {
    if (isDemoAccount(ownerEmail)) {
      return _demoFallback.getProperties(
        ownerId: ownerId,
        ownerEmail: ownerEmail,
      );
    }
    final liveUid = _resolveOwnerUid(ownerId);
    if (liveUid.trim().isEmpty) return const [];
    final snap = await _properties.where('ownerId', isEqualTo: liveUid).get();
    final activeByPropId = <String, String>{};
    try {
      final agSnap = await _firestore
          .collection('agreements')
          .where('ownerId', isEqualTo: liveUid)
          .get();
      for (final agDoc in agSnap.docs) {
        final d = agDoc.data();
        if ((d['status'] as String? ?? 'active') == 'active') {
          final propId = d['propertyId'] as String? ?? '';
          final tName = d['tenantName'] as String? ?? 'Active Tenant';
          if (propId.isNotEmpty) {
            activeByPropId[propId] = tName;
          }
        }
      }
    } catch (_) {}
    final items = snap.docs.map((doc) {
      final item = propertyFromFirestoreMap(doc.id, doc.data());
      final activeTenant = activeByPropId[item.id];
      if (!item.occupied && activeTenant != null) {
        return item.copyWith(
          occupied: true,
          tenantName: activeTenant,
          statusNote: 'Active Lease',
        );
      }
      return item;
    }).toList();
    return items;
  }

  @override
  Future<void> saveProperty({
    required OwnerPropertyItem property,
    required String ownerId,
    required String ownerName,
    String ownerEmail = '',
    String ownerPhone = '',
    double ownerRating = 0.0,
    int ownerRatingCount = 0,
    OwnerLeaseTemplate? template,
  }) async {
    if (isDemoAccount(ownerEmail)) return;
    final liveUid = _resolveOwnerUid(ownerId);
    if (liveUid.trim().isEmpty) {
      throw Exception('Your session expired. Please sign out and sign in again.');
    }
    final map = propertyToFirestoreMap(
      property: property,
      ownerId: liveUid,
      ownerName: ownerName,
      ownerEmail: ownerEmail,
      ownerPhone: ownerPhone,
      ownerRating: ownerRating,
      ownerRatingCount: ownerRatingCount,
      template: template,
    );
    final docRef = _properties.doc(property.id);
    final existing = await docRef.get();
    await docRef.set({
      ...map,
      if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> updateTemplateForVacantProperty({
    required OwnerLeaseTemplate template,
  }) async {
    if (template.propertyId.trim().isEmpty) return;
    final docRef = _properties.doc(template.propertyId);
    final snap = await docRef.get();
    if (!snap.exists || snap.data() == null) return;
    // Guard: active (occupied) lease terms are only edited via tenant negotiation/counter-offer.
    if (snap.data()!['occupied'] == true) return;
    final noticePeriodLabel = template.noticeDays < 30
        ? '${template.noticeDays} Days'
        : '${(template.noticeDays / 30).round().clamp(1, 12)} ${(template.noticeDays / 30).round().clamp(1, 12) == 1 ? 'Month' : 'Months'}';
    await docRef.set({
      'monthlyRent': template.monthlyRent,
      'securityDeposit': template.securityDeposit,
      'serviceCharge': template.serviceCharge,
      'minLeaseDuration':
          '${template.leaseDurationMonths} ${template.leaseDurationMonths == 1 ? 'Month' : 'Months'}',
      'noticePeriod': noticePeriodLabel,
      'tenantPreference': template.tenantPreference,
      'houseRules': template.houseRules,
      'leaseTemplate': template.toJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> markPropertyOccupied({
    required String propertyId,
    required String tenantName,
  }) async {
    if (propertyId.trim().isEmpty) return;
    final docRef = _properties.doc(propertyId);
    final snap = await docRef.get();
    if (!snap.exists) return;
    await docRef.set({
      'occupied': true,
      'status': 'occupied',
      'tenantName': tenantName,
      'statusNote': 'Active Lease',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<List<OwnerLeaseTemplate>> getTemplatesForOwner({
    required String ownerId,
    required String ownerEmail,
  }) async {
    if (isDemoAccount(ownerEmail)) {
      return const [];
    }
    final liveUid = _resolveOwnerUid(ownerId);
    if (liveUid.trim().isEmpty) return const [];
    final snap = await _properties.where('ownerId', isEqualTo: liveUid).get();
    return snap.docs
        .map((doc) => templateFromFirestoreMap(doc.id, doc.data()))
        .toList();
  }
}
