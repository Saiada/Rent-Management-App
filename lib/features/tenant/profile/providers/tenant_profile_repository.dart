import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/tenant_profile_models.dart';

abstract class TenantProfileRepository {
  Future<TenantProfileData> getProfile(String tenantId);
}

// TEMPORARY — swap for FirebaseTenantProfileRepository later;
// change ONE line in tenant_profile_providers.dart.
class MockTenantProfileRepository implements TenantProfileRepository {
  @override
  Future<TenantProfileData> getProfile(String tenantId) async {
    await Future.delayed(const Duration(milliseconds: 500));

    // NEW UPDATE (Single Demo Account vs Clean User State)
    if (!isDemoAccount(tenantId)) {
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
