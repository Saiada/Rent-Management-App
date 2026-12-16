import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentley_app/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  void usePhoneViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  Future<void> tapButton(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
  }

  Future<void> signInOwner(
    WidgetTester tester, {
    required String email,
  }) async {
    await tester.pumpWidget(const ProviderScope(child: RentleyApp()));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('I already have an account'));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('Property owner'));
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      email,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter your password'),
      'Pass1234',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
  }

  testWidgets(
      '1. Demo Owner Dashboard metrics, View all Pending Actions, Quick Actions (Tenant NID Search + Reminders)',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await signInOwner(tester, email: 'demo@rentley.app');

    expect(find.text('Owner Dashboard'), findsOneWidget);
    expect(find.textContaining('Welcome,'), findsOneWidget);
    expect(find.text('৳ 45,000'), findsOneWidget);
    expect(find.textContaining('৳ 1,25,500'), findsOneWidget);
    expect(find.text('36% collected'), findsOneWidget);

    // Quick Action -> Tenant NID Search
    await tapButton(tester, find.text('Tenant NID'));
    await tester.pumpAndSettle();
    expect(find.text('Search Tenant by NID'), findsOneWidget);

    // Invalid NID shows validation error
    await tester.enterText(find.byType(TextField).first, '12345');
    await tapButton(tester, find.text('Lookup Verified Tenant'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid 10, 13, or 17 digit Bangladesh NID number.'),
      findsOneWidget,
    );

    // Valid demo NID returns verified tenant trust profile + completed leases + reviews
    await tapButton(tester, find.text('Demo: 19922695847000182'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Kamrul Hassan'), findsOneWidget);
    expect(find.text('Trust Score 98/100'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Completed Leases (2)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Road 14, Dhanmondi, Dhaka'), findsOneWidget);
    expect(find.textContaining('Owner: Dr. M. Karim'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Past Owner Reviews (2)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Past Owner Reviews (2)'), findsOneWidget);

    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // Quick Action -> Reminders -> Toggle + Add Reminder
    await tapButton(tester, find.text('Reminders'));
    await tester.pumpAndSettle();
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('Collect December Rent'), findsOneWidget);

    await tapButton(tester, find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('Date: '), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Reminder Title'),
      'Renew Insurance',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Renew Insurance'), findsOneWidget);

    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // Reminder is also saved into App Notifications
    await tapButton(tester, find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Reminder: Renew Insurance'), findsOneWidget);
    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // View all -> Pending Actions
    await tester.scrollUntilVisible(
      find.text('View all'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('View all'));
    await tester.pumpAndSettle();
    expect(find.text('Needs Your Attention'), findsOneWidget);
    expect(find.text('Action required'), findsOneWidget);
  });

  testWidgets(
      '2. Demo Owner My Properties filter, Share Lease Link, and Add Property creates live property + token',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await signInOwner(tester, email: 'demo@rentley.app');

    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Properties'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('My Properties'), findsOneWidget);
    expect(find.textContaining('Green View Residency'), findsOneWidget);
    expect(find.textContaining('Palm Residency'), findsOneWidget);

    // Vacant filter shows Share Lease Link
    await tapButton(tester, find.text('Vacant (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Share Lease Link'), findsOneWidget);

    await tapButton(tester, find.text('Share Lease Link'));
    await tester.pumpAndSettle();
    expect(find.textContaining('rentley://lease/palm-1c-demo'), findsOneWidget);
    await tapButton(tester, find.text('Close'));
    await tester.pumpAndSettle();

    // Add Property form
    await tapButton(tester, find.byTooltip('Add Property'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Building / Property Name'),
      'Emerald Park',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Unit / Flat'),
      'Flat 4D',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Area'),
      'Banani',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Street Address'),
      'Road 15, Banani, Dhaka',
    );

    await tester.scrollUntilVisible(
      find.widgetWithText(TextFormField, 'Monthly Rent (BDT)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monthly Rent (BDT)'),
      '42000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Security Deposit (BDT)'),
      '84000',
    );

    await tester.scrollUntilVisible(
      find.text('Save Property & Generate Lease Link'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tapButton(tester, find.text('Save Property & Generate Lease Link'));
    await tester.pumpAndSettle();

    expect(find.text('Property Added & Link Ready'), findsOneWidget);
    expect(find.textContaining('rentley://lease/emerald-park-'), findsOneWidget);
    await tapButton(tester, find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Emerald Park • Flat 4D'), findsOneWidget);

    // Verify new property auto-generated an editable template under Leases -> Templates
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Leases'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tapButton(tester, find.text('Templates (3)'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Emerald Park Flat 4D'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Emerald Park Flat 4D'), findsOneWidget);
    expect(find.text('Edit Template'), findsNWidgets(2));
  });

  testWidgets(
      '3. Demo Owner Leases 3 tabs (Active, Requests approve/counter, Templates edit) & Payment Verification confirm/reject',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await signInOwner(tester, email: 'demo@rentley.app');

    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Leases'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Active tab shows connected tenant NID & View Full Lease opens full deed screen
    expect(find.textContaining('Green View Residency Flat 2B'), findsOneWidget);
    expect(find.textContaining('1994•••••••0311'), findsOneWidget);

    await tapButton(tester, find.text('View Full Lease').first);
    await tester.pumpAndSettle();
    expect(find.text('Full Lease Agreement'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('RESIDENTIAL TENANCY AGREEMENT DEED'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('RESIDENTIAL TENANCY AGREEMENT DEED'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('3. Security Deposit Protocol'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('1. Premises & Permitted Use'), findsOneWidget);
    expect(find.text('3. Security Deposit Protocol'), findsOneWidget);
    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // Templates tab: active lease template (Flat 2B) is locked; vacant template (Flat 1C) edits ALL fields
    await tapButton(tester, find.text('Templates (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Active Lease — Locked'), findsOneWidget);
    expect(find.text('Edit Template'), findsOneWidget);

    await tapButton(tester, find.text('Edit Template'));
    await tester.pumpAndSettle();
    expect(find.text('Service Charge (BDT)'), findsOneWidget);
    expect(find.text('Lease Duration'), findsOneWidget);
    expect(find.text('Notice Period'), findsOneWidget);
    expect(find.text('Preferred Payment Method'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Default Monthly Rent (BDT)'),
      '32000',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Service Charge (BDT)'),
      '3000',
    );
    await tapButton(tester, find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Lease template updated.'), findsOneWidget);
    expect(find.textContaining('Service: ৳ 3,000'), findsOneWidget);

    // Verify template edit synced to vacant Palm Residency property in Properties tab
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Properties'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.scrollUntilVisible(
      find.textContaining('32,000'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('32,000'), findsAtLeastNWidgets(1));
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Leases'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Switch to Requests (Applications) tab -> check clickable Tenant Profile & One Active Lease Rule
    await tester.scrollUntilVisible(
      find.text('Requests (2)'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Requests (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Farhan Ahmed • Financial Analyst • ★ 4.9'), findsOneWidget);
    expect(find.textContaining('Move-in: February 2027'), findsOneWidget);
    expect(find.textContaining('Vacate Notice Submitted'), findsOneWidget);
    expect(
      find.text('Phone: Hidden until lease approval (use Counter-Offer to message)'),
      findsOneWidget,
    );
    expect(find.textContaining('Communication Thread'), findsAtLeastNWidgets(1));

    // Clickable Tenant Profile directly from request without typing NID
    await tapButton(tester, find.text('View Tenant Profile').first);
    await tester.pumpAndSettle();
    expect(find.text('Tenant Trust Profile'), findsOneWidget);
    expect(find.text('Farhan Ahmed'), findsOneWidget);
    expect(find.textContaining('1995•••••••0123'), findsOneWidget);
    expect(find.textContaining('Trust Score 95/100'), findsOneWidget);
    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // Safeguard: Tania Sultana has an active lease without vacate notice -> block immediate approval
    await tester.scrollUntilVisible(
      find.text('Tania Sultana • Banker • ★ 4.8'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('No Vacate Notice'), findsOneWidget);
    expect(find.text('Phone: +8801611223344'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Approve').last,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Approve').last);
    await tester.pumpAndSettle();
    expect(find.text('Tenant Has Another Active Lease'), findsOneWidget);
    await tapButton(tester, find.text('Understood'));
    await tester.pumpAndSettle();

    // Approve Farhan Ahmed (vacate notice submitted -> locks Flat 1C template too)
    await tester.scrollUntilVisible(
      find.text('Farhan Ahmed • Financial Analyst • ★ 4.9'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Approve').first);
    await tester.pumpAndSettle();
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Approve'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Phone: +8801911223344'), findsOneWidget);

    // Payments Verification -> View Uploaded Proof preview + Confirm first pending payment
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Payments'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('Payment Verification'), findsOneWidget);
    expect(find.text('Pending (2)'), findsOneWidget);

    await tapButton(tester, find.text('View Uploaded Proof • TXN8A9201'));
    await tester.pumpAndSettle();
    expect(find.text('Uploaded Payment Proof'), findsOneWidget);
    expect(find.text('bKash payment screenshot'), findsAtLeastNWidgets(1));
    await tapButton(tester, find.text('Close'));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('Confirm').first);
    await tester.pumpAndSettle();
    await tapButton(tester, find.text('Confirm Payment'));
    await tester.pumpAndSettle();

    expect(find.text('Payment confirmed successfully.'), findsOneWidget);
    expect(find.text('Confirmed (2)'), findsOneWidget);
  });

  testWidgets(
      '4. Clean New Owner sees clean empty states across Dashboard, Properties, Leases, and Payments',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await signInOwner(tester, email: 'fresh.owner@rentley.app');

    expect(find.text('Owner Dashboard'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ready to list your first apartment'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ready to list your first apartment'), findsOneWidget);
    expect(find.text('Add First Property'), findsOneWidget);

    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Properties'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.textContaining('You have not listed any properties yet'), findsOneWidget);

    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Leases'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.textContaining('No active leases yet'), findsOneWidget);

    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Payments'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('No payments in this status.'), findsOneWidget);
  });

  testWidgets(
      '5. Demo Owner Profile displays Owner Reputation hero card & Tenant Endorsements + See All sheet',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await signInOwner(tester, email: 'demo@rentley.app');

    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('OWNER REPUTATION'), findsOneWidget);
    expect(find.text('Tenant Endorsements'), findsOneWidget);
    expect(find.text('Samira Khan'), findsOneWidget);
    expect(find.text('Sadia Islam'), findsOneWidget);

    await tapButton(tester, find.text('See All'));
    await tester.pumpAndSettle();
    expect(find.text('All Tenant Endorsements (2)'), findsOneWidget);
  });

  testWidgets(
      '6. Owner Account Profile supports Show/Hide own NID toggle and reveals full NID',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(const ProviderScope(child: RentleyApp()));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('Get started'));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('Property owner'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'e.g. Aladin Hossain'),
      'Tariq Owner',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'tariq.owner.nid@rentley.app',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'At least 8 characters'),
      'Pass1234',
    );
    await tapButton(
      tester,
      find.widgetWithText(FilledButton, 'Create account'),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Upload Nid'), findsOneWidget);
    await tapButton(tester, find.text('Upload from Gallery'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Scan Back Side'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Scan Back Side'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Save & Link to Owner Profile'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Save & Link to Owner Profile'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('NID Verified ✓ • 1992•••••••0182'), findsOneWidget);
    expect(find.text('Show'), findsOneWidget);
    expect(find.textContaining('19922695847000182'), findsNothing);

    await tapButton(tester, find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('NID Verified ✓ • 19922695847000182'), findsOneWidget);
    expect(find.text('Hide'), findsOneWidget);

    await tapButton(tester, find.text('Hide'));
    await tester.pumpAndSettle();
    expect(find.text('NID Verified ✓ • 1992•••••••0182'), findsOneWidget);
    expect(find.textContaining('19922695847000182'), findsNothing);
  });
}
