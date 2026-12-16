import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/tenant_profile_models.dart';
import '../../../../core/services/profile_firestore_mapper.dart';

abstract class TenantProfileRepository {
  Future<TenantProfileData> getProfile(String tenantId, {String? email});
}

class MockTenantProfileRepository implements TenantProfileRepository {
  @override
  Future<TenantProfileData> getProfile(
    String tenantId, {
    String? email,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    // NEW UPDATE (Single Demo Account vs Clean User State)
    if (!isDemoAccount(email ?? tenantId)) {
      return const TenantProfileData(
        occupation: 'Rentley Tenant',
        location: 'Bangladesh',
        onTimePayCount: 0,
        totalCycles: 0,
        unitCareRating: 0.0,
        unitCareLabel: 'New',
        depositBackLabel: '—',
        activeAgreementTitle: '',
        activeAgreementAddress: '',
        activeAgreementSinceLabel: '',
        reviews: [],
      );
    }

    return const TenantProfileData(
      occupation: 'Software Architect',
      location: 'Dhaka',
      onTimePayCount: 48,
      totalCycles: 48,
      unitCareRating: 5.0,
      unitCareLabel: 'Pristine',
      depositBackLabel: 'Zero Dispute',
      activeAgreementTitle: 'Skyline Terrace Apt 5C',
      activeAgreementAddress: 'Road 11, Banani',
      activeAgreementSinceLabel: 'Since May 2026',
      reviews: [
        OwnerReview(
          authorName: 'Dr. M. Karim',
          authorContextLabel: 'Owner • Flat 7A, Dhanmondi',
          rating: 5.0,
          text:
              'Kamrul stayed in our Dhanmondi flat for 2 years. Absolutely stellar tenant, never delayed a single transfer, and left the flat spotlessly clean.',
          verifiedLabel: 'Verified tenancy completion',
        ),
        OwnerReview(
          authorName: 'Farhana Chowdhury',
          authorContextLabel: 'Owner • Road 9, Banani DOHS',
          rating: 4.9,
          text:
              'Hassle-free 24 months. Communicative, respectful, and treated the home as his own.',
          verifiedLabel: 'Formal check-out review',
        ),
        OwnerReview(
          authorName: 'Tanvir Ahmed',
          authorContextLabel: 'Owner • Road 5, Dhanmondi',
          rating: 4.8,
          text:
              'Paid every month on the 1st, no reminders needed. Would rent to him again without hesitation.',
          verifiedLabel: 'Verified tenancy record',
        ),
        OwnerReview(
          authorName: 'Nasrin Akter',
          authorContextLabel: 'Owner • Gulshan 2',
          rating: 4.9,
          text:
              'Professional and straightforward. Handover was spotless and the deposit audit took one day.',
          verifiedLabel: 'Verified tenancy record',
        ),
      ],
    );
  }
}

// NEW UPDATE (Mini Phase 4.2 - Live Firestore Tenant Profile & Metrics)
class FirebaseTenantProfileRepository implements TenantProfileRepository {
  final FirebaseFirestore? _firestoreOverride;
  final MockTenantProfileRepository _demoFallback;

  FirebaseTenantProfileRepository({
    FirebaseFirestore? firestore,
    MockTenantProfileRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _demoFallback = demoFallback ?? MockTenantProfileRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<TenantProfileData> getProfile(
    String tenantId, {
    String? email,
  }) async {
    if (isDemoAccount(email ?? tenantId)) {
      return _demoFallback.getProfile(tenantId, email: email);
    }
    if (tenantId.trim().isEmpty) {
      return _demoFallback.getProfile('', email: '');
    }

    final userSnap = await _firestore.collection('users').doc(tenantId).get();
    final userData = userSnap.data() ?? const <String, dynamic>{};

    final agreementsSnap = await _firestore
        .collection('agreements')
        .where('tenantId', isEqualTo: tenantId)
        .get();
    Map<String, dynamic>? activeAgreement;
    for (final doc in agreementsSnap.docs) {
      if ((doc.data()['status'] as String? ?? 'active') == 'active') {
        activeAgreement = doc.data();
        break;
      }
    }

    final paymentsSnap = await _firestore
        .collection('payments')
        .where('tenantId', isEqualTo: tenantId)
        .get();
    final ratingsSnap = await _firestore
        .collection('ratings')
        .where('toUid', isEqualTo: tenantId)
        .get();
    final ownerRatings = ratingsSnap.docs
        .map((d) => d.data())
        .where((r) => r['fromRole'] == 'propertyOwner')
        .toList();

    return tenantProfileFromFirestore(
      userData: userData,
      activeAgreement: activeAgreement,
      paymentDocs: paymentsSnap.docs.map((d) => d.data()).toList(),
      ownerRatings: ownerRatings,
    );
  }
}
