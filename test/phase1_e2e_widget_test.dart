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
    await tester.pump();
    await tester.tap(finder);
  }

  testWidgets('1. Auth error stays on LoginScreen and shows SnackBar (no splash-trap)',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(const ProviderScope(child: RentleyApp()));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('I already have an account'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to Rentley'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'bad-email',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Sign in to Rentley'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets(
      '2. Demo Owner -> 5 Tabs -> Rate Tenant -> Dark Mode -> Switch to Tenant -> Tenant Profile -> Switch to Owner',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(const ProviderScope(child: RentleyApp()));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('I already have an account'));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('Property owner'));
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'demo@rentley.app',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter your password'),
      'Pass1234',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Owner Dashboard (Tab 0)
    expect(find.text('Owner Dashboard'), findsOneWidget);

    // Tab 2: Leases -> Rate Tenant (separate apartment: Green View Flat 2B / Samira Khan)
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Leases'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Green View Residency Flat 2B'), findsOneWidget);
    expect(find.textContaining('Samira Khan'), findsOneWidget);
    expect(find.text('Rate Tenant'), findsAtLeastNWidgets(1));
    await tapButton(tester, find.text('Rate Tenant').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Your Review'),
      'Samira always pays rent on time.',
    );
    await tapButton(tester, find.text('Submit Review'));
    await tester.pumpAndSettle();
    expect(find.text('Rated Samira Khan • 5/5'), findsOneWidget);

    // Tab 4: Owner Profile -> Dark Mode -> Switch to Tenant Mode
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Dark Mode'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Dark Mode'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );

    await tapButton(tester, find.text('Switch to Tenant Mode'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Demo Tenant Dashboard shows Monthly Rent Due (separate Skyline Terrace Apt 5C)
    expect(find.text('Monthly Rent Due'), findsOneWidget);

    // Tenant Profile -> Trust Score not blank, no 'Your Subtitle', Samira's rating does NOT leak here, Switch to Owner Mode works
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Your Subtitle'), findsNothing);
    expect(find.textContaining('Samira always pays rent on time.'), findsNothing);

    // Edit display name syncs cleanly across Profile
    await tapButton(tester, find.byTooltip('Edit Name'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Full Name'),
      'Kamrul H. Updated',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Kamrul H. Updated'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Switch to Owner Mode'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Switch to Owner Mode'), findsOneWidget);

    await tapButton(tester, find.text('Switch to Owner Mode'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Owner Dashboard'), findsOneWidget);
  });

  testWidgets('3. Clean Tenant sees clean empty state (no demo lease)',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(const ProviderScope(child: RentleyApp()));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('I already have an account'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'tenant@rentley.app',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter your password'),
      'Pass1234',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('No Active Rental Yet'), findsOneWidget);
    expect(find.text('Monthly Rent Due'), findsNothing);
    expect(find.textContaining('Welcome,'), findsOneWidget);
    expect(find.textContaining('Good Morning'), findsNothing);
    expect(find.textContaining('Good Afternoon'), findsNothing);
    expect(find.textContaining('Good Evening'), findsNothing);
  });

  testWidgets('4. Lease Review Request Negotiation accepts typed input and sends',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(const ProviderScope(child: RentleyApp()));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'demo@rentley.app',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter your password'),
      'Pass1234',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Browse -> Property Detail -> Review & Sign Lease
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Browse'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tapButton(tester, find.text('View Property & Apply').first);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tapButton(tester, find.text('Apply with Verified NID'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Legal Escrow Guarantee'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Request Negotiation'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Request Negotiation'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Proposed Monthly Rent (BDT, optional)'),
      '70000',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Your Desired Changes'),
      'Please reduce monthly rent by 5k',
    );
    await tapButton(tester, find.text('Send Request'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tester.scrollUntilVisible(
      find.text('Negotiation request sent'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Negotiation request sent'), findsOneWidget);
    expect(find.textContaining('Please reduce monthly rent by 5k'), findsOneWidget);
  });

  testWidgets(
      '5. New registration -> Upload Nid scan shows locked NID number (not editable) and saves to clean Tenant Dashboard',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(const ProviderScope(child: RentleyApp()));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('Get started'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'e.g. Aladin Hossain'),
      'Rafiqul Islam',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'newuser@rentley.app',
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

    // Trigger simulated front scan
    await tapButton(tester, find.text('Upload from Gallery'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Scanned NID number is visible and locked (not editable)
    expect(find.text('19922695847000182'), findsOneWidget);
    expect(find.text('OCR Locked (17 digits)'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsAtLeastNWidgets(1));

    // Tapping the NID number does NOT open an edit dialog
    await tester.ensureVisible(find.text('19922695847000182'));
    await tester.tap(find.text('19922695847000182'));
    await tester.pumpAndSettle();
    expect(find.text('Edit NID Number'), findsNothing);

    // Full Name can still be reviewed/edited
    await tapButton(tester, find.text('KAMRUL HASSAN'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Full Name'), findsOneWidget);
    await tapButton(tester, find.text('Cancel'));
    await tester.pumpAndSettle();

    // Two-step NID gate: Save & Link appears ONLY after Back Side is scanned
    expect(find.text('Save & Link to Tenant Profile'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Scan Back Side'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Scan Back Side'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    // Wait past SnackBar banner so Save & Link is completely unobstructed
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Present Address (from NID Back)'), findsOneWidget);
    expect(find.text('House 22, Road 11, Banani, Dhaka 1213'), findsOneWidget);

    // Save & Link appears after both sides are scanned -> routes to clean Tenant Dashboard
    await tester.scrollUntilVisible(
      find.text('Save & Link to Tenant Profile'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Save & Link to Tenant Profile'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('No Active Rental Yet'), findsOneWidget);
    expect(find.textContaining('Welcome,'), findsOneWidget);

    // Quick Action 'NID' opens My Verified NID where tenant sees own NID details & can edit Name/Address
    await tapButton(tester, find.text('NID'));
    await tester.pumpAndSettle();
    expect(find.text('My Verified NID'), findsOneWidget);
    expect(find.text('19922695847000182'), findsOneWidget);
    expect(find.text('Present Address (from NID Back)'), findsOneWidget);
  });

  testWidgets(
      '6. Connected Demo Tenant: Welcome greeting, Notifications, Connected Owner NID visible + Review, History 3rd panel Requested Lease + Cancel',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(const ProviderScope(child: RentleyApp()));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'demo@rentley.app',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter your password'),
      'Pass1234',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Greeting check: Welcome, <Name> (never Good Morning/Afternoon/Evening)
    expect(find.textContaining('Welcome,'), findsOneWidget);
    expect(find.textContaining('Good Morning'), findsNothing);
    expect(find.textContaining('Good Afternoon'), findsNothing);
    expect(find.textContaining('Good Evening'), findsNothing);

    // Notifications bell button works
    await tapButton(tester, find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // Open connected Owner Profile from Dashboard -> masked NID IS visible
    await tapButton(tester, find.byTooltip('View Owner Profile'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Owner Profile'), findsOneWidget);
    expect(find.text('NID Verified ✓ • 1963•••••••0179'), findsOneWidget);
    expect(find.text('NID Verified ✓ • Visible after lease'), findsNothing);

    // Rate Owner & Facilities works
    await tapButton(tester, find.text('Write a Review & Rate Owner'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Your Review'),
      'Great landlord and well-maintained building.',
    );
    await tapButton(tester, find.text('Submit Review'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Great landlord and well-maintained building.'),
      findsOneWidget,
    );

    // Navigate to History -> verify 3 tabs including Requested Lease -> cancel one request
    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('History'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Agreements'), findsOneWidget);
    expect(find.text('Payments'), findsAtLeastNWidgets(1));
    expect(find.text('Requested Lease'), findsOneWidget);

    await tapButton(tester, find.text('Requested Lease'));
    await tester.pumpAndSettle();

    expect(find.textContaining('One Active Lease Rule'), findsOneWidget);
    expect(find.text('Lakeview Heights • Apt 4A'), findsOneWidget);
    expect(find.text('Gulshan Residence • Flat 3B'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Counter-Offer'), findsOneWidget);
    expect(find.textContaining('Move-in: May 2027'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Negotiation Thread'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('Phone hidden until approval'),
      findsAtLeastNWidgets(1),
    );

    // One Active Lease Rule gate: accepting counter-offer without vacate notice is blocked
    await tester.scrollUntilVisible(
      find.text('Accept Counter-Offer'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Accept Counter-Offer'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('One Active Lease Rule'),
      ),
      findsOneWidget,
    );
    await tapButton(tester, find.text('OK'));
    await tester.pumpAndSettle();

    // Submit 2-month Notice to Vacate on Agreements tab
    await tester.scrollUntilVisible(
      find.text('Agreements'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Agreements'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Submit Notice to Vacate'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Submit Notice to Vacate'));
    await tester.pumpAndSettle();
    await tapButton(tester, find.text('Submit Notice'));
    await tester.pumpAndSettle();
    expect(find.text('2-Month Vacate Notice Submitted ✓'), findsOneWidget);

    // Return to Requested Lease -> Accept Counter-Offer now succeeds
    await tester.scrollUntilVisible(
      find.text('Requested Lease'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Requested Lease'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Accept Counter-Offer'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Accept Counter-Offer'));
    await tester.pumpAndSettle();
    expect(find.text('Approved'), findsOneWidget);

    // Approve flow works cleanly too: tap Reply / Negotiate before cancelling
    await tester.scrollUntilVisible(
      find.text('Reply / Negotiate').first,
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Reply / Negotiate').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Message to Owner'),
      'Can we schedule a handover visit this Friday?',
    );
    await tapButton(tester, find.text('Send Reply'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Can we schedule a handover visit this Friday?'),
      findsAtLeastNWidgets(1),
    );

    // Cancel first request
    await tester.scrollUntilVisible(
      find.text('Cancel Request'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Cancel Request').first);
    await tester.pumpAndSettle();
    expect(find.text('Cancel Lease Request?'), findsOneWidget);
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel Request'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lease request cancelled.'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
  });

  testWidgets(
      '7. Clean Tenant: Unconnected Owner NID is hidden, and Negotiation request appears in Requested Lease & can be cancelled',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(const ProviderScope(child: RentleyApp()));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'clean.tenant@rentley.app',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter your password'),
      'Pass1234',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Browse -> search Engr. Rafiqul Islam by NID -> open Owner Profile -> NID must be hidden because not connected
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Browse'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tester.enterText(
      find.byType(TextField).first,
      '19635581234000179',
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tapButton(tester, find.text('Engr. Rafiqul Islam'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('NID Verified ✓ • Visible after lease'), findsOneWidget);
    expect(find.text('NID Verified ✓ • 1963•••••••0179'), findsNothing);

    // Go back -> clear search -> open Property Detail -> Lease Review -> Request Negotiation
    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tapButton(tester, find.byIcon(Icons.clear));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tapButton(tester, find.text('View Property & Apply').first);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tapButton(tester, find.text('Apply with Verified NID'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Clickable Owner Profile & Reviews directly on Lease Review
    expect(find.text('View Owner Profile, Address & Reviews'), findsOneWidget);
    await tapButton(tester, find.text('View Owner Profile, Address & Reviews'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Owner Profile'), findsOneWidget);
    expect(find.text('NID Verified ✓ • Visible after lease'), findsOneWidget);
    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Request Negotiation'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(tester, find.text('Request Negotiation'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Your Desired Changes'),
      'Need 5th of month rent due date',
    );
    await tapButton(tester, find.text('Send Request'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Return to Browse and also apply to a second property (multi-lease request allowed without restriction)
    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('view_property_prop-002')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(
      tester,
      find.byKey(const ValueKey('view_property_prop-002')),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.textContaining('Greenwood Heights'), findsAtLeastNWidgets(1));
    await tapButton(tester, find.text('Apply with Verified NID'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.textContaining('Greenwood Heights'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, 'Apply with Verified NID'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(
      tester,
      find.widgetWithText(FilledButton, 'Apply with Verified NID'),
    );
    await tester.pumpAndSettle();
    await tapButton(tester, find.text('Submit Application'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('Submit Application'), findsNothing);
    expect(find.textContaining('READY TO APPLY'), findsNothing);
    await tester.scrollUntilVisible(
      find.textContaining('SENT TO LANDLORD'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('SENT TO LANDLORD'), findsOneWidget);

    // Go back to Browse -> Home -> Notifications -> tap notification -> opens History on Requested Lease directly
    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Home'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tapButton(tester, find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Application Sent with Verified NID'), findsOneWidget);
    expect(find.text('Negotiation Request Sent'), findsOneWidget);

    await tapButton(tester, find.text('Application Sent with Verified NID'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.textContaining('Greenwood Heights'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('Need 5th of month rent due date'),
      findsOneWidget,
    );
    await tapButton(tester, find.text('Cancel Request').first);
    await tester.pumpAndSettle();
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel Request'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cancelled'), findsOneWidget);
  });

  testWidgets(
      '8. Tenant Phone Sharing on Lease Apply prompts for missing phone, validates, and saves to Profile',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    await tester.pumpWidget(const ProviderScope(child: RentleyApp()));
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'phone.tenant@rentley.app',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter your password'),
      'Pass1234',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Browse'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tapButton(tester, find.text('View Property & Apply').first);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    await tapButton(tester, find.text('Apply with Verified NID'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, 'Apply with Verified NID'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(
      tester,
      find.widgetWithText(FilledButton, 'Apply with Verified NID'),
    );
    await tester.pumpAndSettle();

    // Ticking Share my phone number reveals the required phone input field
    await tapButton(
      tester,
      find.text('Share my phone number before approval (optional)'),
    );
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(TextField, 'Your Phone Number'),
      findsOneWidget,
    );

    // Submitting with empty phone blocks and shows validation error
    await tapButton(tester, find.text('Submit Application'));
    await tester.pumpAndSettle();
    expect(find.text('Phone number is required.'), findsOneWidget);

    // Entering valid BD phone submits cleanly and persists to Profile
    await tester.enterText(
      find.widgetWithText(TextField, 'Your Phone Number'),
      '01712345678',
    );
    await tapButton(tester, find.text('Submit Application'));
    await tester.pumpAndSettle(const Duration(seconds: 3));

    await tapButton(tester, find.byIcon(Icons.arrow_back));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('01712345678'), findsOneWidget);
  });
}
