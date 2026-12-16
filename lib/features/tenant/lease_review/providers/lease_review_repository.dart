import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/models/lease_review_models.dart';
import '../../../../core/services/property_firestore_mapper.dart';

// NEW UPDATE (Feedback #3 - Per-property Lease Review Target for Multi-Lease Requests)
typedef LeaseReviewTarget = ({
  String propertyId,
  String propertyTitle,
  String zoneLabel,
  String landlordName,
  String ownerId,
  int monthlyRent,
  int securityDeposit,
});

abstract class LeaseReviewRepository {
  Future<LeaseReviewData> getLeaseReview({LeaseReviewTarget? target});
  Future<LeaseReviewData> signAsTenant({LeaseReviewTarget? target});

  /// Tenant → owner negotiation ping. Carries tenant profile + NID
  /// reference with it (backend attaches those server-side).
  Future<void> requestNegotiation();

  /// OWNER-APP actions — here as demo hooks so the full loop
  /// (request → owner edits → tenant signs → owner signs) is testable.
  Future<LeaseReviewData> ownerEditLease({LeaseReviewTarget? target});
  Future<void> ownerRejectNegotiation();
}

// TEMPORARY — swap for FirebaseLeaseReviewRepository later; change ONE
// line in lease_review_providers.dart. The mock keeps mutable state per
// propertyId so multi-property lease applications & edits stay isolated.
class MockLeaseReviewRepository implements LeaseReviewRepository {
  final Map<String, LeaseReviewData> _byPropertyId = {};

  LeaseReviewData _getOrCreate(LeaseReviewTarget? target) {
    final key = target?.propertyId ?? 'lease-demo-001';
    return _byPropertyId[key] ??= _build(
      id: key,
      status: LeaseReviewStatus.awaitingTenantSignature,
      ownerStatus: SignatureStatus.awaiting,
      tenantStatus: SignatureStatus.awaiting,
      ownerId: target?.ownerId ?? 'owner-rafiq',
      landlordName: target?.landlordName ?? 'Engr. Rafiqul Islam',
      propertyTitle: target?.propertyTitle ?? 'Skyline Terrace • Apt 5C, Banani',
      zoneLabel: target?.zoneLabel ?? 'Dhaka Zone 1213',
      monthlyRent: target?.monthlyRent ?? 75000,
      securityDeposit: target?.securityDeposit ?? 150000,
    );
  }

