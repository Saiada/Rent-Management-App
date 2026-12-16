import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/constants/validators.dart';
// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import '../../../../core/models/application_model.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/services/lease_firestore_mapper.dart';

abstract class OwnerLeasesRepository {
  Future<OwnerLeasesWorkspace> getWorkspace({
    required String ownerId,
    required String ownerEmail,
  });

  Future<String?> approveApplication({
    required OwnerApplicationItem app,
    required String ownerId,
    required String ownerName,
  });

  Future<void> rejectApplication(String applicationId);

  Future<void> counterOfferApplication({
    required String applicationId,
    required int proposedRent,
    required String note,
    required String ownerName,
  });

  Future<void> markNidReviewed(String applicationId);
}

class MockOwnerLeasesRepository implements OwnerLeasesRepository {
  @override
  Future<OwnerLeasesWorkspace> getWorkspace({
    required String ownerId,
    required String ownerEmail,
  }) async {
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
          negotiationNote:
              'Would it be possible to agree on ৳ 28,000/mo for a 24-month stay?',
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

  @override
  Future<String?> approveApplication({
    required OwnerApplicationItem app,
    required String ownerId,
    required String ownerName,
  }) async =>
      null;

  @override
  Future<void> rejectApplication(String applicationId) async {}

  @override
  Future<void> counterOfferApplication({
    required String applicationId,
    required int proposedRent,
    required String note,
    required String ownerName,
  }) async {}

  @override
  Future<void> markNidReviewed(String applicationId) async {}
}

// NEW UPDATE (Mini Phase 3.3 - Live Firestore Owner Leases, Counter-Offers & One Active Lease Enforcement)
class FirebaseOwnerLeasesRepository implements OwnerLeasesRepository {
  final FirebaseFirestore? _firestoreOverride;
  final MockOwnerLeasesRepository _demoFallback;

