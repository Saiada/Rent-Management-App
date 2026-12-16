import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentley_app/core/models/application_model.dart';
import 'package:rentley_app/core/models/auth_models.dart';
import 'package:rentley_app/core/models/owner_workspace_models.dart';
import 'package:rentley_app/core/models/tenant_history_models.dart';
import 'package:rentley_app/core/services/lease_firestore_mapper.dart';
import 'package:rentley_app/features/auth/providers/auth_providers.dart';
import 'package:rentley_app/features/owner/leases/providers/owner_leases_providers.dart';
import 'package:rentley_app/features/owner/leases/providers/owner_leases_repository.dart';
import 'package:rentley_app/features/owner/properties/providers/owner_properties_providers.dart';
import 'package:rentley_app/features/tenant/history/providers/tenant_history_providers.dart';
import 'package:rentley_app/features/tenant/history/providers/tenant_history_repository.dart';

class _RecordingOwnerLeasesRepo extends MockOwnerLeasesRepository {
  final OwnerLeasesWorkspace seeded;
  String? approvedAppId;
  String? rejectedAppId;
  String? nidReviewedAppId;
  int? lastCounterRent;

  _RecordingOwnerLeasesRepo(this.seeded);

  @override
  Future<OwnerLeasesWorkspace> getWorkspace({
    required String ownerId,
    required String ownerEmail,
  }) async =>
      seeded;

  @override
  Future<String?> approveApplication({
    required OwnerApplicationItem app,
    required String ownerId,
    required String ownerName,
    String ownerPhone = '',
  }) async {
    approvedAppId = app.id;
    return null;
  }

  @override
  Future<void> rejectApplication(String applicationId) async {
    rejectedAppId = applicationId;
  }

  @override
  Future<void> counterOfferApplication({
    required String applicationId,
    required int proposedRent,
    required String note,
    required String ownerName,
    String? ownerPhone,
  }) async {
    lastCounterRent = proposedRent;
  }

  @override
  Future<void> markNidReviewed(String applicationId) async {
    nidReviewedAppId = applicationId;
  }
}

