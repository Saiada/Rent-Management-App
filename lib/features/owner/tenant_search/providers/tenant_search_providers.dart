import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/validators.dart';
import '../../../../core/models/owner_workspace_models.dart';

// TODO(Phase 3 - Member 3): Swap for Firestore users/ratings query by exact nidNumber
const _demoTenants = <TenantSearchResult>[
  TenantSearchResult(
    id: 'tenant-demo-001',
    fullName: 'Kamrul Hassan',
    nidNumber: '19922695847000182',
    occupation: 'Software Architect',
    area: 'Banani, Dhaka',
    trustScore: 98,
    avgRating: 4.9,
    completedLeases: 2,
    endorsementSummary:
        'Verified Rentley tenant with 48/48 on-time rent cycles and zero deposit disputes.',
    completedLeaseRecords: [
      TenantPastLeaseRecord(
        propertyTitle: 'House 14 • Flat 7A',
        location: 'Road 14, Dhanmondi, Dhaka',
        ownerName: 'Dr. M. Karim',
        periodLabel: '2023 – 2025 (24 mos)',
      ),
      TenantPastLeaseRecord(
        propertyTitle: 'Banani Crest • Apt 3B',
        location: 'Road 9, Banani DOHS, Dhaka',
        ownerName: 'Farhana Chowdhury',
        periodLabel: '2021 – 2023 (24 mos)',
      ),
    ],
    ownerReviews: [
      TenantReviewRecord(
        ownerName: 'Dr. M. Karim',
        propertyContext: 'House 14 • Flat 7A, Dhanmondi',
        rating: 5.0,
        comment:
            'Kamrul stayed in our Dhanmondi flat for 2 years. Never delayed a single payment and left the apartment spotless.',
        verifiedLabel: 'Verified tenancy completion',
      ),
      TenantReviewRecord(
        ownerName: 'Farhana Chowdhury',
        propertyContext: 'Road 9, Banani DOHS',
        rating: 4.9,
        comment:
            'Hassle-free 24 months. Communicative, respectful, and handled check-out smoothly.',
        verifiedLabel: 'Formal check-out review',
      ),
    ],
  ),
  TenantSearchResult(
    id: 'tenant-farhan-004',
    fullName: 'Farhan Ahmed',
    nidNumber: '19951234567890123',
    occupation: 'Financial Analyst',
    area: 'Gulshan 1, Dhaka',
    trustScore: 95,
    avgRating: 4.9,
    completedLeases: 1,
    endorsementSummary:
        'Prompt communicator; previous owner endorsed full security deposit return.',
    completedLeaseRecords: [
      TenantPastLeaseRecord(
        propertyTitle: 'Lakeview Garden • Apt 2C',
        location: 'Road 7, Gulshan 1, Dhaka',
        ownerName: 'Tanvir Ahmed',
        periodLabel: '2024 – 2025 (12 mos)',
      ),
    ],
    ownerReviews: [
      TenantReviewRecord(
        ownerName: 'Tanvir Ahmed',
        propertyContext: 'Lakeview Garden, Gulshan 1',
        rating: 4.9,
        comment:
            'Paid rent on the 1st every month and kept utilities settled before handover.',
        verifiedLabel: 'Verified tenancy record',
      ),
    ],
  ),
  TenantSearchResult(
    id: 'tenant-tania-005',
    fullName: 'Tania Sultana',
    nidNumber: '1234567890',
    occupation: 'Banker',
    area: 'Dhanmondi, Dhaka',
    trustScore: 92,
    avgRating: 4.8,
    completedLeases: 1,
    endorsementSummary:
        'Smart Card verified tenant with clean payment history and apartment upkeep.',
    completedLeaseRecords: [
      TenantPastLeaseRecord(
        propertyTitle: 'Rose Garden • Flat 4A',
        location: 'Road 4, Dhanmondi, Dhaka',
        ownerName: 'Nasrin Akter',
        periodLabel: '2024 – 2025 (12 mos)',
      ),
    ],
    ownerReviews: [
      TenantReviewRecord(
        ownerName: 'Nasrin Akter',
        propertyContext: 'Rose Garden, Dhanmondi',
        rating: 4.8,
        comment:
            'Very polite and responsible tenant. Apartment handed back cleanly.',
        verifiedLabel: 'Verified owner review',
      ),
    ],
  ),
];

final ownerTenantSearchQueryProvider = StateProvider<String>((ref) => '');

final ownerTenantNidLookupProvider =
    FutureProvider.family<TenantSearchResult?, String>((ref, rawNid) async {
  final digits = rawNid.replaceAll(RegExp(r'\D'), '');
  if (validateBdNid(digits) != null) return null;
  await Future.delayed(const Duration(milliseconds: 250));
  for (final t in _demoTenants) {
    if (t.nidNumber == digits) return t;
  }
  return null;
});

// NEW UPDATE (Mini Phase 2.1 Clickable Tenant Profile Without Typing NID)
TenantSearchResult resolveTenantProfileFromApplication(
  OwnerApplicationItem app,
) {
  for (final t in _demoTenants) {
    if (t.id == app.tenantId || t.nidNumber == app.nidNumber) {
      return t;
    }
  }
  return TenantSearchResult(
    id: app.tenantId,
    fullName: app.tenantName,
    nidNumber: app.nidNumber,
    occupation: app.tenantOccupation,
    area: 'Dhaka',
    trustScore: 90,
    avgRating: app.tenantRating,
    completedLeases: 0,
    endorsementSummary:
        'Verified Rentley applicant. No completed tenancy history yet.',
  );
}
