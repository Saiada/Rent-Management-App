import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/constants/validators.dart';
// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import '../../../../core/models/application_model.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/cross_user_notification_service.dart';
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
    String ownerPhone = '',
  });

  Future<void> rejectApplication(String applicationId);

  Future<void> counterOfferApplication({
    required String applicationId,
    required int proposedRent,
    required String note,
    required String ownerName,
    String? ownerPhone,
  });

  Future<void> sendOwnerMessage({
    required String applicationId,
    required String message,
    int? proposedRent,
    required String ownerName,
    String? ownerPhone,
  }) async {}

  Future<void> markNidReviewed(String applicationId);

  Future<void> acceptVacateNotice({
    required String agreementId,
    DateTime? updatedEndDate,
  }) async {}

  Future<void> completeLeaseHandover({
    required String agreementId,
    required String propertyId,
    required String tenantId,
  }) async {}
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
    String ownerPhone = '',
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
    String? ownerPhone,
  }) async {}

  @override
  Future<void> sendOwnerMessage({
    required String applicationId,
    required String message,
    int? proposedRent,
    required String ownerName,
    String? ownerPhone,
  }) async {}

  @override
  Future<void> markNidReviewed(String applicationId) async {}

  @override
  Future<void> acceptVacateNotice({
    required String agreementId,
    DateTime? updatedEndDate,
  }) async {}

  @override
  Future<void> completeLeaseHandover({
    required String agreementId,
    required String propertyId,
    required String tenantId,
  }) async {}
}

// NEW UPDATE (Mini Phase 3.3 - Live Firestore Owner Leases, Counter-Offers & One Active Lease Enforcement)
class FirebaseOwnerLeasesRepository implements OwnerLeasesRepository {
  final FirebaseFirestore? _firestoreOverride;
  final FirebaseAuth? _authOverride;
  final MockOwnerLeasesRepository _demoFallback;

  FirebaseOwnerLeasesRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    MockOwnerLeasesRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _authOverride = auth,
        _demoFallback = demoFallback ?? MockOwnerLeasesRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  String _resolveOwnerUid(String fallbackOwnerId) {
    if (_firestoreOverride != null) return fallbackOwnerId;
    final liveUid = (_authOverride ?? FirebaseAuth.instance).currentUser?.uid;
    if (liveUid == null || liveUid.trim().isEmpty) {
      throw Exception('Your session expired. Please sign out and sign in again.');
    }
    return liveUid;
  }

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
    final effectiveOwnerId = _resolveOwnerUid(ownerId);
    if (effectiveOwnerId.trim().isEmpty) return const OwnerLeasesWorkspace();

    final agreementsSnap = await _firestore
        .collection('agreements')
        .where('ownerId', isEqualTo: effectiveOwnerId)
        .get();
    final activeLeases = agreementsSnap.docs
        .where((d) => (d.data()['status'] as String? ?? 'active') == 'active')
        .map((d) => ownerActiveLeaseFromFirestoreMap(d.id, d.data()))
        .toList();

    final occupiedTenantByProp = <String, String>{
      for (final lease in activeLeases)
        if (lease.propertyId.isNotEmpty) lease.propertyId: lease.tenantId,
    };

    final appsSnap = await _firestore
        .collection('applications')
        .where('ownerId', isEqualTo: effectiveOwnerId)
        .get();