class _RecordingTenantHistoryRepo extends MockTenantHistoryRepository {
  RequestedLeaseItem? lastSubmitted;
  String? lastCancelledId;
  bool vacateSubmittedCalled = false;
  LeaseNegotiationMessage? lastReply;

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
    lastSubmitted = item;
  }

  @override
  Future<void> cancelApplication({
    required String requestId,
    required String tenantId,
  }) async {
    lastCancelledId = requestId;
  }

  @override
  Future<void> submitVacateNotice(String tenantId) async {
    vacateSubmittedCalled = true;
  }

  @override
  Future<void> replyToApplication({
    required String requestId,
    required String tenantId,
    required LeaseNegotiationMessage message,
    int? proposedRent,
    bool? sharePhoneBeforeApproval,
  }) async {
    lastReply = message;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
      'Bidirectional Lease & Application Lifecycle preserves original Tenant & Owner info across negotiation and activation',
      () {
    // Two distinct tenants applying to the same property get collision-free document IDs
    expect(
      scopedApplicationDocId('req-prop-9', 'tenant-A'),
      isNot(scopedApplicationDocId('req-prop-9', 'tenant-B')),
    );

    const request = RequestedLeaseItem(
      id: 'req-prop-9',
      propertyId: 'prop-9',
      propertyTitle: 'Lakeview Tower • Flat 6A',
      address: 'Road 18, Banani, Dhaka',
      ownerId: 'uid-owner-1',
      landlordName: 'Rafiun Islam',
      monthlyRent: 45000,
      requestedAtLabel: 'Just now',
      note: 'Can we start next month at ৳ 42,000/mo?',
      status: LeaseRequestStatus.negotiating,
      requestedMoveInMonth: 'January 2027',
      sharePhoneBeforeApproval: true,
      messages: [
        LeaseNegotiationMessage(
          senderRole: 'tenant',
          senderName: 'Nadia Karim',
          message: 'Can we start next month at ৳ 42,000/mo?',
          proposedRent: 42000,
          timestampLabel: 'Just now',
        ),
      ],
    );

    final doc = applicationToFirestoreMap(
      item: request,
      tenantId: 'uid-tenant-2',
      tenantName: 'Nadia Karim',
      tenantEmail: 'nadia@rentley.app',
      tenantPhone: '01712345678',
      tenantNid: '19951234567890123',
      tenantOccupation: 'Architect',
      tenantRating: 4.95,
      hasCurrentActiveLease: true,
      currentLeaseEndLabel: '28 Feb 2027',
      vacateNoticeSubmitted: true,
    );

    // Owner side parses applicant cleanly
    final ownerApp = ownerApplicationFromFirestoreMap(doc['id'] as String, doc);
    expect(ownerApp.tenantId, 'uid-tenant-2');
    expect(ownerApp.tenantName, 'Nadia Karim');
    expect(ownerApp.tenantPhone, '01712345678');
    expect(ownerApp.proposedRent, 42000);
    expect(ownerApp.vacateNoticeSubmitted, isTrue);
    expect(ownerApp.canActivateNow, isTrue);
    expect(ownerApp.sharePhoneBeforeApproval, isTrue);

    // Owner sends counter-offer (43,500)
    final msgs = List<dynamic>.from(doc['messages'] as List<dynamic>);
    msgs.add(
      messageToMap(
        const LeaseNegotiationMessage(
          senderRole: 'owner',
          senderName: 'Rafiun Islam',
          message: 'Meet in the middle at ৳ 43,500/mo.',
          proposedRent: 43500,
          timestampLabel: 'Just now',
        ),
      ),
    );
    doc['status'] = 'counterOffer';
    doc['proposedRent'] = 43500;
    doc['counterOfferRent'] = 43500;
    doc['counterOfferNote'] = 'Owner counter-offer: Meet in the middle at ৳ 43,500/mo.';
    doc['messages'] = msgs;

    // Tenant side reads counter-offer & full thread
    final tenantView =
        requestedLeaseFromFirestoreMap(doc['id'] as String, doc);
    expect(tenantView.status, LeaseRequestStatus.counterOffer);
    expect(tenantView.counterOfferRent, 43500);
    expect(tenantView.messages.length, 2);
    expect(tenantView.messages.last.senderRole, 'owner');

    // Lease converts into Active Agreement -> both Owner & Tenant views sync cleanly
    final start = DateTime(2027, 1, 1);
    final end = DateTime(2027, 12, 31);
    final agreementMap = agreementToFirestoreMap(
      agreementId: 'lease-prop-9',
      propertyId: 'prop-9',
      propertyTitle: 'Lakeview Tower • Flat 6A',
      address: 'Road 18, Banani, Dhaka',
      ownerId: 'uid-owner-1',
      ownerName: 'Rafiun Islam',
      ownerRating: 4.9,
      tenantId: 'uid-tenant-2',
      tenantName: 'Nadia Karim',
      tenantPhone: '01712345678',
      tenantEmail: 'nadia@rentley.app',
      tenantNid: '19951234567890123',
      monthlyRent: 43500,
      securityDeposit: 87000,
      serviceCharge: 2500,
      startDate: start,
      endDate: end,
    );

    final ownerActive =
        ownerActiveLeaseFromFirestoreMap('lease-prop-9', agreementMap);
    expect(ownerActive.tenantName, 'Nadia Karim');
    expect(ownerActive.monthlyRent, 43500);

    final tenantActive = tenantActiveLeaseFromFirestoreMap(agreementMap);
    expect(tenantActive.landlordName, 'Rafiun Islam');
    expect(tenantActive.monthlyRent, 43500);

    final dash = tenantDashboardFromAgreementMap(
      tenantFullName: 'Nadia Karim',
      activeAgreement: agreementMap,
    );
    expect(dash.activeLease, isNotNull);
    expect(dash.propertyName, 'Lakeview Tower');
    expect(dash.unitName, 'Flat 6A');
    expect(dash.monthlyRent, 43500);

    final emptyDash = tenantDashboardFromAgreementMap(
      tenantFullName: 'Clean User',
      activeAgreement: null,
    );
    expect(emptyDash.activeLease, isNull);
  });

  test('validateOneActiveLeaseRule enforces 2-month vacate notice before activating new lease',
      () {
    expect(
      validateOneActiveLeaseRule(
        hasActiveLease: false,
        vacateNoticeSubmitted: false,
      ),
      isNull,
    );
    expect(
      validateOneActiveLeaseRule(
        hasActiveLease: true,
        vacateNoticeSubmitted: false,
        activeLeaseTitle: 'Skyline Terrace • Apt 5C',
      ),
      contains('Notice to Vacate'),
    );
    expect(
      validateOneActiveLeaseRule(
        hasActiveLease: true,
        vacateNoticeSubmitted: true,
        activeLeaseTitle: 'Skyline Terrace • Apt 5C',
      ),
      isNull,
    );
  });

  test(
      'OwnerLeasesNotifier blocks self-rental & un-vacated tenant, and approves eligible applicant while occupying property',
      () async {
    const selfApp = OwnerApplicationItem(
      id: 'app-self',
      propertyId: 'prop-33',
      propertyTitle: 'Banani Suite',
      unitLabel: 'Flat 1A',
      tenantId: 'owner.leases33@rentley.app', // matches signed-in Mock user id
      tenantName: 'Same User',
      tenantOccupation: 'Owner',
      nidNumber: '19922695847000182',
      tenantRating: 5.0,
      monthlyRent: 40000,
      submittedAtLabel: 'Just now',
      status: OwnerApplicationStatus.pending,
    );
    const blockedApp = OwnerApplicationItem(
      id: 'app-blocked',
      propertyId: 'prop-33',
      propertyTitle: 'Banani Suite',
      unitLabel: 'Flat 1A',
      tenantId: 'tenant-unvacated',
      tenantName: 'Busy Tenant',
      tenantOccupation: 'Engineer',
      nidNumber: '19942695847000311',
      tenantRating: 4.8,
      monthlyRent: 40000,
      submittedAtLabel: 'Just now',
      status: OwnerApplicationStatus.pending,
      hasCurrentActiveLease: true,
      currentLeaseEndLabel: '30 Jun 2027',
      vacateNoticeSubmitted: false,
    );
    const eligibleApp = OwnerApplicationItem(
      id: 'app-ok',
      propertyId: 'prop-33',
      propertyTitle: 'Banani Suite',
      unitLabel: 'Flat 1A',
      tenantId: 'tenant-eligible',
      tenantName: 'Arif Chowdhury',
      tenantOccupation: 'Doctor',
      nidNumber: '19912695847000555',
      tenantRating: 4.9,
      monthlyRent: 40000,
      submittedAtLabel: 'Just now',
      status: OwnerApplicationStatus.pending,
      hasCurrentActiveLease: true,
      vacateNoticeSubmitted: true,
    );

    final repo = _RecordingOwnerLeasesRepo(
      const OwnerLeasesWorkspace(
        applications: [selfApp, blockedApp, eligibleApp],
      ),
    );
    final container = ProviderContainer(
      overrides: [ownerLeasesRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await container.read(authStateProvider.notifier).signIn(
          email: 'owner.leases33@rentley.app',
          password: 'Password1',
          accountType: AccountType.propertyOwner,
        );
    await container.read(ownerPropertiesProvider.notifier).addProperty(
          const OwnerPropertyItem(
            id: 'prop-33',
            title: 'Banani Suite',
            unitLabel: 'Flat 1A',
            address: 'Road 7, Banani, Dhaka',
            area: 'Banani',
            bedrooms: 2,
            bathrooms: 2,
            sqft: 1200,
            monthlyRent: 40000,
            securityDeposit: 80000,
            serviceCharge: 3500,
            noticePeriod: '3 Months',
            occupied: false,
            leaseLinkToken: 'banani-33',
          ),
        );

    final notifier = container.read(ownerLeasesProvider.notifier);

    final selfErr = await notifier.approveApplication('app-self');
    expect(selfErr, contains('same user cannot be both Owner and Tenant'));

    final activeErr = await notifier.approveApplication('app-blocked');
    expect(activeErr, contains('has not submitted 2-month vacate notice'));

    final okErr = await notifier.approveApplication('app-ok');
    expect(okErr, isNull);
    expect(repo.approvedAppId, 'app-ok');

    // Verify approved active lease carries real property address, deposit, service charge & notice
    final workspace = await container.read(ownerLeasesProvider.future);
    final activeLease = workspace.activeLeases.firstWhere(
      (l) => l.propertyId == 'prop-33',
    );
    expect(activeLease.address, 'Road 7, Banani, Dhaka');
    expect(activeLease.securityDeposit, 80000);
    expect(activeLease.serviceCharge, 3500);
    expect(activeLease.noticeDays, 90);
    expect(activeLease.tenantId, 'tenant-eligible');
    expect(activeLease.tenantName, 'Arif Chowdhury');

    // Verify counter-offer, markNidReviewed, and reject forward cleanly
    await notifier.markNidReviewed('app-blocked');
    expect(repo.nidReviewedAppId, 'app-blocked');

    await notifier.counterOfferApplication(
      'app-blocked',
      proposedRent: 38500,
      note: 'Can do 38,500 once vacate notice submitted.',
    );
    expect(repo.lastCounterRent, 38500);

    await notifier.rejectApplication('app-blocked');
    expect(repo.rejectedAppId, 'app-blocked');

    final props = await container.read(ownerPropertiesProvider.future);
    final occupiedProp = props.firstWhere((p) => p.id == 'prop-33');
    expect(occupiedProp.occupied, isTrue);
    expect(occupiedProp.tenantName, 'Arif Chowdhury');
  });

  test('TenantHistoryNotifier forwards submit, reply, cancel, and vacate to repository',
      () async {
    final repo = _RecordingTenantHistoryRepo();
    final container = ProviderContainer(
      overrides: [tenantHistoryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await container.read(authStateProvider.notifier).signIn(
          email: 'tenant33@rentley.app',
          password: 'Password1',
        );

    final notifier = container.read(tenantHistoryProvider.notifier);
    await notifier.addRequestedLease(
      const RequestedLeaseItem(
        id: 'req-prop-77',
        propertyId: 'prop-77',
        propertyTitle: 'Park View • 2B',
        address: 'Dhanmondi, Dhaka',
        ownerId: 'owner-9',
        landlordName: 'Owner Nine',
        monthlyRent: 32000,
        requestedAtLabel: 'Just now',
      ),
    );
    expect(repo.lastSubmitted?.id, 'req-prop-77');

    await notifier.replyToNegotiation(
      requestId: 'req-prop-77',
      message: 'Can we shift rent date to 5th?',
      proposedRent: 30000,
      sharePhone: true,
    );
    expect(repo.lastReply?.proposedRent, 30000);

    await notifier.submitVacateNotice();
    expect(repo.vacateSubmittedCalled, isTrue);

    await notifier.cancelRequestedLease('req-prop-77');
    expect(repo.lastCancelledId, 'req-prop-77');
  });

  test(
      'requestedLeaseFromFirestoreMap & ownerApplicationFromFirestoreMap preserve all 6 statuses and names/IDs',
      () {
    for (final rawStatus in const [
      'pending',
      'negotiating',
      'counterOffer',
      'ownerApproved',
      'approved',
      'rejected',
      'cancelled',
    ]) {
      final data = <String, dynamic>{
        'id': 'app-$rawStatus',
        'propertyId': 'prop-map-1',
        'propertyTitle': 'Star View',
        'unitLabel': 'Flat 8B',
        'address': 'Gulshan 1, Dhaka',
        'ownerId': 'uid-own-1',
        'ownerName': 'Tariq Mahmood',
        'tenantId': 'uid-ten-1',
        'tenantName': 'Sadia Afrin',
        'tenantPhone': '01812345678',
        'monthlyRent': 50000,
        'status': rawStatus,
        'sharePhoneBeforeApproval': true,
        'messages': [
          {
            'senderRole': 'tenant',
            'senderName': 'Sadia Afrin',
            'message': 'Checking move-in.',
            'timestampLabel': 'Just now',
          },
        ],
      };

      final tView = requestedLeaseFromFirestoreMap('app-$rawStatus', data);
      expect(tView.status.name, rawStatus);
      expect(tView.ownerId, 'uid-own-1');
      expect(tView.landlordName, 'Tariq Mahmood');
      expect(tView.sharePhoneBeforeApproval, isTrue);

      final oView = ownerApplicationFromFirestoreMap('app-$rawStatus', data);
      expect(oView.tenantId, 'uid-ten-1');
      expect(oView.tenantName, 'Sadia Afrin');
      expect(oView.tenantPhone, '01812345678');
      expect(oView.messages.length, 1);
    }
  });

  test(
      'TenantHistoryNotifier.acceptCounterOffer enforces vacate notice before approving counter-offer',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(authStateProvider.notifier).signIn(
          email: 'demo@rentley.app',
          password: 'Password1',
        );

    final notifier = container.read(tenantHistoryProvider.notifier);
    // Demo tenant has activeLease and vacateNoticeSubmitted == false -> blocked!
    final blocked = await notifier.acceptCounterOffer('req-demo-2');
    expect(blocked, contains('Notice to Vacate'));

    // After submitting 2-month vacate notice -> counter-offer acceptance succeeds!
    await notifier.submitVacateNotice();
    final allowed = await notifier.acceptCounterOffer('req-demo-2');
    expect(allowed, isNull);
  });

  test(
      'parseMoveInMonth & tenantDashboardFromAgreementMap align future move-in due dates & owner info',
      () {
    final now = DateTime(2026, 12, 14);
    final feb2027 = parseMoveInMonth('February 2027', now);
    expect(feb2027, DateTime(2027, 2, 1));
    expect(parseMoveInMonth('Immediate', now), now);

    final agreement = agreementToFirestoreMap(
      agreementId: 'lease-future-1',
      propertyId: 'prop-future-1',
      propertyTitle: 'Moon House • 9B',
      address: 'Road 7, Uttara, Dhaka',
      ownerId: 'uid-owner-moon',
      ownerName: 'Rafi Un Nisa',
      ownerPhone: '01711223344',
      tenantId: 'uid-tenant-moon',
      tenantName: 'Sara Hasan',
      monthlyRent: 14000,
      securityDeposit: 28000,
      serviceCharge: 2000,
      startDate: feb2027,
      endDate: DateTime(2028, 2, 1),
    );

    final dash = tenantDashboardFromAgreementMap(
      tenantFullName: 'Sara Hasan',
      activeAgreement: agreement,
    );
    expect(dash.rentDueDate, DateTime(2027, 2, 5));
    expect(dash.monthlyRent, 14000);
    expect(dash.serviceCharge, 2000);
    expect(dash.activeLease?.ownerId, 'uid-owner-moon');
    expect(dash.activeLease?.landlordPhone, '01711223344');

    final hist = tenantActiveLeaseFromFirestoreMap(agreement);
    expect(hist.agreementId, 'lease-future-1');
    expect(hist.propertyId, 'prop-future-1');
    expect(hist.ownerId, 'uid-owner-moon');
    expect(hist.ownerPhone, '01711223344');
    expect(hist.serviceCharge, 2000);
    expect(hist.noticeDays, 60);
    expect(hist.paymentMethod, 'bKash / Bank Transfer');
  });

  test('Completed lease requests map cleanly and format request timestamps', () {
    final now = DateTime(2026, 12, 14, 15, 30);
    final req = {
      'id': 'app-comp-1',
      'propertyId': 'prop-comp-1',
      'propertyTitle': 'Emerald Tower',
      'unitLabel': 'Flat 8A',
      'address': 'Banani, Dhaka',
      'ownerId': 'uid-owner-comp',
      'ownerName': 'Rafiun',
      'tenantId': 'uid-ten-comp',
      'tenantName': 'Sara',
      'monthlyRent': 45000,
      'submittedAtLabel': 'Just now',
      'createdAtMillis': now.millisecondsSinceEpoch,
      'status': 'completed',
    };
    final tenantView = requestedLeaseFromFirestoreMap('app-comp-1', req);
    expect(tenantView.status, LeaseRequestStatus.completed);
    expect(tenantView.canCancel, isFalse);
    expect(tenantView.requestedAtLabel, contains('14 Dec 2026'));

    final ownerView = ownerApplicationFromFirestoreMap('app-comp-1', req);
    expect(ownerView.status, OwnerApplicationStatus.completed);
    expect(ownerView.submittedAtLabel, contains('14 Dec 2026'));
  });

  test('Confirmed agreement preserves full verified Tenant NID for connected Owner',
      () {
    final confirmedMap = agreementToFirestoreMap(
      agreementId: 'lease-nid-1',
      propertyId: 'prop-x-1',
      propertyTitle: 'X Heights • Flat 1A',
      address: 'Road 3, Banani, Dhaka',
      ownerId: 'uid-x',
      ownerName: 'Owner X',
      tenantId: 'uid-y',
      tenantName: 'Tenant Y',
      tenantNid: '19922695847000182',
      monthlyRent: 35000,
      securityDeposit: 70000,
      serviceCharge: 2000,
      startDate: DateTime(2026, 12, 15),
      endDate: DateTime(2027, 12, 15),
    );
    final ownerLease = ownerActiveLeaseFromFirestoreMap('lease-nid-1', confirmedMap);
    expect(ownerLease.tenantNid, '19922695847000182');
    expect(ownerLease.endDate.year, 2027);
  });
}
