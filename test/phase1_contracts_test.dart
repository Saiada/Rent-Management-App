import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentley_app/core/constants/formatters.dart';
import 'package:rentley_app/core/constants/validators.dart';
import 'package:rentley_app/core/models/agreement_model.dart';
import 'package:rentley_app/core/models/application_model.dart';
import 'package:rentley_app/core/models/auth_models.dart';
import 'package:rentley_app/core/models/notification_model.dart';
import 'package:rentley_app/core/models/payment_model.dart';
import 'package:rentley_app/core/models/property_model.dart';
import 'package:rentley_app/core/models/rating_model.dart';
import 'package:rentley_app/core/models/tenant_history_models.dart';
import 'package:rentley_app/features/ratings/providers/ratings_providers.dart';
import 'package:rentley_app/features/tenant/history/providers/tenant_history_providers.dart';

void main() {
  group('Formatters', () {
    test('formatBdt formats South Asian lakh and thousand grouping', () {
      expect(formatBdt(0), '৳ 0');
      expect(formatBdt(500), '৳ 500');
      expect(formatBdt(18000), '৳ 18,000');
      expect(formatBdt(115000), '৳ 1,15,000');
      expect(formatBdt(1250000), '৳ 12,50,000');
      expect(formatBdt(-25000), '-৳ 25,000');
    });

    test('safeInitials handles empty, 1-char, 1-word, and multi-word names', () {
      expect(safeInitials(''), 'U');
      expect(safeInitials('A'), 'A');
      expect(safeInitials('Kamrul'), 'KA');
      expect(safeInitials('Kamrul Hassan'), 'KH');
      expect(safeInitials('Engr. Chamena Begum'), 'EB');
    });
  });

  group('Validators', () {
    test('validateEmail, validatePassword, and validatePositiveBdt', () {
      expect(validateEmail('owner@rentley.app'), isNull);
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('invalid'), isNotNull);

      expect(validatePassword('Pass1234'), isNull);
      expect(validatePassword('short1'), isNotNull);
      expect(validatePassword('NoDigitsHere'), isNotNull);

      expect(validatePositiveBdt('25000'), isNull);
      expect(validatePositiveBdt('0'), isNotNull);
      expect(validatePositiveBdt('-100'), isNotNull);
      expect(validatePositiveBdt('abc'), isNotNull);
    });

    test('validateBdNid accepts 10, 13, and 17 digits only', () {
      expect(validateBdNid('1234567890'), isNull);
      expect(validateBdNid('1234567890123'), isNull);
      expect(validateBdNid('19922695847000182'), isNull);

      expect(validateBdNid(''), isNotNull);
      expect(validateBdNid('123456789'), isNotNull);
      expect(validateBdNid('12345678901'), isNotNull);
      expect(validateBdNid('1234567890123456'), isNotNull);
      expect(validateBdNid('123456789A'), isNotNull);
    });

    test('validateDistinctParties blocks same user as both Owner and Tenant', () {
      expect(
        validateDistinctParties(ownerId: 'uid-1', tenantId: 'UID-1'),
        isNotNull,
      );
      expect(
        validateDistinctParties(ownerId: 'uid-1', tenantId: 'uid-2'),
        isNull,
      );
    });
  });

  group('Shared Domain Models & Media Contract', () {
    test('AppUser supports dual roles without duplicate accounts', () {
      final user = AppUser(
        id: 'uid-1',
        fullName: 'Rafiqul Islam',
        email: 'rafiq@example.com',
        accountType: AccountType.propertyOwner,
        roles: const [AccountType.propertyOwner, AccountType.tenant],
        phone: '+8801700000000',
        avgRating: 4.9,
        ratingCount: 12,
        profileSetupComplete: true,
      );

      final json = user.toJson();
      final decoded = AppUser.fromJson(json);

      expect(decoded.accountType, AccountType.propertyOwner);
      expect(decoded.hasRole(AccountType.propertyOwner), isTrue);
      expect(decoded.hasRole(AccountType.tenant), isTrue);
      expect(decoded.avgRating, 4.9);
      expect(decoded.ratingCount, 12);

      final switched = decoded.copyWith(accountType: AccountType.tenant);
      expect(switched.accountType, AccountType.tenant);
      expect(switched.hasRole(AccountType.propertyOwner), isTrue);
    });

    test('PropertyModel serializes leaseLinkToken and status', () {
      final now = DateTime(2026, 12, 1);
      final prop = PropertyModel(
        id: 'prop-1',
        ownerId: 'owner-1',
        ownerName: 'Chamena Begum',
        title: 'Green View',
        unitLabel: 'Flat 4A',
        address: 'Road 11, Banani, Dhaka',
        area: 'Banani',
        bedrooms: 3,
        bathrooms: 3,
        sqft: 1650,
        monthlyRent: 45000,
        securityDeposit: 90000,
        leaseLinkToken: 'gv-4a-xyz',
        createdAt: now,
      );

      final decoded = PropertyModel.fromMap(prop.toMap());
      expect(decoded.id, 'prop-1');
      expect(decoded.leaseDeepLink, 'rentley://lease/gv-4a-xyz');
      expect(decoded.status, PropertyStatus.available);
      expect(decoded.monthlyRent, 45000);
    });

    test('RentalApplicationModel supports edit requests', () {
      final app = RentalApplicationModel(
        id: 'app-1',
        propertyId: 'prop-1',
        ownerId: 'owner-1',
        tenantId: 'tenant-1',
        tenantName: 'Kamrul Hassan',
        type: ApplicationType.editRequest,
        proposedMonthlyRent: 40000,
        editNote: 'Requesting 5k reduction',
        createdAt: DateTime(2026, 12, 2),
      );

      final decoded = RentalApplicationModel.fromMap(app.toMap());
      expect(decoded.type, ApplicationType.editRequest);
      expect(decoded.proposedMonthlyRent, 40000);
      expect(decoded.status, ApplicationStatus.pending);
    });

    test('RentalAgreementModel and PaymentModel round-trip', () {
      final agreement = RentalAgreementModel(
        id: 'agr-1',
        propertyId: 'prop-1',
        propertyTitle: 'Green View',
        ownerId: 'owner-1',
        ownerName: 'Chamena Begum',
        tenantId: 'tenant-1',
        tenantName: 'Kamrul Hassan',
        monthlyRent: 40000,
        securityDeposit: 80000,
        serviceCharge: 3000,
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2027, 11, 30),
        status: AgreementStatus.active,
        wasEditedFromRequest: true,
        createdAt: DateTime(2026, 12, 1),
      );
      final decodedAgr = RentalAgreementModel.fromMap(agreement.toMap());
      expect(decodedAgr.totalMonthlyDue, 43000);
      expect(decodedAgr.wasEditedFromRequest, isTrue);

      final payment = PaymentModel(
        id: 'pay-1',
        agreementId: 'agr-1',
        propertyId: 'prop-1',
        ownerId: 'owner-1',
        tenantId: 'tenant-1',
        billingMonth: '2026-12',
        amount: 43000,
        method: PaymentMethod.bkash,
        transactionRef: 'TXN998877',
        proofDocId: 'pay-1',
        submittedAt: DateTime(2026, 12, 2),
      );
      final decodedPay = PaymentModel.fromMap(payment.toMap());
      expect(decodedPay.method, PaymentMethod.bkash);
      expect(decodedPay.status, PaymentStatus.pending);
    });

    test('RatingModel enforces deterministic documentId', () {
      final rating = RatingModel(
        agreementId: 'agr-1',
        propertyId: 'prop-1',
        fromUid: 'tenant-1',
        toUid: 'owner-1',
        fromRole: AccountType.tenant,
        score: 5,
        facilityScore: 4,
        comment: 'Great owner',
        createdAt: DateTime(2026, 12, 2),
      );
      expect(rating.documentId, 'agr-1_tenant-1');
      final decoded = RatingModel.fromMap(rating.toMap());
      expect(decoded.facilityScore, 4);
    });

    test('AppNotificationModel round-trip', () {
      final notif = AppNotificationModel(
        id: 'notif-1',
        recipientUid: 'owner-1',
        type: NotificationType.editRequest,
        title: 'Lease Edit Requested',
        body: 'Tenant proposed ৳ 40,000/mo',
        targetRoute: '/owner/leases',
        entityId: 'app-1',
        createdAt: DateTime(2026, 12, 2),
      );

      final decoded = AppNotificationModel.fromMap(notif.toMap());
      expect(decoded.type, NotificationType.editRequest);
      expect(decoded.isRead, isFalse);
      expect(decoded.targetRoute, '/owner/leases');
    });

    test('RatingsNotifier blocks self-rating and duplicate ratings', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(ratingsListProvider.notifier);

      final selfRating = RatingModel(
        agreementId: 'agr-1',
        propertyId: 'prop-1',
        fromUid: 'uid-1',
        toUid: 'uid-1',
        fromRole: AccountType.tenant,
        score: 5,
        comment: 'Self review',
        createdAt: DateTime(2026, 12, 3),
      );
      expect(notifier.submitRating(selfRating), isNotNull);

      final validRating = RatingModel(
        agreementId: 'agr-1',
        propertyId: 'prop-1',
        fromUid: 'uid-1',
        toUid: 'uid-2',
        fromRole: AccountType.tenant,
        score: 5,
        comment: 'Great owner',
        createdAt: DateTime(2026, 12, 3),
      );
      expect(notifier.submitRating(validRating), isNull);
      expect(notifier.submitRating(validRating), isNotNull);
    });

    test('RequestedLeaseItem & TenantHistoryNotifier support multi-apply and cancel',
        () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [
          historyTenantIdProvider.overrideWithValue('tenant-demo-001'),
        ],
      );
      addTearDown(container.dispose);

      // Load initial history state first
      await container.read(tenantHistoryProvider.future);
      final notifier = container.read(tenantHistoryProvider.notifier);
      final req1 = RequestedLeaseItem(
        id: 'req-a',
        propertyId: 'prop-a',
        propertyTitle: 'Apt A',
        address: 'Banani',
        ownerId: 'owner-1',
        landlordName: 'Owner One',
        monthlyRent: 45000,
        requestedAtLabel: 'Today',
        status: LeaseRequestStatus.pending,
      );
      final req2 = RequestedLeaseItem(
        id: 'req-b',
        propertyId: 'prop-b',
        propertyTitle: 'Apt B',
        address: 'Gulshan',
        ownerId: 'owner-2',
        landlordName: 'Owner Two',
        monthlyRent: 60000,
        requestedAtLabel: 'Today',
        status: LeaseRequestStatus.negotiating,
      );

      expect(req1.canCancel, isTrue);
      expect(req2.canCancel, isTrue);

      await notifier.addRequestedLease(req1);
      await notifier.addRequestedLease(req2);

      var data = container.read(tenantHistoryProvider).value!;
      expect(data.requestedLeases.any((r) => r.id == 'req-a'), isTrue);
      expect(data.requestedLeases.any((r) => r.id == 'req-b'), isTrue);

      await notifier.cancelRequestedLease('req-a');
      data = container.read(tenantHistoryProvider).value!;
      final updatedA =
          data.requestedLeases.firstWhere((r) => r.id == 'req-a');
      final updatedB =
          data.requestedLeases.firstWhere((r) => r.id == 'req-b');
      expect(updatedA.status, LeaseRequestStatus.cancelled);
      expect(updatedA.canCancel, isFalse);
      expect(updatedB.status, LeaseRequestStatus.negotiating);
    });
  });
}
