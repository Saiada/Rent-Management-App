import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/demo_account.dart';
// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import '../../../../core/models/application_model.dart';
import '../../../../core/models/tenant_history_models.dart';
import '../../../../core/services/lease_firestore_mapper.dart';
import '../../../../core/services/payment_rating_mapper.dart';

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
}

// NEW UPDATE (Mini Phase 3.3 - Live Firestore Tenant Applications, Active Leases & Vacate Sync)
class FirebaseTenantHistoryRepository implements TenantHistoryRepository {
  final FirebaseFirestore? _firestoreOverride;
  final MockTenantHistoryRepository _demoFallback;

  FirebaseTenantHistoryRepository({
    FirebaseFirestore? firestore,
    MockTenantHistoryRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _demoFallback = demoFallback ?? MockTenantHistoryRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Future<DocumentReference<Map<String, dynamic>>?> _resolveAppDoc(
    String requestId,
    String tenantId,
  ) async {
    final direct = _firestore.collection('applications').doc(requestId);
    final directSnap = await direct.get();
    if (directSnap.exists) return direct;

    final scoped = _firestore
        .collection('applications')
        .doc(scopedApplicationDocId(requestId, tenantId));
    final scopedSnap = await scoped.get();
    if (scopedSnap.exists) return scoped;
    return null;
  }

  @override
  Future<TenantHistoryData> getHistory(String tenantId, {String? email}) async {
    if (isDemoAccount(email ?? tenantId)) {
      return _demoFallback.getHistory(tenantId, email: email);
    }
    if (tenantId.trim().isEmpty) {
      return const TenantHistoryData();
    }

    final agreementsSnap = await _firestore
        .collection('agreements')
        .where('tenantId', isEqualTo: tenantId)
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
        .where('tenantId', isEqualTo: tenantId)
        .get();
    final requestedLeases = appsSnap.docs
        .map((d) => requestedLeaseFromFirestoreMap(d.id, d.data()))
        .toList();

    final paymentsSnap = await _firestore
        .collection('payments')
        .where('tenantId', isEqualTo: tenantId)
        .get();
    final payments = paymentsSnap.docs
        .map((d) => tenantHistoryPaymentFromFirestoreMap(d.id, d.data()))
        .toList();

    return TenantHistoryData(
      activeLease: activeLease,
      pastTenancies: pastTenancies,
      payments: payments,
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
    if (isDemoAccount(tenantEmail) || tenantId.trim().isEmpty) return;

    var unitLabel = '';
    var securityDeposit = item.monthlyRent * 2;
    var serviceCharge = 2000;
    var paymentMethod = 'bKash / Bank Transfer';
    var noticeDays = 60;

    final propSnap =
        await _firestore.collection('properties').doc(item.propertyId).get();
    if (propSnap.exists && propSnap.data() != null) {
      final pData = propSnap.data()!;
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

    final payload = applicationToFirestoreMap(
      item: item,
      tenantId: tenantId,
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
    final docId = payload['id'] as String;
    await _firestore.collection('applications').doc(docId).set({
      ...payload,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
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

    await docRef.set({
      'messages': existingMsgs,
      'status': LeaseRequestStatus.negotiating.name,
      'negotiationNote': message.message,
      'proposedRent': ?proposedRent,
      'sharePhoneBeforeApproval': ?sharePhoneBeforeApproval,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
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
    if (isDemoAccount(tenantEmail) || tenantId.trim().isEmpty) return null;

    final agreementsSnap = await _firestore
        .collection('agreements')
        .where('tenantId', isEqualTo: tenantId)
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

    final docRef = await _resolveAppDoc(requestId, tenantId);
    if (docRef == null) return 'Application not found.';
    final appSnap = await docRef.get();
    final appData = appSnap.data();
    if (appData == null) return 'Application not found.';

    final propertyId = appData['propertyId'] as String? ?? '';
    final monthlyRent = (appData['counterOfferRent'] as num?)?.toInt() ??
        (appData['proposedRent'] as num?)?.toInt() ??
        (appData['monthlyRent'] as num?)?.toInt() ??
        0;
    final now = DateTime.now();
    final agreementPayload = agreementToFirestoreMap(
      agreementId: 'lease-$propertyId',
      propertyId: propertyId,
      propertyTitle:
          appData['fullPropertyTitle'] as String? ??
              '${appData['propertyTitle'] ?? 'Property'}',
      address: appData['address'] as String? ?? 'Dhaka',
      ownerId: appData['ownerId'] as String? ?? '',
      ownerName: appData['ownerName'] as String? ?? 'Property Owner',
      tenantId: tenantId,
      tenantName: tenantName,
      tenantOccupation: appData['tenantOccupation'] as String? ?? 'Resident',
      tenantPhone: tenantPhone,
      tenantEmail: tenantEmail,
      tenantNid: tenantNid,
      monthlyRent: monthlyRent,
      securityDeposit:
          (appData['securityDeposit'] as num?)?.toInt() ?? monthlyRent * 2,
      serviceCharge: (appData['serviceCharge'] as num?)?.toInt() ?? 2000,
      startDate: now,
      endDate: DateTime(now.year + 1, now.month, now.day),
      paymentMethod:
          appData['paymentMethod'] as String? ?? 'bKash / Bank Transfer',
      noticeDays: (appData['noticeDays'] as num?)?.toInt() ?? 60,
    );

    await docRef.set({
      'status': LeaseRequestStatus.approved.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _firestore
        .collection('agreements')
        .doc('lease-$propertyId')
        .set({
      ...agreementPayload,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (propertyId.isNotEmpty) {
      await _firestore.collection('properties').doc(propertyId).set({
        'occupied': true,
        'status': 'occupied',
        'tenantName': tenantName,
        'statusNote': 'Active Lease',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    return null;
  }

  @override
  Future<void> submitVacateNotice(String tenantId) async {
    if (tenantId.trim().isEmpty || isDemoAccount(tenantId)) return;
    final agreementsSnap = await _firestore
        .collection('agreements')
        .where('tenantId', isEqualTo: tenantId)
        .get();
    for (final doc in agreementsSnap.docs) {
      if ((doc.data()['status'] as String? ?? 'active') == 'active') {
        await doc.reference.set({
          'vacateNoticeSubmitted': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    }

    final appsSnap = await _firestore
        .collection('applications')
        .where('tenantId', isEqualTo: tenantId)
        .get();
    for (final doc in appsSnap.docs) {
      await doc.reference.set({
        'vacateNoticeSubmitted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }
}
