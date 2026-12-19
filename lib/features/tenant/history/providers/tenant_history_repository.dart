import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/constants/demo_account.dart';
// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import '../../../../core/models/application_model.dart';
import '../../../../core/models/tenant_history_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/cross_user_notification_service.dart';
import '../../../../core/services/lease_firestore_mapper.dart';
<<<<<<< HEAD
import '../../../../core/services/payment_rating_mapper.dart';
import '../../../../core/services/property_firestore_mapper.dart';
=======
>>>>>>> parent of 9bcdfe7 (Samia 2)

abstract class TenantHistoryRepository {
  Future<TenantHistoryData> getHistory(String tenantId, {String? email});

  Future<void> submitApplication({
    required RequestedLeaseItem item,
    required String tenantId,
    required String tenantName,
    String tenantEmail = '',
    String tenantPhone = '',
    String tenantNid = '',
    double tenantRating = 4.8,
    bool hasCurrentActiveLease = false,
    String? currentLeaseEndLabel,
    bool vacateNoticeSubmitted = false,
  });

  Future<void> cancelApplication({
    required String requestId,
    required String tenantId,
  });

  Future<void> replyToApplication({
    required String requestId,
    required String tenantId,
    required LeaseNegotiationMessage message,
    int? proposedRent,
    bool? sharePhoneBeforeApproval,
  });

  Future<String?> acceptCounterOffer({
    required String requestId,
    required String tenantId,
    required String tenantName,
    String tenantEmail = '',
    String tenantPhone = '',
    String tenantNid = '',
  });

  Future<String?> confirmOwnerApproval({
    required String requestId,
    required String tenantId,
    required String tenantName,
    String tenantEmail = '',
    String tenantPhone = '',
    String tenantNid = '',
  }) async =>
      null;

  Future<void> declineOwnerApproval({
    required String requestId,
    required String tenantId,
  }) async {}

  Future<void> submitVacateNotice(String tenantId);
}