  LeaseReviewData _build({
    required String id,
    required LeaseReviewStatus status,
    required SignatureStatus ownerStatus,
    required SignatureStatus tenantStatus,
    required String ownerId,
    required String landlordName,
    required String propertyTitle,
    required String zoneLabel,
    required int monthlyRent,
    required int securityDeposit,
    String? tenantDateLabel,
  }) {
    return LeaseReviewData(
      id: id,
      status: status,
      ownerId: ownerId,
      landlordName: landlordName,
      propertyTitle: propertyTitle,
      zoneLabel: zoneLabel,
      agreedMonthlyRent: monthlyRent.toDouble(),
      securityDeposit: securityDeposit.toDouble(),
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
  Future<LeaseReviewData> getLeaseReview({LeaseReviewTarget? target}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _getOrCreate(target);
  }

  @override
  Future<LeaseReviewData> signAsTenant({LeaseReviewTarget? target}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final cur = _getOrCreate(target);
    final updated = _build(
      id: cur.id,
      status: LeaseReviewStatus.sentToLandlord,
      ownerStatus: SignatureStatus.awaiting,
      tenantStatus: SignatureStatus.signed,
      ownerId: cur.ownerId,
      landlordName: cur.landlordName,
      propertyTitle: cur.propertyTitle,
      zoneLabel: cur.zoneLabel,
      monthlyRent: cur.agreedMonthlyRent.toInt(),
      securityDeposit: cur.securityDeposit.toInt(),
      tenantDateLabel: 'TODAY',
    );
    _byPropertyId[cur.id] = updated;
    return updated;
  }

  @override
  Future<void> requestNegotiation() async {
    // Backend: create notification on the owner app carrying the lease
    // id + tenant profile/NID reference. Nothing to persist here yet.
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<LeaseReviewData> ownerEditLease({LeaseReviewTarget? target}) async {
    await Future.delayed(const Duration(milliseconds: 600));
    // Owner side edits the rent down 5% and sends it back to THIS tenant.
    final cur = _getOrCreate(target);
    final newRent = (cur.agreedMonthlyRent * 0.95).round();
    final updated = _build(
      id: cur.id,
      status: LeaseReviewStatus.awaitingTenantSignature,
      ownerStatus: SignatureStatus.awaiting,
      tenantStatus: SignatureStatus.awaiting,
      ownerId: cur.ownerId,
      landlordName: cur.landlordName,
      propertyTitle: cur.propertyTitle,
      zoneLabel: cur.zoneLabel,
      monthlyRent: newRent,
      securityDeposit: cur.securityDeposit.toInt(),
    );
    _byPropertyId[cur.id] = updated;
    return updated;
  }

  @override
  Future<void> ownerRejectNegotiation() async {
    await Future.delayed(const Duration(milliseconds: 400));
  }
}

// NEW UPDATE (Mini Phase 3.2 - Live Firestore Lease Review synced with Owner Template)
class FirebaseLeaseReviewRepository implements LeaseReviewRepository {
  final FirebaseFirestore? _firestoreOverride;
  final MockLeaseReviewRepository _mockFallback;
  final Map<String, LeaseReviewData> _liveSessionByPropertyId = {};

  FirebaseLeaseReviewRepository({
    FirebaseFirestore? firestore,
    MockLeaseReviewRepository? mockFallback,
  })  : _firestoreOverride = firestore,
        _mockFallback = mockFallback ?? MockLeaseReviewRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<LeaseReviewData> getLeaseReview({LeaseReviewTarget? target}) async {
    if (target == null) {
      return _mockFallback.getLeaseReview(target: target);
    }
    final existing = _liveSessionByPropertyId[target.propertyId];
    if (existing != null &&
        existing.status != LeaseReviewStatus.awaitingTenantSignature) {
      return existing;
    }
    final snap =
        await _firestore.collection('properties').doc(target.propertyId).get();
    if (snap.exists && snap.data() != null) {
      final raw = Map<String, dynamic>.from(snap.data()!);
      final storedOwner = (raw['ownerName'] as String? ?? '').trim();
      final ownerId = (raw['ownerId'] as String? ?? target.ownerId).trim();
      if ((storedOwner.isEmpty ||
              storedOwner == 'Property Owner' ||
              storedOwner == 'Verified Owner') &&
          ownerId.isNotEmpty) {
        try {
          final ownerSnap =
              await _firestore.collection('users').doc(ownerId).get();
          final resolved =
              (ownerSnap.data()?['fullName'] as String? ?? '').trim();
          if (resolved.isNotEmpty) {
            raw['ownerName'] = resolved;
          } else if (target.landlordName.trim().isNotEmpty) {
            raw['ownerName'] = target.landlordName.trim();
          }
        } catch (_) {
          if (target.landlordName.trim().isNotEmpty) {
            raw['ownerName'] = target.landlordName.trim();
          }
        }
      }
      final live = leaseReviewFromFirestoreMap(snap.id, raw);
      _liveSessionByPropertyId[target.propertyId] = live;
      return live;
    }
    return _mockFallback.getLeaseReview(target: target);
  }

  @override
  Future<LeaseReviewData> signAsTenant({LeaseReviewTarget? target}) async {
    if (target != null) {
      final base = await getLeaseReview(target: target);
      if (_liveSessionByPropertyId.containsKey(target.propertyId)) {
        final signed = LeaseReviewData(
          id: base.id,
          status: LeaseReviewStatus.sentToLandlord,
          ownerId: base.ownerId,
          landlordName: base.landlordName,
          propertyTitle: base.propertyTitle,
          zoneLabel: base.zoneLabel,
          agreedMonthlyRent: base.agreedMonthlyRent,
          securityDeposit: base.securityDeposit,
          depositNote: base.depositNote,
          tenancyDuration: base.tenancyDuration,
          tenancyPeriod: base.tenancyPeriod,
          rentPaymentWindow: base.rentPaymentWindow,
          rentPaymentNote: base.rentPaymentNote,
          deedTitle: base.deedTitle,
          deedSubtitle: base.deedSubtitle,
          clauses: base.clauses,
          signatures: [
            for (final s in base.signatures)
              s.role.toLowerCase() == 'tenant'
                  ? LeaseSignature(
                      role: s.role,
                      name: s.name,
                      methodLabel: s.methodLabel,
                      nidNumber: s.nidNumber,
                      status: SignatureStatus.signed,
                      dateLabel: 'TODAY',
                    )
                  : s,
          ],
        );
        _liveSessionByPropertyId[target.propertyId] = signed;
        return signed;
      }
    }
    return _mockFallback.signAsTenant(target: target);
  }

  @override
  Future<void> requestNegotiation() => _mockFallback.requestNegotiation();

  @override
  Future<LeaseReviewData> ownerEditLease({LeaseReviewTarget? target}) =>
      _mockFallback.ownerEditLease(target: target);

  @override
  Future<void> ownerRejectNegotiation() =>
      _mockFallback.ownerRejectNegotiation();
}