import '../../../../core/models/lease_review_models.dart';

abstract class LeaseReviewRepository {
  Future<LeaseReviewData> getLeaseReview();
  Future<LeaseReviewData> signAsTenant();

  /// Tenant → owner negotiation ping. Carries tenant profile + NID
  /// reference with it (backend attaches those server-side).
  Future<void> requestNegotiation();

  /// OWNER-APP actions — here as demo hooks so the full loop
  /// (request → owner edits → tenant signs → owner signs) is testable.
  Future<LeaseReviewData> ownerEditLease();
  Future<void> ownerRejectNegotiation();
}

// TEMPORARY — swap for FirebaseLeaseReviewRepository later; change ONE
// line in lease_review_providers.dart. The mock keeps mutable state so
// owner edits persist across calls within the session.
class MockLeaseReviewRepository implements LeaseReviewRepository {
  late LeaseReviewData _current;

  MockLeaseReviewRepository() {
    _current = _build(
      status: LeaseReviewStatus.awaitingTenantSignature,
      ownerStatus: SignatureStatus.awaiting,
      tenantStatus: SignatureStatus.awaiting,
      monthlyRent: 75000,
    );
  }

  LeaseReviewData _build({
    required LeaseReviewStatus status,
    required SignatureStatus ownerStatus,
    required SignatureStatus tenantStatus,
    required int monthlyRent,
    String? tenantDateLabel,
  }) {
    return LeaseReviewData(
      id: 'lease-demo-001',
      status: status,
      landlordName: 'Engr. Rafiqul Islam',
      propertyTitle: 'Skyline Terrace • Apt 5C, Banani',
      zoneLabel: 'Dhaka Zone 1213',
      agreedMonthlyRent: monthlyRent.toDouble(),
      securityDeposit: 150000,
      // UPDATED SECTION (Remove Escrow Wording)
      depositNote: 'Refundable Security Deposit',
      tenancyDuration: '12 Months',
      tenancyPeriod: "01 May '25 – 30 Apr '26",
      rentPaymentWindow: '1st to 5th',
      rentPaymentNote: 'Every Calendar Month',
      deedTitle: 'RESIDENTIAL TENANCY AGREEMENT DEED',
      deedSubtitle:
          'Under Dhaka Metropolitan Police (DMP) Citizen Verification Registry & Bangladesh Rent Control Act 1991',
      clauses: const [
        LeaseClause(
          number: 1,
          title: 'Premises & Permitted Use',
          body:
              'The Tenant shall utilize Apartment 5C solely for private family residential shelter. Subletting, commercial trading, or unauthorized occupancy is strictly prohibited without prior written mutual approval.',
        ),
        LeaseClause(
          number: 2,
          // UPDATED SECTION (Remove Escrow Wording)
          title: 'Monthly Rent & Service Charge',
          body:
              'Net rent is fixed at the agreed monthly amount plus an established service levy of ৳8,000 covering 24/7 lift, generator backup, and Banani Society security guarding.',
        ),
        LeaseClause(
          number: 3,
          title: 'Security Deposit Protocol',
          // UPDATED SECTION (Remove Escrow Wording)
          body:
              'The sum of ৳1,50,000 shall be recorded as a refundable security deposit in the agreement ledger. The balance shall be reconciled and refunded within 15 calendar days of final vacant possession handover.',
        ),
        LeaseClause(
          number: 4,
          title: 'Electricity & Water (WASA)',
          body:
              'Prepaid DESCO electricity card shall be maintained directly by Tenant. WASA monthly supply shall be calculated per sub-meter reading uploaded to the Rentley ledger.',
        ),
        LeaseClause(
          number: 5,
          title: 'Notice Period for Vacating',
          body:
              'Either party may terminate this agreement by tendering a mandatory 2 (two) calendar months prior written termination notice solely initiated through the Rentley platform.',
        ),
        LeaseClause(
          number: 6,
          title: 'Maintenance Responsibilities',
          body:
              'Minor fixture maintenance up to ৳1,500 shall be handled by Tenant. Major structural, dampness, or electrical wiring defects remain the financial obligation of the Owner.',
        ),
      ],
      signatures: [
        LeaseSignature(
          role: 'Owner',
          name: 'Engr. Rafiqul Islam',
          methodLabel: 'Smart NID',
          nidNumber: '#731992014',
          status: ownerStatus,
        ),
        LeaseSignature(
          role: 'Tenant',
          name: 'Kamrul Hassan',
          methodLabel: 'Smart NID',
          nidNumber: '#42910543',
          status: tenantStatus,
          dateLabel: tenantDateLabel,
        ),
      ],
    );
  }

  @override
  Future<LeaseReviewData> getLeaseReview() async {
    await Future.delayed(const Duration(milliseconds: 600));
    return _current;
  }

  @override
  Future<LeaseReviewData> signAsTenant() async {
    await Future.delayed(const Duration(milliseconds: 500));
    _current = _build(
      status: LeaseReviewStatus.sentToLandlord,
      ownerStatus: SignatureStatus.awaiting,
      tenantStatus: SignatureStatus.signed,
      monthlyRent: _current.agreedMonthlyRent.toInt(),
      tenantDateLabel: 'TODAY',
    );
    return _current;
  }

  @override
  Future<void> requestNegotiation() async {
    // Backend: create notification on the owner app carrying the lease
    // id + tenant profile/NID reference. Nothing to persist here yet.
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<LeaseReviewData> ownerEditLease() async {
    await Future.delayed(const Duration(milliseconds: 600));
    // Owner side edits the rent down 5% and sends it back to THIS tenant.
    final newRent = (_current.agreedMonthlyRent * 0.95).round();
    _current = _build(
      status: LeaseReviewStatus.awaitingTenantSignature,
      ownerStatus: SignatureStatus.awaiting,
      tenantStatus: SignatureStatus.awaiting,
      monthlyRent: newRent,
    );
    return _current;
  }

  @override
  Future<void> ownerRejectNegotiation() async {
    await Future.delayed(const Duration(milliseconds: 400));
  }
}