class MockTenantHistoryRepository implements TenantHistoryRepository {
  @override
  Future<TenantHistoryData> getHistory(String tenantId, {String? email}) async {
    await Future.delayed(const Duration(milliseconds: 500));

    // NEW UPDATE (Single Demo Account vs Clean User State)
    if (!isDemoAccount(email ?? tenantId)) {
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

  @override
  Future<void> submitApplication({
    required RequestedLeaseItem item,
    required String tenantId,
    required String tenantName,
    String tenantEmail = '',
    String tenantPhone = '',
    String tenantNid = '',
    double tenantRating = 4.8,
    bool hasCurrentActiveLease = false,
    String? currentLeaseEndLabel,
    bool vacateNoticeSubmitted = false,
  }) async {}

  @override
  Future<void> cancelApplication({
    required String requestId,
    required String tenantId,
  }) async {}

  @override
  Future<void> replyToApplication({
    required String requestId,
    required String tenantId,
    required LeaseNegotiationMessage message,
    int? proposedRent,
    bool? sharePhoneBeforeApproval,
  }) async {}

  @override
  Future<String?> acceptCounterOffer({
    required String requestId,
    required String tenantId,
    required String tenantName,
    String tenantEmail = '',
    String tenantPhone = '',
    String tenantNid = '',
  }) async =>
      null;

  @override
  Future<void> submitVacateNotice(String tenantId) async {}

  @override
  Future<String?> confirmOwnerApproval({
    required String requestId,
    required String tenantId,
    required String tenantName,
    String tenantEmail = '',
    String tenantPhone = '',
    String tenantNid = '',
  }) async =>
      null;

  @override
  Future<void> declineOwnerApproval({
    required String requestId,
    required String tenantId,
  }) async {}
}

// NEW UPDATE (Mini Phase 3.3 - Live Firestore Tenant Applications, Active Leases & Vacate Sync)
class FirebaseTenantHistoryRepository implements TenantHistoryRepository {
  final FirebaseFirestore? _firestoreOverride;
  final FirebaseAuth? _authOverride;
  final MockTenantHistoryRepository _demoFallback;

  FirebaseTenantHistoryRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    MockTenantHistoryRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _authOverride = auth,
        _demoFallback = demoFallback ?? MockTenantHistoryRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  String _resolveTenantUid(String fallbackTenantId) {
    if (_firestoreOverride != null) return fallbackTenantId;
    final liveUid = (_authOverride ?? FirebaseAuth.instance).currentUser?.uid;
    if (liveUid == null || liveUid.trim().isEmpty) {
      throw Exception('Your session expired. Please sign out and sign in again.');
    }
    return liveUid;
  }

  Future<DocumentReference<Map<String, dynamic>>?> _resolveAppDoc(
    String requestId,
    String tenantId,
  ) async {
    final direct = _firestore.collection('applications').doc(requestId);
    try {
      final directSnap = await direct.get();
      if (directSnap.exists) return direct;
    } catch (_) {}

    final scoped = _firestore
        .collection('applications')
        .doc(scopedApplicationDocId(requestId, tenantId));
    try {
      final scopedSnap = await scoped.get();
      if (scopedSnap.exists) return scoped;
    } catch (_) {}
    return null;
  }

  @override
  Future<TenantHistoryData> getHistory(String tenantId, {String? email}) async {
    if (isDemoAccount(email ?? tenantId)) {
      return _demoFallback.getHistory(tenantId, email: email);
    }
    final effectiveTenantId = _resolveTenantUid(tenantId);
    if (effectiveTenantId.trim().isEmpty) {
      return const TenantHistoryData();
    }

    final agreementsSnap = await _firestore
        .collection('agreements')
        .where('tenantId', isEqualTo: effectiveTenantId)
        .get();

    ActiveLeaseInfo? activeLease;
    var vacateSubmitted = false;
    final pastTenancies = <PastTenancy>[];

    for (final doc in agreementsSnap.docs) {
      final data = doc.data();
      final status = data['status'] as String? ?? 'active';
      if (status == 'active' && activeLease == null) {
        activeLease = tenantActiveLeaseFromFirestoreMap(data);
        vacateSubmitted = data['vacateNoticeSubmitted'] as bool? ?? false;
      } else if (status == 'completed') {
        pastTenancies.add(pastTenancyFromFirestoreMap(data));
      }
    }

    final appsSnap = await _firestore
        .collection('applications')
        .where('tenantId', isEqualTo: effectiveTenantId)
        .get();
    final requestedLeases = appsSnap.docs
        .map((d) => requestedLeaseFromFirestoreMap(d.id, d.data()))
        .toList()
      ..sort((a, b) => b.createdAtMillis.compareTo(a.createdAtMillis));

<<<<<<< HEAD
    final paymentsSnap = await _firestore
        .collection('payments')
        .where('tenantId', isEqualTo: effectiveTenantId)
        .get();
    final payments = paymentsSnap.docs
        .map((d) => tenantHistoryPaymentFromFirestoreMap(d.id, d.data()))
        .toList();

=======
>>>>>>> parent of 9bcdfe7 (Samia 2)
    return TenantHistoryData(
      activeLease: activeLease,
      pastTenancies: pastTenancies,
      payments: const [],
      requestedLeases: requestedLeases,
      vacateNoticeSubmitted: vacateSubmitted,
    );
  }

  @override
  Future<void> submitApplication({
    required RequestedLeaseItem item,
    required String tenantId,
    required String tenantName,
    String tenantEmail = '',
    String tenantPhone = '',
    String tenantNid = '',
    double tenantRating = 4.8,
    bool hasCurrentActiveLease = false,
    String? currentLeaseEndLabel,
    bool vacateNoticeSubmitted = false,
  }) async {
    if (isDemoAccount(tenantEmail)) return;
    final effectiveTenantId = _resolveTenantUid(tenantId);
    if (effectiveTenantId.trim().isEmpty) return;

    var unitLabel = '';
    var securityDeposit = item.monthlyRent * 2;
    var serviceCharge = 2000;
    var paymentMethod = 'bKash / Bank Transfer';
    var noticeDays = 60;

    final propSnap =
        await _firestore.collection('properties').doc(item.propertyId).get();
    if (propSnap.exists && propSnap.data() != null) {
      final pData = propSnap.data()!;
      if (pData['occupied'] == true || pData['status'] == 'occupied') {
        throw Exception(
          'This property is currently on an active lease and is not accepting applications.',
        );
      }
      unitLabel = pData['unitLabel'] as String? ?? '';
      final tpl = pData['leaseTemplate'] as Map<String, dynamic>?;
      securityDeposit = (tpl?['securityDeposit'] as num?)?.toInt() ??
          (pData['securityDeposit'] as num?)?.toInt() ??
          securityDeposit;
      serviceCharge = (tpl?['serviceCharge'] as num?)?.toInt() ??
          (pData['serviceCharge'] as num?)?.toInt() ??
          serviceCharge;
      paymentMethod = tpl?['paymentMethod'] as String? ?? paymentMethod;
      noticeDays = (tpl?['noticeDays'] as num?)?.toInt() ?? noticeDays;
    }

    // Prevent duplicate open applications for the same property by the same tenant
    try {
      final existingApps = await _firestore
          .collection('applications')
          .where('tenantId', isEqualTo: effectiveTenantId)
          .get();
      const openStatuses = {
        'pending',
        'negotiating',
        'counterOffer',
        'ownerApproved',
        'approved',
      };
      for (final doc in existingApps.docs) {
        final d = doc.data();
        if (d['propertyId'] == item.propertyId &&
            openStatuses.contains(d['status'] as String? ?? '')) {
          throw Exception(
            'You already have an active request for this property.',
          );
        }
      }
    } catch (e) {
      if (e.toString().contains('already have an active request')) rethrow;
    }

    final payload = applicationToFirestoreMap(
      item: item,
      tenantId: effectiveTenantId,
      tenantName: tenantName,
      tenantEmail: tenantEmail,
      tenantPhone: tenantPhone,
      tenantNid: tenantNid,
      tenantRating: tenantRating,
      unitLabel: unitLabel,
      hasCurrentActiveLease: hasCurrentActiveLease,
      currentLeaseEndLabel: currentLeaseEndLabel,
      vacateNoticeSubmitted: vacateNoticeSubmitted,
      securityDeposit: securityDeposit,
      serviceCharge: serviceCharge,
      paymentMethod: paymentMethod,
      noticeDays: noticeDays,
    );
    final now = DateTime.now();
    final docId = payload['id'] as String;
    final appRef = _firestore.collection('applications').doc(docId);
    var appExists = false;
    try {
      appExists = (await appRef.get()).exists;
    } catch (_) {}
    final rawLabel = (payload['submittedAtLabel'] as String? ?? '').trim();
    final formattedLabel = (rawLabel.isEmpty || rawLabel == 'Just now')
        ? formatRequestDateTimeLabel(now.millisecondsSinceEpoch, '')
        : rawLabel;
    await appRef.set({
      ...payload,
      'submittedAtLabel': formattedLabel,
      if (!appExists) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await CrossUserNotificationService.notifyUser(
      recipientUid: item.ownerId,
      title: 'New Lease Request',
      body:
          '$tenantName submitted an application for ${item.propertyTitle} (Move-in: ${item.requestedMoveInMonth}).',
      route: AppRoutes.ownerLeases,
      leasesTab: 1,
      firestore: _firestore,
    );
  }

  @override
  Future<void> cancelApplication({
    required String requestId,
    required String tenantId,
  }) async {
    final docRef = await _resolveAppDoc(requestId, tenantId);
    if (docRef == null) return;
    await docRef.set({
      'status': LeaseRequestStatus.cancelled.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> replyToApplication({
    required String requestId,
    required String tenantId,
    required LeaseNegotiationMessage message,
    int? proposedRent,
    bool? sharePhoneBeforeApproval,
  }) async {
    final docRef = await _resolveAppDoc(requestId, tenantId);
    if (docRef == null) return;
    final snap = await docRef.get();
    final existingMsgs =
        List<dynamic>.from(snap.data()?['messages'] as List<dynamic>? ?? []);
    existingMsgs.add(messageToMap(message));

    final currentStatus = snap.data()?['status'] as String? ?? 'pending';
    final nextStatus = proposedRent != null ||
            currentStatus == LeaseRequestStatus.pending.name ||
            currentStatus == LeaseRequestStatus.counterOffer.name
        ? LeaseRequestStatus.negotiating.name
        : currentStatus;

    await docRef.set({
      'messages': existingMsgs,
      'status': nextStatus,
      'negotiationNote': message.message,
      if (proposedRent != null) 'proposedRent': proposedRent,
      if (sharePhoneBeforeApproval != null)
        'sharePhoneBeforeApproval': sharePhoneBeforeApproval,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final ownerId = snap.data()?['ownerId'] as String? ?? '';
    final propTitle = snap.data()?['fullPropertyTitle'] as String? ??
        snap.data()?['propertyTitle'] as String? ??
        'your property';
    await CrossUserNotificationService.notifyUser(
      recipientUid: ownerId,
      title: 'Tenant Sent a Negotiation Reply',
      body: '${message.senderName} replied on $propTitle: "${message.message}"',
      route: AppRoutes.ownerLeases,
      leasesTab: 1,
      firestore: _firestore,
    );
  }

  Future<String> _resolveVerifiedTenantNid(
    String tenantUid,
    String providedNid,
    Map<String, dynamic> appData,
  ) async {
    final trimmed = providedNid.trim();
    if (trimmed.isNotEmpty) return trimmed;
    try {
      final userSnap = await _firestore.collection('users').doc(tenantUid).get();
      final nidMap = userSnap.data()?['nid'] as Map<String, dynamic>?;
      final fromUser = (nidMap?['nidNumber'] as String? ?? '').trim();
      if (fromUser.isNotEmpty) return fromUser;
    } catch (_) {}
    final fromApp = (appData['nidNumber'] as String? ?? '').trim();
    if (fromApp.isNotEmpty && !fromApp.contains('•')) return fromApp;
    return '';
  }

  Future<String?> _activateLeaseAtomically({
    required DocumentReference<Map<String, dynamic>> docRef,
    required Map<String, dynamic> appData,
    required String effectiveTenantId,
    required String tenantName,
    required String tenantEmail,
    required String tenantPhone,
    required String tenantNid,
    required int agreedMonthlyRent,
    required String notificationTitle,
    required String notificationBody,
  }) async {
    final propertyId = (appData['propertyId'] as String? ?? '').trim();
    final agreementId = 'lease-${docRef.id}';
    final propertyTitle = appData['fullPropertyTitle'] as String? ??
        '${appData['propertyTitle'] ?? 'Property'}';
    var durationMonths = 12;
    var noticeDays = (appData['noticeDays'] as num?)?.toInt() ?? 60;
    var securityDeposit =
        (appData['securityDeposit'] as num?)?.toInt() ?? agreedMonthlyRent * 2;
    var serviceCharge = (appData['serviceCharge'] as num?)?.toInt() ?? 2000;
    var paymentMethod =
        appData['paymentMethod'] as String? ?? 'bKash / Bank Transfer';
    var ownerPhone = (appData['ownerPhone'] as String? ?? '').trim();
    var ownerRating = 4.9;

    final propRef = propertyId.isNotEmpty
        ? _firestore.collection('properties').doc(propertyId)
        : null;
    if (propRef != null) {
      try {
        final pSnap = await propRef.get();
        final pData = pSnap.data();
        if (pData != null) {
          if (pData['occupied'] == true || pData['status'] == 'occupied') {
            await docRef.set({
              'status': LeaseRequestStatus.rejected.name,
              'negotiationNote': 'Property leased to another tenant.',
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
            return 'This property is already on an active lease with another tenant.';
          }
          final tpl = pData['leaseTemplate'] as Map<String, dynamic>?;
          durationMonths =
              (tpl?['leaseDurationMonths'] as num?)?.toInt() ?? durationMonths;
          noticeDays = (tpl?['noticeDays'] as num?)?.toInt() ?? noticeDays;
          securityDeposit = (tpl?['securityDeposit'] as num?)?.toInt() ??
              (pData['securityDeposit'] as num?)?.toInt() ??
              securityDeposit;
          serviceCharge = (tpl?['serviceCharge'] as num?)?.toInt() ??
              (pData['serviceCharge'] as num?)?.toInt() ??
              serviceCharge;
          paymentMethod = tpl?['paymentMethod'] as String? ?? paymentMethod;
          ownerRating = (pData['ownerRating'] as num?)?.toDouble() ?? ownerRating;
          if (ownerPhone.isEmpty) {
            ownerPhone = (pData['ownerPhone'] as String? ?? '').trim();
          }
        }
      } catch (_) {}
    }

    final resolvedNid = await _resolveVerifiedTenantNid(
      effectiveTenantId,
      tenantNid,
      appData,
    );
    final now = DateTime.now();
    final start =
        parseMoveInMonth(appData['requestedMoveInMonth'] as String?, now);
    final end = DateTime(start.year, start.month + durationMonths, start.day);
    final endLabel = formatLeaseEndLabel(end);

    final agreementPayload = agreementToFirestoreMap(
      agreementId: agreementId,
      propertyId: propertyId,
      propertyTitle: propertyTitle,
      address: appData['address'] as String? ?? 'Dhaka',
      ownerId: appData['ownerId'] as String? ?? '',
      ownerName: appData['ownerName'] as String? ?? 'Property Owner',
      ownerPhone: ownerPhone,
      ownerRating: ownerRating,
      tenantId: effectiveTenantId,
      tenantName: tenantName,
      tenantOccupation: appData['tenantOccupation'] as String? ?? 'Resident',
      tenantPhone: tenantPhone,
      tenantEmail: tenantEmail,
      tenantNid: resolvedNid,
      monthlyRent: agreedMonthlyRent,
      securityDeposit: securityDeposit,
      serviceCharge: serviceCharge,
      startDate: start,
      endDate: end,
      paymentMethod: paymentMethod,
      noticeDays: noticeDays,
    );

    final agreementRef = _firestore.collection('agreements').doc(agreementId);
    try {
      await _firestore.runTransaction((tx) async {
        final txPropSnap = propRef != null ? await tx.get(propRef) : null;
        final txAppSnap = await tx.get(docRef);
        final txAgrSnap = await tx.get(agreementRef);

        final currentAppStatus = txAppSnap.data()?['status'] as String? ?? '';
        if (currentAppStatus == LeaseRequestStatus.cancelled.name ||
            currentAppStatus == LeaseRequestStatus.rejected.name) {
          throw StateError('application-closed');
        }

        if (txPropSnap != null && txPropSnap.exists) {
          final p = txPropSnap.data();
          if (p != null &&
              (p['occupied'] == true || p['status'] == 'occupied')) {
            throw StateError('property-occupied');
          }
        }

        tx.set(
          agreementRef,
          {
            ...agreementPayload,
            if (!txAgrSnap.exists) 'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        tx.set(
          docRef,
          {
            'status': LeaseRequestStatus.approved.name,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        if (propRef != null) {
          tx.set(
            propRef,
            {
              'occupied': true,
              'status': 'occupied',
              'tenantName': tenantName,
              'statusNote': 'On an Active Lease • Ends $endLabel',
              'activeLeaseEndMillis': end.millisecondsSinceEpoch,
              'activeLeaseEndLabel': endLabel,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
        }
      });
    } on StateError catch (err) {
      if (err.message == 'property-occupied') {
        await docRef.set({
          'status': LeaseRequestStatus.rejected.name,
          'negotiationNote': 'Property leased to another tenant.',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return 'This property is already on an active lease with another tenant.';
      }
      return 'This lease application is no longer active.';
    }

    try {
      await _firestore.collection('users').doc(effectiveTenantId).set({
        'hasActiveLease': true,
        'activeLeaseTitle': propertyTitle,
        'vacateNoticeSubmitted': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}

    final ownerId = appData['ownerId'] as String? ?? '';
    await CrossUserNotificationService.notifyUser(
      recipientUid: ownerId,
      title: notificationTitle,
      body: notificationBody,
      route: AppRoutes.ownerLeases,
      leasesTab: 0,
      firestore: _firestore,
    );
    return null;
  }

  @override
  Future<String?> acceptCounterOffer({
    required String requestId,
    required String tenantId,
    required String tenantName,
    String tenantEmail = '',
    String tenantPhone = '',
    String tenantNid = '',
  }) async {
    if (isDemoAccount(tenantEmail)) return null;
    final effectiveTenantId = _resolveTenantUid(tenantId);
    if (effectiveTenantId.trim().isEmpty) return null;

    final agreementsSnap = await _firestore
        .collection('agreements')
        .where('tenantId', isEqualTo: effectiveTenantId)
        .get();
    for (final doc in agreementsSnap.docs) {
      final data = doc.data();
      if ((data['status'] as String? ?? 'active') == 'active') {
        final vacateOk = data['vacateNoticeSubmitted'] as bool? ?? false;
        final err = validateOneActiveLeaseRule(
          hasActiveLease: true,
          vacateNoticeSubmitted: vacateOk,
          activeLeaseTitle: data['propertyTitle'] as String?,
        );
        if (err != null) return err;
      }
    }

    final docRef = await _resolveAppDoc(requestId, effectiveTenantId);
    if (docRef == null) return 'Application not found.';
    final appSnap = await docRef.get();
    final appData = appSnap.data();
    if (appData == null) return 'Application not found.';

    final monthlyRent = (appData['counterOfferRent'] as num?)?.toInt() ??
        (appData['proposedRent'] as num?)?.toInt() ??
        (appData['monthlyRent'] as num?)?.toInt() ??
        0;
    final propertyTitle = appData['fullPropertyTitle'] as String? ??
        '${appData['propertyTitle'] ?? 'Property'}';
    return _activateLeaseAtomically(
      docRef: docRef,
      appData: appData,
      effectiveTenantId: effectiveTenantId,
      tenantName: tenantName,
      tenantEmail: tenantEmail,
      tenantPhone: tenantPhone,
      tenantNid: tenantNid,
      agreedMonthlyRent: monthlyRent,
      notificationTitle: 'Counter-Offer Accepted & Active',
      notificationBody:
          '$tenantName accepted your counter-offer for $propertyTitle (${appData['requestedMoveInMonth'] ?? 'Immediate'}).',
    );
  }

  @override
  Future<String?> confirmOwnerApproval({
    required String requestId,
    required String tenantId,
    required String tenantName,
    String tenantEmail = '',
    String tenantPhone = '',
    String tenantNid = '',
  }) async {
    if (isDemoAccount(tenantEmail)) return null;
    final effectiveTenantId = _resolveTenantUid(tenantId);
    if (effectiveTenantId.trim().isEmpty) return null;

    final agreementsSnap = await _firestore
        .collection('agreements')
        .where('tenantId', isEqualTo: effectiveTenantId)
        .get();
    for (final doc in agreementsSnap.docs) {
      final data = doc.data();
      if ((data['status'] as String? ?? 'active') == 'active') {
        final vacateOk = data['vacateNoticeSubmitted'] as bool? ?? false;
        final err = validateOneActiveLeaseRule(
          hasActiveLease: true,
          vacateNoticeSubmitted: vacateOk,
          activeLeaseTitle: data['propertyTitle'] as String?,
        );
        if (err != null) return err;
      }
    }

    final docRef = await _resolveAppDoc(requestId, effectiveTenantId);
    if (docRef == null) return 'Application not found.';
    final appSnap = await docRef.get();
    final appData = appSnap.data();
    if (appData == null) return 'Application not found.';

    final agreedRent = (appData['proposedRent'] as num?)?.toInt() ??
        (appData['monthlyRent'] as num?)?.toInt() ??
        0;
    final propertyTitle = appData['fullPropertyTitle'] as String? ??
        '${appData['propertyTitle'] ?? 'Property'}';
    return _activateLeaseAtomically(
      docRef: docRef,
      appData: appData,
      effectiveTenantId: effectiveTenantId,
      tenantName: tenantName,
      tenantEmail: tenantEmail,
      tenantPhone: tenantPhone,
      tenantNid: tenantNid,
      agreedMonthlyRent: agreedRent,
      notificationTitle: 'Lease Confirmed & Active',
      notificationBody:
          '$tenantName confirmed the lease for $propertyTitle (${appData['requestedMoveInMonth'] ?? 'Immediate'}).',
    );
  }

  @override
  Future<void> declineOwnerApproval({
    required String requestId,
    required String tenantId,
  }) async {
    final docRef = await _resolveAppDoc(requestId, tenantId);
    if (docRef == null) return;
    final snap = await docRef.get();
    await docRef.set({
      'status': LeaseRequestStatus.cancelled.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final ownerId = snap.data()?['ownerId'] as String? ?? '';
    final propTitle = snap.data()?['fullPropertyTitle'] as String? ??
        snap.data()?['propertyTitle'] as String? ??
        'the property';
    await CrossUserNotificationService.notifyUser(
      recipientUid: ownerId,
      title: 'Tenant Declined Lease Offer',
      body: 'The tenant chose another option and cancelled $propTitle.',
      route: AppRoutes.ownerLeases,
      leasesTab: 1,
      firestore: _firestore,
    );
  }

  @override
  Future<void> submitVacateNotice(String tenantId) async {
    if (isDemoAccount(tenantId)) return;
    final effectiveTenantId = _resolveTenantUid(tenantId);
    if (effectiveTenantId.trim().isEmpty) return;
    final agreementsSnap = await _firestore
        .collection('agreements')
        .where('tenantId', isEqualTo: effectiveTenantId)
        .get();
    var notifyOwnerId = '';
    var notifyPropTitle = 'your property';
    var notifyTenantName = 'Tenant';
    for (final doc in agreementsSnap.docs) {
      final data = doc.data();
      if ((data['status'] as String? ?? 'active') == 'active') {
        notifyOwnerId = data['ownerId'] as String? ?? '';
        notifyPropTitle = data['propertyTitle'] as String? ?? notifyPropTitle;
        notifyTenantName = data['tenantName'] as String? ?? notifyTenantName;
        await doc.reference.set({
          'vacateNoticeSubmitted': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    }

    final appsSnap = await _firestore
        .collection('applications')
        .where('tenantId', isEqualTo: effectiveTenantId)
        .get();
    for (final doc in appsSnap.docs) {
      await doc.reference.set({
        'vacateNoticeSubmitted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    try {
      await _firestore.collection('users').doc(effectiveTenantId).set({
        'vacateNoticeSubmitted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}

    if (notifyOwnerId.isNotEmpty) {
      await CrossUserNotificationService.notifyUser(
        recipientUid: notifyOwnerId,
        title: '2-Month Vacate Notice Submitted',
        body:
            '$notifyTenantName submitted a 2-month vacate notice for $notifyPropTitle. Review or accept it in Leases.',
        route: AppRoutes.ownerLeases,
        leasesTab: 0,
        firestore: _firestore,
      );
    }
  }
}