    const competingOpenStatuses = {
      'pending',
      'negotiating',
      'counterOffer',
      'ownerApproved',
    };
    final applications = <OwnerApplicationItem>[];
    for (final d in appsSnap.docs) {
      final raw = Map<String, dynamic>.from(d.data());
      final status = raw['status'] as String? ?? '';
      if (status == 'cancelled') continue;

      final propId = (raw['propertyId'] as String? ?? '').trim();
      final appTenantId = (raw['tenantId'] as String? ?? '').trim();
      final leasedTenantId = occupiedTenantByProp[propId];
      // Self-heal competing applications (e.g. User Z) once another tenant (Y) confirms the lease
      if (leasedTenantId != null &&
          leasedTenantId.isNotEmpty &&
          appTenantId != leasedTenantId &&
          competingOpenStatuses.contains(status)) {
        raw['status'] = OwnerApplicationStatus.rejected.name;
        raw['negotiationNote'] = 'Property leased to another tenant.';
        try {
          await d.reference.set({
            'status': OwnerApplicationStatus.rejected.name,
            'negotiationNote': 'Property leased to another tenant.',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          if (appTenantId.isNotEmpty) {
            await CrossUserNotificationService.notifyUser(
              recipientUid: appTenantId,
              title: 'Property No Longer Available',
              body:
                  '${raw['propertyTitle'] ?? 'This property'} was leased to another tenant and your open request was closed.',
              route: AppRoutes.history,
              historyTab: 2,
              firestore: _firestore,
            );
          }
        } catch (_) {}
      }
      applications.add(ownerApplicationFromFirestoreMap(d.id, raw));
    }
    applications.sort((a, b) => b.createdAtMillis.compareTo(a.createdAtMillis));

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
    String ownerPhone = '',
  }) async {
    final effectiveOwnerId = _resolveOwnerUid(ownerId);
    final partyError = validateDistinctParties(
      ownerId: effectiveOwnerId,
      tenantId: app.tenantId,
    );
    if (partyError != null) return partyError;

    if (!app.canActivateNow) {
      return 'Cannot approve yet: ${app.tenantName} is on an active lease until ${app.currentLeaseEndLabel ?? 'end date'} and has not submitted 2-month vacate notice.';
    }

    // Live One Active Lease check against Tenant's users/{tenantId} occupancy flags
    // (safe under Firestore security rules that restrict agreements to participants).
    if (app.tenantId.trim().isNotEmpty) {
      final tenantSnap =
          await _firestore.collection('users').doc(app.tenantId).get();
      final tenantData = tenantSnap.data();
      if (tenantData != null && tenantData['hasActiveLease'] == true) {
        final ruleErr = validateOneActiveLeaseRule(
          hasActiveLease: true,
          vacateNoticeSubmitted: tenantData['vacateNoticeSubmitted'] == true,
          activeLeaseTitle: tenantData['activeLeaseTitle'] as String?,
        );
        if (ruleErr != null) return ruleErr;
      }
    }

    final propRef = _firestore.collection('properties').doc(app.propertyId);
    final propSnap = await propRef.get();
    final pData = propSnap.data();
    if (pData != null && (pData['occupied'] == true || pData['status'] == 'occupied')) {
      return 'This property already has an active lease.';
    }

    // Prevent Owner X from simultaneously approving two tenants (Y & Z) for the same unit
    try {
      final siblingApps = await _firestore
          .collection('applications')
          .where('ownerId', isEqualTo: effectiveOwnerId)
          .get();
      for (final d in siblingApps.docs) {
        if (d.id == app.id) continue;
        final sibling = d.data();
        final siblingStatus = sibling['status'] as String? ?? '';
        if (sibling['propertyId'] == app.propertyId &&
            (siblingStatus == OwnerApplicationStatus.ownerApproved.name ||
                siblingStatus == OwnerApplicationStatus.approved.name)) {
          return 'Another tenant already has an active approval offer for this property. Wait for their confirmation or decline that offer first.';
        }
      }
    } catch (_) {}

    var effectiveOwnerPhone = ownerPhone.trim();
    if (effectiveOwnerPhone.isEmpty) {
      try {
        final ownerSnap =
            await _firestore.collection('users').doc(effectiveOwnerId).get();
        effectiveOwnerPhone =
            (ownerSnap.data()?['phone'] as String? ?? '').trim();
      } catch (_) {}
    }

    // Two-step activation: mark application as ownerApproved so Tenant can confirm & activate
    await _firestore.collection('applications').doc(app.id).set({
      'status': OwnerApplicationStatus.ownerApproved.name,
      if (effectiveOwnerPhone.isNotEmpty) 'ownerPhone': effectiveOwnerPhone,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await CrossUserNotificationService.notifyUser(
      recipientUid: app.tenantId,
      title: 'Owner Approved Your Lease',
      body:
          '$ownerName approved your lease for ${app.propertyTitle} ${app.unitLabel}. Tap to confirm & activate!',
      route: AppRoutes.history,
      historyTab: 2,
      firestore: _firestore,
    );
    return null;
  }

  @override
  Future<void> rejectApplication(String applicationId) async {
    final docRef = _firestore.collection('applications').doc(applicationId);
    final snap = await docRef.get();
    await docRef.set({
      'status': OwnerApplicationStatus.rejected.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final tenantId = snap.data()?['tenantId'] as String? ?? '';
    final propTitle = snap.data()?['propertyTitle'] as String? ?? 'the property';
    await CrossUserNotificationService.notifyUser(
      recipientUid: tenantId,
      title: 'Lease Application Updated',
      body: 'Your request for $propTitle was declined by the owner.',
      route: AppRoutes.history,
      historyTab: 2,
      firestore: _firestore,
    );
  }

  @override
  Future<void> counterOfferApplication({
    required String applicationId,
    required int proposedRent,
    required String note,
    required String ownerName,
    String? ownerPhone,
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

    final trimmedPhone = (ownerPhone ?? '').trim();
    await docRef.set({
      'status': 'counterOffer',
      'proposedRent': proposedRent,
      'counterOfferRent': proposedRent,
      'counterOfferNote': 'Owner counter-offer: $note',
      'negotiationNote': 'Owner counter-offer: $note',
      if (trimmedPhone.isNotEmpty) 'ownerPhone': trimmedPhone,
      'messages': existingMsgs,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final tenantId = snap.data()?['tenantId'] as String? ?? '';
    final propTitle = snap.data()?['propertyTitle'] as String? ?? 'your lease';
    await CrossUserNotificationService.notifyUser(
      recipientUid: tenantId,
      title: 'Owner Sent a Counter-Offer',
      body: '$ownerName proposed ৳$proposedRent/mo for $propTitle: "$note"',
      route: AppRoutes.history,
      historyTab: 2,
      firestore: _firestore,
    );
  }

  @override
  Future<void> sendOwnerMessage({
    required String applicationId,
    required String message,
    int? proposedRent,
    required String ownerName,
    String? ownerPhone,
  }) async {
    final docRef = _firestore.collection('applications').doc(applicationId);
    final snap = await docRef.get();
    final data = snap.data();
    final existingMsgs =
        List<dynamic>.from(data?['messages'] as List<dynamic>? ?? []);
    existingMsgs.add(
      messageToMap(
        LeaseNegotiationMessage(
          senderRole: 'owner',
          senderName: ownerName,
          message: message,
          proposedRent: proposedRent,
          timestampLabel: 'Just now',
        ),
      ),
    );

    final trimmedPhone = (ownerPhone ?? '').trim();
    final currentStatus = data?['status'] as String? ?? 'pending';
    final nextStatus = proposedRent != null
        ? 'counterOffer'
        : (currentStatus == 'pending' ? 'negotiating' : currentStatus);

    await docRef.set({
      'status': nextStatus,
      if (proposedRent != null) ...{
        'proposedRent': proposedRent,
        'counterOfferRent': proposedRent,
        'counterOfferNote': 'Owner counter-offer: $message',
        'negotiationNote': 'Owner counter-offer: $message',
      } else
        'negotiationNote': message,
      if (trimmedPhone.isNotEmpty) 'ownerPhone': trimmedPhone,
      'messages': existingMsgs,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final tenantId = data?['tenantId'] as String? ?? '';
    final propTitle = data?['propertyTitle'] as String? ?? 'your lease';
    if (tenantId.isNotEmpty) {
      await CrossUserNotificationService.notifyUser(
        recipientUid: tenantId,
        title: proposedRent != null
            ? 'Owner Sent a Counter-Offer'
            : 'New Message from Owner',
        body: proposedRent != null
            ? '$ownerName proposed ৳$proposedRent/mo for $propTitle: "$message"'
            : '$ownerName messaged on $propTitle: "$message"',
        route: AppRoutes.history,
        historyTab: 2,
        firestore: _firestore,
      );
    }
  }

  @override
  Future<void> markNidReviewed(String applicationId) async {
    await _firestore.collection('applications').doc(applicationId).set({
      'nidReviewed': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> acceptVacateNotice({
    required String agreementId,
    DateTime? updatedEndDate,
  }) async {
    final docRef = _firestore.collection('agreements').doc(agreementId);
    final snap = await docRef.get();
    await docRef.set({
      'vacateNoticeSubmitted': true,
      'vacateAcceptedByOwner': true,
      if (updatedEndDate != null)
        'endDateMillis': updatedEndDate.millisecondsSinceEpoch,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final tenantId = snap.data()?['tenantId'] as String? ?? '';
    final propTitle =
        snap.data()?['propertyTitle'] as String? ?? 'your active lease';
    if (tenantId.trim().isNotEmpty) {
      await CrossUserNotificationService.notifyUser(
        recipientUid: tenantId,
        title: 'Vacate Notice Accepted',
        body: updatedEndDate != null
            ? 'Your vacate notice for $propTitle was accepted (move-out updated to ${updatedEndDate.day}/${updatedEndDate.month}/${updatedEndDate.year}).'
            : 'The owner acknowledged and accepted your vacate notice for $propTitle.',
        route: AppRoutes.history,
        historyTab: 0,
        firestore: _firestore,
      );
    }
  }

  @override
  Future<void> completeLeaseHandover({
    required String agreementId,
    required String propertyId,
    required String tenantId,
  }) async {
    final agrRef = _firestore.collection('agreements').doc(agreementId);
    final agrSnap = await agrRef.get();
    final propTitle =
        agrSnap.data()?['propertyTitle'] as String? ?? 'your lease';
    await agrRef.set({
      'status': 'completed',
      'depositReturned': true,
      'vacateAcceptedByOwner': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (propertyId.trim().isNotEmpty) {
      await _firestore.collection('properties').doc(propertyId).set({
        'occupied': false,
        'status': 'vacant',
        'tenantName': null,
        'activeLeaseEndMillis': null,
        'activeLeaseEndLabel': null,
        'statusNote': 'Ready to Share',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // Mark matching approved application as 'completed' so deal history stays clear
    final appIdFromAgreement = agreementId.startsWith('lease-')
        ? agreementId.substring('lease-'.length)
        : '';
    var markedApp = false;
    if (appIdFromAgreement.isNotEmpty) {
      try {
        final appRef =
            _firestore.collection('applications').doc(appIdFromAgreement);
        final appSnap = await appRef.get();
        if (appSnap.exists) {
          await appRef.set({
            'status': OwnerApplicationStatus.completed.name,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          markedApp = true;
        }
      } catch (_) {}
    }
    if (!markedApp && propertyId.trim().isNotEmpty && tenantId.trim().isNotEmpty) {
      try {
        final ownerUid = _resolveOwnerUid('');
        final appsSnap = await _firestore
            .collection('applications')
            .where('ownerId', isEqualTo: ownerUid)
            .get();
        for (final doc in appsSnap.docs) {
          final d = doc.data();
          if (d['propertyId'] == propertyId &&
              d['tenantId'] == tenantId &&
              d['status'] == 'approved') {
            await doc.reference.set({
              'status': OwnerApplicationStatus.completed.name,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        }
      } catch (_) {}
    }

    if (tenantId.trim().isNotEmpty) {
      try {
        await _firestore.collection('users').doc(tenantId).set({
          'hasActiveLease': false,
          'activeLeaseTitle': null,
          'vacateNoticeSubmitted': false,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {}

      await CrossUserNotificationService.notifyUser(
        recipientUid: tenantId,
        title: 'Lease Handover Completed',
        body:
            'Your lease for $propTitle has been marked completed and moved to Past Tenancies.',
        route: AppRoutes.history,
        historyTab: 0,
        firestore: _firestore,
      );
    }
  }
}
