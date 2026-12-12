import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentley_app/core/models/agreement_model.dart';
import 'package:rentley_app/core/models/payment_model.dart';
import 'package:rentley_app/core/models/property_model.dart';
import 'package:rentley_app/core/services/biometric_service.dart';
import 'package:rentley_app/core/services/nid_ocr_service.dart';
import 'package:rentley_app/features/owner/dashboard/providers/owner_finance_calculator.dart';
import 'package:rentley_app/features/owner/presentation/owner_placeholder_screens.dart';
import 'package:rentley_app/features/tenant/nid_verification/presentation/upload_nid_screen.dart';

void main() {
  group('OwnerFinanceCalculator', () {
    test('handles empty portfolio safely without division by zero', () {
      final summary = OwnerFinanceCalculator.compute(
        properties: const [],
        agreements: const [],
        payments: const [],
        now: DateTime(2026, 12, 10),
      );
      expect(summary.activePropertiesCount, 0);
      expect(summary.occupiedUnitsCount, 0);
      expect(summary.vacantUnitsCount, 0);
      expect(summary.expectedMonthlyIncome, 0);
      expect(summary.collectedMonthlyIncome, 0);
      expect(summary.pendingAmount, 0);
      expect(summary.overdueCount, 0);
      expect(summary.collectionRatio, 0.0);
    });

    test('future-starting agreement is not marked overdue', () {
      final now = DateTime(2026, 12, 10);
      final summary = OwnerFinanceCalculator.compute(
        properties: const [],
        agreements: [
          RentalAgreementModel(
            id: 'a-future',
            propertyId: 'p1',
            propertyTitle: 'Future Flat',
            ownerId: 'o1',
            ownerName: 'Owner',
            tenantId: 't1',
            tenantName: 'Tenant',
            monthlyRent: 25000,
            securityDeposit: 50000,
            rentDueDay: 5,
            startDate: DateTime(2027, 1, 1),
            endDate: DateTime(2027, 12, 31),
            status: AgreementStatus.active,
            createdAt: now,
          ),
        ],
        payments: const [],
        now: now,
      );
      expect(summary.overdueCount, 0);
      expect(summary.expectedMonthlyIncome, 25000);
    });

    test('computes real income, counts confirmed month once, and detects overdue', () {
      final now = DateTime(2026, 12, 10);

      final properties = [
        PropertyModel(
          id: 'p1',
          ownerId: 'o1',
          ownerName: 'Owner',
          title: 'Prop 1',
          unitLabel: '2A',
          address: 'Dhanmondi',
          area: 'Dhanmondi',
          bedrooms: 3,
          bathrooms: 2,
          sqft: 1400,
          monthlyRent: 35000,
          securityDeposit: 70000,
          status: PropertyStatus.occupied,
          activeAgreementId: 'a1',
          leaseLinkToken: 'tok-1',
          createdAt: now,
        ),
        PropertyModel(
          id: 'p2',
          ownerId: 'o1',
          ownerName: 'Owner',
          title: 'Prop 2',
          unitLabel: '3B',
          address: 'Banani',
          area: 'Banani',
          bedrooms: 2,
          bathrooms: 2,
          sqft: 1200,
          monthlyRent: 28000,
          securityDeposit: 56000,
          status: PropertyStatus.occupied,
          activeAgreementId: 'a2',
          leaseLinkToken: 'tok-2',
          createdAt: now,
        ),
        PropertyModel(
          id: 'p3',
          ownerId: 'o1',
          ownerName: 'Owner',
          title: 'Prop 3',
          unitLabel: '4C',
          address: 'Gulshan',
          area: 'Gulshan',
          bedrooms: 3,
          bathrooms: 3,
          sqft: 1600,
          monthlyRent: 45000,
          securityDeposit: 90000,
          status: PropertyStatus.available,
          leaseLinkToken: 'tok-3',
          createdAt: now,
        ),
        PropertyModel(
          id: 'p4',
          ownerId: 'o1',
          ownerName: 'Owner',
          title: 'Archived',
          unitLabel: '1A',
          address: 'Uttara',
          area: 'Uttara',
          bedrooms: 2,
          bathrooms: 1,
          sqft: 900,
          monthlyRent: 18000,
          securityDeposit: 36000,
          status: PropertyStatus.archived,
          leaseLinkToken: 'tok-4',
          createdAt: now,
        ),
      ];

      final agreements = [
        RentalAgreementModel(
          id: 'a1',
          propertyId: 'p1',
          propertyTitle: 'Prop 1',
          ownerId: 'o1',
          ownerName: 'Owner',
          tenantId: 't1',
          tenantName: 'Tenant 1',
          monthlyRent: 35000,
          serviceCharge: 3000,
          securityDeposit: 70000,
          rentDueDay: 5,
          startDate: DateTime(2026, 11, 1),
          endDate: DateTime(2027, 10, 31),
          status: AgreementStatus.active,
          createdAt: now,
        ),
        RentalAgreementModel(
          id: 'a2',
          propertyId: 'p2',
          propertyTitle: 'Prop 2',
          ownerId: 'o1',
          ownerName: 'Owner',
          tenantId: 't2',
          tenantName: 'Tenant 2',
          monthlyRent: 28000,
          serviceCharge: 2000,
          securityDeposit: 56000,
          rentDueDay: 5, // Overdue since now.day (10) > 5 and unpaid
          startDate: DateTime(2026, 11, 1),
          endDate: DateTime(2027, 10, 31),
          status: AgreementStatus.active,
          createdAt: now,
        ),
      ];

      final payments = [
        PaymentModel(
          id: 'pay1',
          agreementId: 'a1',
          propertyId: 'p1',
          ownerId: 'o1',
          tenantId: 't1',
          billingMonth: '2026-12',
          amount: 38000,
          method: PaymentMethod.bkash,
          status: PaymentStatus.confirmed,
          submittedAt: now,
        ),
        // Duplicate confirmed record for same agreement & month must NOT double count
        PaymentModel(
          id: 'pay1-dup',
          agreementId: 'a1',
          propertyId: 'p1',
          ownerId: 'o1',
          tenantId: 't1',
          billingMonth: '2026-12',
          amount: 38000,
          method: PaymentMethod.bkash,
          status: PaymentStatus.confirmed,
          submittedAt: now,
        ),
        // Pending payment for a2
        PaymentModel(
          id: 'pay2',
          agreementId: 'a2',
          propertyId: 'p2',
          ownerId: 'o1',
          tenantId: 't2',
          billingMonth: '2026-12',
          amount: 30000,
          method: PaymentMethod.bank,
          status: PaymentStatus.pending,
          submittedAt: now,
        ),
        // Rejected payment must be excluded from collected & pending
        PaymentModel(
          id: 'pay2-rej',
          agreementId: 'a2',
          propertyId: 'p2',
          ownerId: 'o1',
          tenantId: 't2',
          billingMonth: '2026-12',
          amount: 30000,
          method: PaymentMethod.cash,
          status: PaymentStatus.rejected,
          rejectionReason: 'Unclear slip',
          submittedAt: now,
        ),
      ];

      final summary = OwnerFinanceCalculator.compute(
        properties: properties,
        agreements: agreements,
        payments: payments,
        now: now,
      );

      expect(summary.activePropertiesCount, 3);
      expect(summary.occupiedUnitsCount, 2);
      expect(summary.vacantUnitsCount, 1);
      expect(summary.activeAgreementsCount, 2);
      expect(summary.expectedMonthlyIncome, 68000);
      expect(summary.collectedMonthlyIncome, 38000);
      expect(summary.pendingAmount, 30000);
      expect(summary.pendingCount, 1);
      expect(summary.overdueCount, 1);
      expect(summary.collectionRatio, closeTo(38000 / 68000, 0.0001));
    });
  });

  group('Bangladesh NID OCR Parser', () {
    test('extracts 10-digit Smart NID with spaces, name, father, and DOB', () {
      const sample = '''
      Government of the People's Republic of Bangladesh
      National ID Card
      Name: KAMRUL HASSAN
      Father: Mahbubul Hassan
      Date of Birth: 14 Oct 1992
      ID NO: 552 341 9876
      ''';
      final parsed = parseBdNidFromOcrText(sample);
      expect(parsed.nidNumber, '5523419876');
      expect(parsed.fullName, 'KAMRUL HASSAN');
      expect(parsed.fatherName, 'Mahbubul Hassan');
      expect(parsed.dateOfBirth, DateTime(1992, 10, 14));
    });

    test('extracts multi-line Name/Father and 17-digit / 13-digit NIDs', () {
      const multiline = '''
      Name
      SAMIRA KHAN
      Father
      ABUL KALAM
      ID: 1992 2695 8470 00182
      10/05/1992
      ''';
      final p17 = parseBdNidFromOcrText(multiline);
      expect(p17.nidNumber, '19922695847000182');
      expect(p17.fullName, 'SAMIRA KHAN');
      expect(p17.fatherName, 'ABUL KALAM');
      expect(p17.dateOfBirth, DateTime(1992, 5, 10));

      final p13 = parseBdNidFromOcrText('NID 2695847000182');
      expect(p13.nidNumber, '2695847000182');

      final empty = parseBdNidFromOcrText('unreadable blur');
      expect(empty.nidNumber, isNull);
      expect(empty.fullName, isNull);
    });
  });

  group('Biometric & Phase 2 UI Widget Checks', () {
    test('BiometricOutcome captures outcome fields cleanly', () {
      const outcome = BiometricOutcome(
        authenticated: true,
        method: 'biometric',
      );
      expect(outcome.authenticated, isTrue);
      expect(outcome.method, 'biometric');
      expect(outcome.message, isNull);
    });

    testWidgets('UploadNidScreen shows OCR disclaimer and manual entry fields',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: UploadNidScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('not official government NID verification'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Enter NID Details Manually'));
      await tester.tap(find.text('Enter NID Details Manually'));
      await tester.pumpAndSettle();

      expect(find.text('Review NID Details'), findsOneWidget);
      expect(find.text('Tap to enter NID number'), findsOneWidget);
      expect(find.text('Tap to enter full name'), findsOneWidget);
    });

    testWidgets('NotificationsPlaceholderScreen shows clean empty state',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: NotificationsPlaceholderScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(
        find.textContaining('No notifications yet.'),
        findsOneWidget,
      );
    });
  });
}
