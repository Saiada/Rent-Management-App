import '../../../../core/constants/demo_account.dart';
// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import '../../../../core/models/application_model.dart';
import '../../../../core/models/tenant_history_models.dart';

abstract class TenantHistoryRepository {
  Future<TenantHistoryData> getHistory(String tenantId);
}

// TEMPORARY — backend teammate swaps in FirebaseTenantHistoryRepository
// and changes ONE line in tenant_history_providers.dart.
class MockTenantHistoryRepository implements TenantHistoryRepository {
  @override
  Future<TenantHistoryData> getHistory(String tenantId) async {
    await Future.delayed(const Duration(milliseconds: 500));

    // NEW UPDATE (Single Demo Account vs Clean User State)
    if (!isDemoAccount(tenantId)) {
      return const TenantHistoryData(
        activeLease: null,
        pastTenancies: [],
        payments: [],
        requestedLeases: [],
      );
    }

    return TenantHistoryData(
      activeLease: ActiveLeaseInfo(
        title: 'Skyline Terrace • Apt 5C',
        address: 'Road 11, Block D, Banani, Dhaka',
        landlordName: 'Engr. Rafiqul Islam',
        landlordRating: 4.92,
        photoUrl: '',
        monthlyRent: 75000,
        escrowDeposit: 150000,
        leaseStart: DateTime(2026, 5, 1),
        leaseEnd: DateTime(2027, 4, 30),
      ),
      pastTenancies: const [
        PastTenancy(
          title: 'House 14 Dhanmondi',
          address: 'Road 14, Dhanmondi, Dhaka',
          periodLabel: '2023 – 2025',
          durationLabel: '24 mos completed',
          depositReturned: true,
        ),
        PastTenancy(
          title: 'Apt 3B Banani DOHS',
          address: 'Road 9, Banani DOHS, Dhaka',
          periodLabel: '2021 – 2023',
          durationLabel: '24 mos completed',
          depositReturned: true,
        ),
      ],
      payments: const [
        PaymentHistoryItem(
          id: 'pay-h1',
          amountLabel: '৳83,000',
          dateLabel: '01 Nov 2026, 10:15 AM',
          methodLabel: 'Digital Proof • CityTouch #CTX9948201',
          isCash: false,
          status: PaymentStatusKind.approved,
        ),
        PaymentHistoryItem(
          id: 'pay-h2',
          amountLabel: '৳83,000',
          dateLabel: '05 Oct 2026, 06:40 PM',
          methodLabel: 'Cash Handover',
          isCash: true,
          status: PaymentStatusKind.cashConfirmed,
        ),
        PaymentHistoryItem(
          id: 'pay-h3',
          amountLabel: '৳83,000',
          dateLabel: '01 Sep 2026, 11:05 AM',
          methodLabel: 'Digital Proof • bKash TrxID 9HX22K1LMN',
          isCash: false,
          status: PaymentStatusKind.approved,
        ),
      ],
      // NEW UPDATE (Requested Lease Panel)
      // UPDATED SECTION (Mini Phase 2.1 - Advance Move-In & Counter-Offer Demo Data)
      requestedLeases: const [
        RequestedLeaseItem(
          id: 'req-demo-1',
          propertyId: 'prop-lakeview-4a',
          propertyTitle: 'Lakeview Heights • Apt 4A',
          address: 'Road 7, Gulshan 1, Dhaka',
          ownerId: 'owner-farhana',
          landlordName: 'Farhana Chowdhury',
          monthlyRent: 62000,
          requestedAtLabel: '02 Dec 2026',
          note: 'Requested move-in after current 2-month vacate cycle',
          status: LeaseRequestStatus.pending,
          requestedMoveInMonth: 'May 2027',
          sharePhoneBeforeApproval: false,
          messages: [
            LeaseNegotiationMessage(
              senderRole: 'tenant',
              senderName: 'Kamrul Hassan',
              message:
                  'Interested in moving in May 2027 after completing my current 2-month vacate notice.',
              timestampLabel: '02 Dec 2026',
            ),
          ],
        ),
        RequestedLeaseItem(
          id: 'req-demo-2',
          propertyId: 'prop-gulshan-3b',
          propertyTitle: 'Gulshan Residence • Flat 3B',
          address: 'Road 71, Gulshan 2, Dhaka',
          ownerId: 'owner-karim',
          landlordName: 'Dr. M. Karim',
          monthlyRent: 85000,
          requestedAtLabel: '03 Dec 2026',
          note: 'Proposed ৳ 80,000/mo via Request Negotiation',
          status: LeaseRequestStatus.counterOffer,
          requestedMoveInMonth: 'May 2027',
          counterOfferRent: 82000,
          counterOfferNote: 'Owner counter-offer: ৳ 82,000/mo for 12 months',
          sharePhoneBeforeApproval: false,
          messages: [
            LeaseNegotiationMessage(
              senderRole: 'tenant',
              senderName: 'Kamrul Hassan',
              message: 'Could we agree on ৳ 80,000/mo starting May 2027?',
              proposedRent: 80000,
              timestampLabel: '03 Dec 2026',
            ),
            LeaseNegotiationMessage(
              senderRole: 'owner',
              senderName: 'Dr. M. Karim',
              message:
                  'May 2027 works well. I can accept ৳ 82,000/mo for a 12-month term.',
              proposedRent: 82000,
              timestampLabel: '04 Dec 2026',
            ),
          ],
        ),
      ],
    );
  }
}
