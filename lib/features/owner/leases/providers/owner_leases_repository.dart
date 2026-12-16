import '../../../../core/constants/demo_account.dart';
// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import '../../../../core/models/application_model.dart';
import '../../../../core/models/owner_workspace_models.dart';

abstract class OwnerLeasesRepository {
  Future<OwnerLeasesWorkspace> getWorkspace(String ownerEmail);
}

// TODO(Phase 3 - Member 3): Swap MockOwnerLeasesRepository for FirebaseOwnerLeasesRepository
class MockOwnerLeasesRepository implements OwnerLeasesRepository {
  @override
  Future<OwnerLeasesWorkspace> getWorkspace(String ownerEmail) async {
    await Future.delayed(const Duration(milliseconds: 350));
    if (!isDemoAccount(ownerEmail)) {
      return const OwnerLeasesWorkspace();
    }
    return OwnerLeasesWorkspace(
      activeLeases: [
        OwnerActiveLease(
          id: 'lease-owner-2b',
          propertyId: 'prop-owner-2b',
          propertyTitle: 'Green View Residency Flat 2B',
          address: 'Road 5, Dhanmondi, Dhaka',
          tenantId: 'tenant-samira-002',
          tenantName: 'Samira Khan',
          tenantOccupation: 'Product Designer',
          tenantPhone: '+8801711223344',
          tenantEmail: 'samira@example.com',
          tenantNid: '19942695847000311',
          monthlyRent: 38000,
          securityDeposit: 76000,
          serviceCharge: 2500,
          startDate: DateTime(2026, 2, 1),
          endDate: DateTime(2027, 1, 31),
          paymentMethod: 'bKash / Bank Transfer',
          noticeDays: 60,
        ),
        OwnerActiveLease(
          id: 'lease-owner-3a',
          propertyId: 'prop-owner-3a',
          propertyTitle: 'Meadow Park Flat 3A',
          address: 'Road 12, Uttara Sector 7, Dhaka',
          tenantId: 'tenant-rahim-003',
          tenantName: 'Rahim Hasan',
          tenantOccupation: 'Lecturer',
          tenantPhone: '+8801812345678',
          tenantEmail: 'rahim@example.com',
          tenantNid: '19901234567000422',
          monthlyRent: 35000,
          securityDeposit: 70000,
          serviceCharge: 2000,
          startDate: DateTime(2026, 4, 1),
          endDate: DateTime(2027, 3, 31),
          paymentMethod: 'Cash Handover',
          noticeDays: 30,
        ),
      ],
      applications: const [
        OwnerApplicationItem(
          id: 'oapp-1',
          propertyId: 'prop-owner-1c',
          propertyTitle: 'Palm Residency',
          unitLabel: 'Flat 1C',
          tenantId: 'tenant-farhan-004',
          tenantName: 'Farhan Ahmed',
          tenantOccupation: 'Financial Analyst',
          tenantPhone: '+8801911223344',
          tenantEmail: 'farhan@example.com',
          nidNumber: '19951234567890123',
          nidReviewed: true,
          tenantRating: 4.9,
          monthlyRent: 30000,
          proposedRent: 28000,
          negotiationNote: 'Would it be possible to agree on ৳ 28,000/mo for a 24-month stay?',
          submittedAtLabel: 'Today, 11:20 AM',
          status: OwnerApplicationStatus.negotiating,
          requestedMoveInMonth: 'February 2027',
          hasCurrentActiveLease: true,
          currentLeaseEndLabel: '31 Jan 2027',
          vacateNoticeSubmitted: true,
          sharePhoneBeforeApproval: false,
          messages: [
            LeaseNegotiationMessage(
              senderRole: 'tenant',
              senderName: 'Farhan Ahmed',
              message:
                  'Would it be possible to agree on ৳ 28,000/mo for a 24-month stay?',
              proposedRent: 28000,
              timestampLabel: 'Today, 11:20 AM',
            ),
          ],
        ),
        OwnerApplicationItem(
          id: 'oapp-2',
          propertyId: 'prop-owner-1c',
          propertyTitle: 'Palm Residency',
          unitLabel: 'Flat 1C',
          tenantId: 'tenant-tania-005',
          tenantName: 'Tania Sultana',
          tenantOccupation: 'Banker',
          tenantPhone: '+8801611223344',
          tenantEmail: 'tania@example.com',
          nidNumber: '1234567890',
          nidReviewed: false,
          tenantRating: 4.8,
          monthlyRent: 30000,
          submittedAtLabel: 'Yesterday',
          status: OwnerApplicationStatus.pending,
          requestedMoveInMonth: 'Immediate',
          hasCurrentActiveLease: true,
          currentLeaseEndLabel: '30 Jun 2027',
          vacateNoticeSubmitted: false,
          sharePhoneBeforeApproval: true,
          messages: [
            LeaseNegotiationMessage(
              senderRole: 'tenant',
              senderName: 'Tania Sultana',
              message:
                  'Looking to move in cleanly; opted in to share my phone if you wish to schedule a viewing.',
              timestampLabel: 'Yesterday',
            ),
          ],
        ),
      ],
      templates: const [
        OwnerLeaseTemplate(
          id: 'tpl-2b',
          propertyId: 'prop-owner-2b',
          propertyTitle: 'Green View Residency Flat 2B',
          propertyAddress: 'Road 5, Dhanmondi, Dhaka',
          monthlyRent: 38000,
          securityDeposit: 76000,
          serviceCharge: 2500,
          leaseDurationMonths: 12,
          noticeDays: 60,
          paymentMethod: 'bKash / Bank Transfer',
          tenantPaysUtilities: true,
          renewalByMutualAgreement: true,
        ),
        OwnerLeaseTemplate(
          id: 'tpl-1c',
          propertyId: 'prop-owner-1c',
          propertyTitle: 'Palm Residency Flat 1C',
          propertyAddress: 'Block E, Bashundhara R/A, Dhaka',
          monthlyRent: 30000,
          securityDeposit: 60000,
          serviceCharge: 2000,
          leaseDurationMonths: 12,
          noticeDays: 30,
          paymentMethod: 'Bank Transfer',
          tenantPaysUtilities: true,
          renewalByMutualAgreement: true,
        ),
      ],
    );
  }
}
