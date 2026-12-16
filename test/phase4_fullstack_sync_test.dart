import 'package:flutter_test/flutter_test.dart';

import 'package:rentley_app/core/routing/app_router.dart';
import 'package:rentley_app/core/services/cross_user_notification_service.dart';
import 'package:rentley_app/core/services/profile_firestore_mapper.dart';

void main() {
  test('computeTenantTrustScore computes neutral 50 and bounded scores accurately',
      () {
    expect(computeTenantTrustScore(const []), 50);
    expect(computeTenantTrustScore(List.filled(10, 5.0)), 100);
    // avg = 4.5 -> (4.5/5)*100 = 90
    expect(computeTenantTrustScore(const [5.0, 4.0]), 90);
  });

  test(
      'ownerProfileFromFirestore, tenantProfileFromFirestore, and tenantSearchResultFromFirestore map real live records',
      () {
    final ownerUser = <String, dynamic>{
      'id': 'uid-own-42',
      'fullName': 'Rafiun Islam',
      'avgRating': 4.9,
      'ratingCount': 2,
      'nid': {
        'nidNumber': '19635581234000179',
        'address': 'House 10, Road 11, Banani, Dhaka',
      },
    };
    final ownerProps = [
      {
        'id': 'prop-42',
        'title': 'Banani Heights',
        'unitLabel': 'Flat 4C',
        'address': 'Road 11, Banani, Dhaka',
        'monthlyRent': 50000,
      },
    ];
    final ownerReviews = [
      {
        'fromName': 'Nadia Karim',
        'score': 5,
        'facilityScore': 5,
        'comment': 'Transparent and helpful landlord.',
      },
    ];

    final ownerProfile = ownerProfileFromFirestore(
      ownerId: 'uid-own-42',
      userData: ownerUser,
      propertyDocs: ownerProps,
      tenantRatings: ownerReviews,
    );
    expect(ownerProfile.name, 'Rafiun Islam');
    expect(ownerProfile.nidNumber, '19635581234000179');
    expect(ownerProfile.area, 'Dhaka');
    expect(ownerProfile.rating, 5.0);
    expect(ownerProfile.properties.length, 1);
    expect(ownerProfile.properties.first.rentLabel, '৳ 50,000 / month');
    expect(ownerProfile.reviews.first.authorName, 'Nadia Karim');

    final tenantUser = <String, dynamic>{
      'id': 'uid-ten-88',
      'fullName': 'Nadia Karim',
      'nid': {
        'nidNumber': '19951234567890123',
        'address': 'Road 8A, Dhanmondi, Dhaka',
      },
    };
    final startMs = DateTime(2026, 6, 1).millisecondsSinceEpoch;
    final endMs = DateTime(2027, 5, 31).millisecondsSinceEpoch;
    final activeAgreement = <String, dynamic>{
      'propertyTitle': 'Banani Heights • Flat 4C',
      'address': 'Road 11, Banani, Dhaka',
      'startDateMillis': startMs,
      'endDateMillis': endMs,
      'ownerName': 'Rafiun Islam',
      'status': 'active',
    };
    final paymentDocs = [
      {'status': 'confirmed'},
      {'status': 'pending'},
    ];
    final tenantReviews = [
      {
        'agreementId': 'lease-old-1',
        'fromName': 'Dr. Karim',
        'score': 5,
        'comment': 'Always paid on time.',
      },
      {
        'agreementId': 'lease-old-2',
        'fromName': 'Farhana',
        'score': 4,
        'comment': 'Clean flat handover.',
      },
    ];

    final tenantProfile = tenantProfileFromFirestore(
      userData: tenantUser,
      activeAgreement: activeAgreement,
      paymentDocs: paymentDocs,
      ownerRatings: tenantReviews,
    );
    expect(tenantProfile.location, 'Dhaka');
    expect(tenantProfile.onTimePayCount, 1);
    expect(tenantProfile.totalCycles, 2);
    expect(tenantProfile.unitCareRating, 4.5);
    expect(tenantProfile.unitCareLabel, 'Pristine');
    expect(tenantProfile.activeAgreementTitle, 'Banani Heights • Flat 4C');
    expect(tenantProfile.reviews.length, 2);

    final searchRes = tenantSearchResultFromFirestore(
      tenantUid: 'uid-ten-88',
      userData: tenantUser,
      completedAgreements: [
        {
          'propertyTitle': 'Lakeview Apt 2A',
          'address': 'Gulshan 1, Dhaka',
          'ownerName': 'Dr. Karim',
          'startDateMillis': startMs,
          'endDateMillis': endMs,
          'depositReturned': true,
        },
      ],
      ownerRatings: tenantReviews,
    );
    expect(searchRes.fullName, 'Nadia Karim');
    expect(searchRes.nidNumber, '19951234567890123');
    expect(searchRes.trustScore, 90);
    expect(searchRes.avgRating, 4.5);
    expect(searchRes.completedLeases, 1);
    expect(searchRes.completedLeaseRecords.first.ownerName, 'Dr. Karim');
    expect(searchRes.ownerReviews.length, 2);
  });

  test('buildCrossUserNotificationPayload matches firestore.rules allowlist', () {
    final payload = buildCrossUserNotificationPayload(
      id: 'notif-123',
      recipientUid: 'uid-owner-42',
      title: 'New Lease Request',
      body: 'Nadia applied for Banani Heights.',
      route: AppRoutes.ownerLeases,
      leasesTab: 1,
      historyTab: 0,
      createdAtMillis: 1700000000000,
    );

    const allowedKeys = {
      'id',
      'recipientUid',
      'title',
      'body',
      'timeLabel',
      'route',
      'leasesTab',
      'historyTab',
      'type',
      'targetRoute',
      'entityId',
      'isRead',
      'createdAtMillis',
    };
    expect(payload.keys.toSet().difference(allowedKeys), isEmpty);
    expect(payload['recipientUid'], 'uid-owner-42');
    expect(payload['leasesTab'], 1);
    expect(payload['isRead'], isFalse);
  });
}