  FirebaseOwnerLeasesRepository({
    FirebaseFirestore? firestore,
    MockOwnerLeasesRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _demoFallback = demoFallback ?? MockOwnerLeasesRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<OwnerLeasesWorkspace> getWorkspace({
    required String ownerId,
    required String ownerEmail,
  }) async {
    if (isDemoAccount(ownerEmail)) {
      return _demoFallback.getWorkspace(
        ownerId: ownerId,
        ownerEmail: ownerEmail,
      );
    }
    if (ownerId.trim().isEmpty) return const OwnerLeasesWorkspace();

    final agreementsSnap = await _firestore
        .collection('agreements')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    final activeLeases = agreementsSnap.docs
        .where((d) => (d.data()['status'] as String? ?? 'active') == 'active')
        .map((d) => ownerActiveLeaseFromFirestoreMap(d.id, d.data()))
        .toList();

    final appsSnap = await _firestore
        .collection('applications')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    final applications = appsSnap.docs
        .where((d) => d.data()['status'] != 'cancelled')
        .map((d) => ownerApplicationFromFirestoreMap(d.id, d.data()))
        .toList();

    return OwnerLeasesWorkspace(
      activeLeases: activeLeases,
      applications: applications,
    );
  }

  @override
  Future<String?> approveApplication({
    required OwnerApplicationItem app,
    required String ownerId,
    required String ownerName,
  }) async {
    final partyError =
        validateDistinctParties(ownerId: ownerId, tenantId: app.tenantId);
    if (partyError != null) return partyError;

    if (!app.canActivateNow) {
      return 'Cannot approve yet: ${app.tenantName} is on an active lease until ${app.currentLeaseEndLabel ?? 'end date'} and has not submitted 2-month vacate notice.';
    }

    // Live check against Tenant's active agreements in Firestore.
    if (app.tenantId.trim().isNotEmpty) {
      final tenantAgreements = await _firestore
          .collection('agreements')
          .where('tenantId', isEqualTo: app.tenantId)
          .get();
      for (final doc in tenantAgreements.docs) {
        final data = doc.data();
        if ((data['status'] as String? ?? 'active') == 'active') {
          final ruleErr = validateOneActiveLeaseRule(
            hasActiveLease: true,
            vacateNoticeSubmitted: data['vacateNoticeSubmitted'] == true,
            activeLeaseTitle: data['propertyTitle'] as String?,
          );
          if (ruleErr != null) return ruleErr;
        }
      }
    }

    final propRef = _firestore.collection('properties').doc(app.propertyId);
    final propSnap = await propRef.get();
    final pData = propSnap.data();
    if (pData != null && pData['occupied'] == true) {
      return 'This property already has an active lease.';
    }

    final tpl = pData?['leaseTemplate'] as Map<String, dynamic>?;
    final agreedRent = app.proposedRent ?? app.monthlyRent;
    final securityDeposit = (tpl?['securityDeposit'] as num?)?.toInt() ??
        (pData?['securityDeposit'] as num?)?.toInt() ??
        agreedRent * 2;
    final serviceCharge = (tpl?['serviceCharge'] as num?)?.toInt() ??
        (pData?['serviceCharge'] as num?)?.toInt() ??
        2000;
    final paymentMethod =
        tpl?['paymentMethod'] as String? ?? 'bKash / Bank Transfer';
    final noticeDays = (tpl?['noticeDays'] as num?)?.toInt() ?? 60;
    final durationMonths =
        (tpl?['leaseDurationMonths'] as num?)?.toInt() ?? 12;
    final address = pData?['address'] as String? ?? 'Dhaka';
    final ownerRating = (pData?['ownerRating'] as num?)?.toDouble() ?? 4.9;

    final now = DateTime.now();
    final agreementPayload = agreementToFirestoreMap(
      agreementId: 'lease-${app.propertyId}',
      propertyId: app.propertyId,
      propertyTitle: '${app.propertyTitle} ${app.unitLabel}'.trim(),
      address: address,
      ownerId: ownerId,
      ownerName: ownerName,
      ownerRating: ownerRating,
      tenantId: app.tenantId,
      tenantName: app.tenantName,
      tenantOccupation: app.tenantOccupation,
      tenantPhone: app.tenantPhone,
      tenantEmail: app.tenantEmail,
      tenantNid: app.nidNumber,
      monthlyRent: agreedRent,
      securityDeposit: securityDeposit,
      serviceCharge: serviceCharge,
      startDate: now,
      endDate: DateTime(now.year, now.month + durationMonths, now.day),
      paymentMethod: paymentMethod,
      noticeDays: noticeDays,
    );

    await _firestore.collection('applications').doc(app.id).set({
      'status': OwnerApplicationStatus.approved.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _firestore
        .collection('agreements')
        .doc('lease-${app.propertyId}')
        .set({
      ...agreementPayload,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (propSnap.exists) {
      await propRef.set({
        'occupied': true,
        'status': 'occupied',
        'tenantName': app.tenantName,
        'statusNote': 'Active Lease',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    return null;
  }

  @override
  Future<void> rejectApplication(String applicationId) async {
    await _firestore.collection('applications').doc(applicationId).set({
      'status': OwnerApplicationStatus.rejected.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> counterOfferApplication({
    required String applicationId,
    required int proposedRent,
    required String note,
    required String ownerName,
  }) async {
    final docRef = _firestore.collection('applications').doc(applicationId);
    final snap = await docRef.get();
    final existingMsgs =
        List<dynamic>.from(snap.data()?['messages'] as List<dynamic>? ?? []);
    existingMsgs.add(
      messageToMap(
        LeaseNegotiationMessage(
          senderRole: 'owner',
          senderName: ownerName,
          message: note,
          proposedRent: proposedRent,
          timestampLabel: 'Just now',
        ),
      ),
    );

    await docRef.set({
      'status': 'counterOffer',
      'proposedRent': proposedRent,
      'counterOfferRent': proposedRent,
      'counterOfferNote': 'Owner counter-offer: $note',
      'negotiationNote': 'Owner counter-offer: $note',
      'messages': existingMsgs,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> markNidReviewed(String applicationId) async {
    await _firestore.collection('applications').doc(applicationId).set({
      'nidReviewed': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
