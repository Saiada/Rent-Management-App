import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentley_app/core/models/auth_models.dart';
import 'package:rentley_app/core/models/browse_properties_models.dart';
import 'package:rentley_app/core/models/owner_workspace_models.dart';
import 'package:rentley_app/core/routing/app_router.dart';
import 'package:rentley_app/core/services/property_firestore_mapper.dart';
import 'package:rentley_app/core/services/storage_service.dart';
import 'package:rentley_app/features/auth/providers/auth_providers.dart';
import 'package:rentley_app/features/owner/properties/providers/owner_properties_providers.dart';
import 'package:rentley_app/features/tenant/browse_properties/providers/browse_providers.dart';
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

  test('FirestoreBlobStorageService.validateBytes & collection names enforce Spark limits',
      () {
    expect(RentleyMediaCollection.propertyPhotos.collectionName, 'property_photos');
    expect(RentleyMediaCollection.nidDocuments.collectionName, 'nid_documents');
    expect(RentleyMediaCollection.paymentProofs.collectionName, 'payment_proofs');
    expect(RentleyMediaCollection.userAvatars.collectionName, 'user_avatars');

    expect(FirestoreBlobStorageService.validateBytes(Uint8List(0)), isNotNull);
    expect(
      FirestoreBlobStorageService.validateBytes(Uint8List(1024)),
      isNull,
    );
    expect(
      FirestoreBlobStorageService.validateBytes(
        Uint8List(kMaxFirestoreBlobBytes),
      ),
      isNull,
    );
    expect(
      FirestoreBlobStorageService.validateBytes(
        Uint8List(kMaxFirestoreBlobBytes + 1),
      ),
      isNotNull,
    );
  });

  test(
      'Canonical Property & Lease Template Firestore mappers keep Owner & Tenant synced',
      () {
    const property = OwnerPropertyItem(
      id: 'prop-sync-1',
      title: 'Banani Heights',
      unitLabel: 'Flat 4C',
      address: 'Road 11, Banani, Dhaka',
      area: 'Banani',
      bedrooms: 3,
      bathrooms: 3,
      balconies: 2,
      sqft: 1850,
      monthlyRent: 48000,
      securityDeposit: 96000,
      serviceCharge: 4000,
      amenities: ['Generator Backup', 'Lift / Elevator'],
      minLeaseDuration: '12 Months',
      noticePeriod: '2 Months',
      tenantPreference: 'Family',
      houseRules: 'No commercial use.',
      occupied: false,
      leaseLinkToken: 'banani-4c-sync',
    );
    const editedTemplate = OwnerLeaseTemplate(
      id: 'tpl-prop-sync-1',
      propertyId: 'prop-sync-1',
      propertyTitle: 'Banani Heights Flat 4C',
      propertyAddress: 'Road 11, Banani, Dhaka',
      monthlyRent: 50000,
      securityDeposit: 100000,
      serviceCharge: 4500,
      leaseDurationMonths: 2,
      noticeDays: 15,
      paymentMethod: 'Bank Transfer Only',
      paymentWindow: '1st to 10th',
      tenantPreference: 'Students',
      houseRules: 'Quiet hours after 11 PM.',
      tenantPaysUtilities: true,
      renewalByMutualAgreement: true,
    );

    final firestoreMap = propertyToFirestoreMap(
      property: property,
      ownerId: 'uid-owner-55',
      ownerName: 'Rafiun Islam',
      ownerEmail: 'rafiun7@gmail.com',
      ownerPhone: '01712345678',
      ownerRating: 4.9,
      ownerRatingCount: 7,
      template: editedTemplate,
    );

    final parsedProp = propertyFromFirestoreMap('prop-sync-1', firestoreMap);
    expect(parsedProp.monthlyRent, 50000);
    expect(parsedProp.securityDeposit, 100000);
    expect(parsedProp.serviceCharge, 4500);
    expect(parsedProp.minLeaseDuration, '2 Months');
    expect(parsedProp.noticePeriod, '15 Days');

    final parsedTpl = templateFromFirestoreMap('prop-sync-1', firestoreMap);
    expect(parsedTpl.leaseDurationMonths, 2);
    expect(parsedTpl.noticeDays, 15);
    expect(parsedTpl.paymentMethod, 'Bank Transfer Only');
    expect(parsedTpl.paymentWindow, '1st to 10th');
    expect(parsedTpl.tenantPreference, 'Students');
    expect(parsedTpl.houseRules, 'Quiet hours after 11 PM.');

    final listing = listingFromFirestoreMap('prop-sync-1', firestoreMap);
    expect(listing.landlordName, 'Rafiun Islam');
    expect(listing.monthlyRent, 50000);
    expect(listing.serviceCharge, 4500);

    final detail = detailFromFirestoreMap('prop-sync-1', firestoreMap);
    expect(detail.ownerId, 'uid-owner-55');
    expect(detail.landlord.name, 'Rafiun Islam');
    expect(detail.monthlyRent, 50000);

    final review = leaseReviewFromFirestoreMap('prop-sync-1', firestoreMap);
    expect(review.ownerId, 'uid-owner-55');
    expect(review.landlordName, 'Rafiun Islam');
    expect(review.agreedMonthlyRent, 50000);
    expect(review.securityDeposit, 100000);
    expect(review.tenancyDuration, '2 Months');
    expect(review.rentPaymentWindow, '1st to 10th');
    expect(review.rentPaymentNote, 'Bank Transfer Only');
    expect(
      review.clauses.any((c) => c.body.contains('Students')),
      isTrue,
    );
    expect(
      review.clauses.any((c) => c.body.contains('15 days')),
      isTrue,
    );
    expect(
      review.clauses.any((c) => c.body.contains('Quiet hours after 11 PM.')),
      isTrue,
    );
  });

  test(
      'Mapper fallback handles missing leaseTemplate map, false toggles, and empty houseRules',
      () {
    final fallbackMap = <String, dynamic>{
      'id': 'prop-edge-1',
      'ownerId': 'uid-owner-99',
      'ownerName': 'Nabila Rahman',
      'title': 'Mirpur Suites',
      'unitLabel': 'Flat 2A',
      'address': 'Road 4, Mirpur 10, Dhaka',
      'area': 'Mirpur',
      'bedrooms': 2,
      'bathrooms': 2,
      'sqft': 1100,
      'monthlyRent': 22000,
      'securityDeposit': 44000,
      'serviceCharge': 0,
      'minLeaseDuration': '6 Months',
      'noticePeriod': '1 Month',
      'houseRules': '',
      'occupied': false,
      'leaseTemplate': {
        'id': 'tpl-prop-edge-1',
        'propertyId': 'prop-edge-1',
        'propertyTitle': 'Mirpur Suites Flat 2A',
        'propertyAddress': 'Road 4, Mirpur 10, Dhaka',
        'monthlyRent': 22000,
        'securityDeposit': 44000,
        'serviceCharge': 0,
        'leaseDurationMonths': 6,
        'noticeDays': 30,
        'paymentMethod': 'Cash Handover',
        'tenantPaysUtilities': false,
        'renewalByMutualAgreement': false,
      },
    };

    final review = leaseReviewFromFirestoreMap('prop-edge-1', fallbackMap);
    expect(review.clauses.length, 5); // No clause #6 when houseRules empty
    expect(review.clauses[3].body, contains('coordinated by the Owner'));
    expect(review.clauses[4].body, contains('requires a fresh agreement'));

    // Without nested leaseTemplate map at all -> falls back to top-level fields
    final noTplMap = Map<String, dynamic>.from(fallbackMap)..remove('leaseTemplate');
    final tplFallback = templateFromFirestoreMap('prop-edge-1', noTplMap);
    expect(tplFallback.monthlyRent, 22000);
    expect(tplFallback.leaseDurationMonths, 6);
    expect(tplFallback.noticeDays, 30);
  });

  test('filterVacantExcludingOwner enforces No Self-Rental and hides occupied units',
      () {
    final docs = [
      {'id': 'p1', 'ownerId': 'uid-me', 'occupied': false, 'status': 'vacant'},
      {'id': 'p2', 'ownerId': 'uid-other', 'occupied': true, 'status': 'occupied'},
      {'id': 'p3', 'ownerId': 'uid-other', 'occupied': false, 'status': 'vacant'},
    ];

    final visible = filterVacantExcludingOwner(docs, 'uid-me');
    expect(visible.length, 1);
    expect(visible.first['id'], 'p3');
  });

  test(
      'OwnerPropertiesNotifier.updatePropertyFromTemplate updates vacant property only',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(authStateProvider.notifier).signIn(
          email: 'owner.sync@rentley.app',
          password: 'Password1',
          accountType: AccountType.propertyOwner,
        );

    const vacantProp = OwnerPropertyItem(
      id: 'prop-vac-1',
      title: 'Dhanmondi Nest',
      unitLabel: 'Flat 2A',
      address: 'Road 7, Dhanmondi, Dhaka',
      area: 'Dhanmondi',
      bedrooms: 2,
      bathrooms: 2,
      sqft: 1200,
      monthlyRent: 30000,
      securityDeposit: 60000,
      occupied: false,
      leaseLinkToken: 'nest-2a',
    );
    const occProp = OwnerPropertyItem(
      id: 'prop-occ-1',
      title: 'Gulshan Villa',
      unitLabel: 'Flat 5B',
      address: 'Road 50, Gulshan, Dhaka',
      area: 'Gulshan',
      bedrooms: 3,
      bathrooms: 3,
      sqft: 1800,
      monthlyRent: 60000,
      securityDeposit: 120000,
      occupied: true,
      tenantName: 'Existing Tenant',
      leaseLinkToken: 'villa-5b',
    );

    final notifier = container.read(ownerPropertiesProvider.notifier);
    await notifier.addProperty(vacantProp);
    await notifier.addProperty(occProp);

    await notifier.updatePropertyFromTemplate(
      const OwnerLeaseTemplate(
        id: 'tpl-vac',
        propertyId: 'prop-vac-1',
        propertyTitle: 'Dhanmondi Nest Flat 2A',
        propertyAddress: 'Road 7, Dhanmondi, Dhaka',
        monthlyRent: 34000,
        securityDeposit: 68000,
        serviceCharge: 2500,
        leaseDurationMonths: 18,
        noticeDays: 90,
        paymentMethod: 'bKash',
        tenantPaysUtilities: true,
        renewalByMutualAgreement: true,
      ),
    );
    await notifier.updatePropertyFromTemplate(
      const OwnerLeaseTemplate(
        id: 'tpl-occ',
        propertyId: 'prop-occ-1',
        propertyTitle: 'Gulshan Villa Flat 5B',
        propertyAddress: 'Road 50, Gulshan, Dhaka',
        monthlyRent: 75000,
        securityDeposit: 150000,
        serviceCharge: 3000,
        leaseDurationMonths: 24,
        noticeDays: 90,
        paymentMethod: 'Bank',
        tenantPaysUtilities: true,
        renewalByMutualAgreement: true,
      ),
    );

    final props = await container.read(ownerPropertiesProvider.future);
    final updatedVac = props.firstWhere((p) => p.id == 'prop-vac-1');
    final unchangedOcc = props.firstWhere((p) => p.id == 'prop-occ-1');

    expect(updatedVac.monthlyRent, 34000);
    expect(updatedVac.securityDeposit, 68000);
    expect(updatedVac.minLeaseDuration, '18 Months');
    expect(updatedVac.noticePeriod, '3 Months');
    expect(unchangedOcc.monthlyRent, 60000);
    expect(unchangedOcc.securityDeposit, 120000);
  });

  testWidgets(
      'E2E 3.2: Clean Owner Add Property -> Template Edit syncs back to My Properties & Lease Link enforces No Self-Rental',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RentleyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tapButton(tester, find.text('Property owner'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'e2e.owner32@rentley.app',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter your password'),
      'Pass1234',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Add Property -> generates template
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Properties'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));

    await tapButton(tester, find.byTooltip('Add Property'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Building / Property Name'),
      'Uttara Pearl',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Unit / Flat'),
      'Flat 3C',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Area'),
      'Uttara',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Street Address'),
      'Road 9, Uttara Sector 11, Dhaka',
    );
    await tester.scrollUntilVisible(
      find.widgetWithText(TextFormField, 'Monthly Rent (BDT)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Monthly Rent (BDT)'),
      '36000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Security Deposit (BDT)'),
      '72000',
    );
    await tester.scrollUntilVisible(
      find.text('Minimum Lease Duration'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapButton(
      tester,
      find.widgetWithText(DropdownButtonFormField<String>, 'Minimum Lease Duration'),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 month'), findsWidgets);
    await tapButton(tester, find.text('2 months').last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Property Photo (Optional)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Property Photo (Optional)'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Save Property & Generate Lease Link'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tapButton(tester, find.text('Save Property & Generate Lease Link'));
    await tester.pumpAndSettle();
    await tapButton(tester, find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Uttara Pearl • Flat 3C'), findsOneWidget);
    final addedProp =
        (await container.read(ownerPropertiesProvider.future)).first;

    // Leases -> Templates -> Edit rent to 39000 -> saves back to My Properties
    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Leases'),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tapButton(tester, find.text('Templates (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Uttara Pearl Flat 3C'), findsOneWidget);
    await tapButton(tester, find.text('Edit Template'));
    await tester.pumpAndSettle();
    expect(find.text('Rent Payment Window'), findsOneWidget);
    expect(find.text('Tenant Preference'), findsOneWidget);
    expect(find.text('House Rules / Custom Clauses'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Default Monthly Rent (BDT)'),
      '39000',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Security Deposit (BDT)'),
      '78000',
    );
    await tapButton(tester, find.text('Save'));
    await tester.pumpAndSettle();

    await tapButton(
      tester,
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Properties'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('৳ 39,000'), findsOneWidget);

    // Switch same dual-role user to Tenant and open own Lease Link -> No Self-Rental blocks it!
    await container
        .read(authStateProvider.notifier)
        .switchRole(AccountType.tenant);
    await tester.pumpAndSettle();
    container
        .read(appRouterProvider)
        .go(AppRoutes.leaseLink(addedProp.leaseLinkToken));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Your Property Listing'), findsOneWidget);
    expect(find.text('Back to My Properties'), findsOneWidget);
  });

  testWidgets(
      'E2E 3.2: LeaseLinkResolverScreen resolves vacant, occupied, and unknown tokens cleanly for Tenant',
      (WidgetTester tester) async {
    usePhoneViewport(tester);
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RentleyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tapButton(tester, find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'name@example.com'),
      'link.tenant32@rentley.app',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter your password'),
      'Pass1234',
    );
    await tapButton(tester, find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 1) Unknown token
    container
        .read(appRouterProvider)
        .go(AppRoutes.leaseLink('non-existent-999'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(
      find.textContaining('could not be matched to an active listing'),
      findsOneWidget,
    );
    expect(find.text('Browse Available Properties'), findsOneWidget);

    // 2) Occupied demo token
    container.read(appRouterProvider).go(AppRoutes.leaseLink('gv-2b-demo'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Green View Residency • Flat 2B'), findsOneWidget);
    expect(find.text('Currently Occupied'), findsOneWidget);
    expect(find.text('Browse Available Properties'), findsOneWidget);

    // 3) Vacant demo token -> opens LeaseReviewScreen with target populated
    container.read(appRouterProvider).go(AppRoutes.leaseLink('palm-1c-demo'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Palm Residency • Flat 1C'), findsOneWidget);
    expect(find.text('Vacant • Ready to Review'), findsOneWidget);
    await tapButton(tester, find.text('Review Lease Terms'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Lease Review'), findsOneWidget);
    expect(find.textContaining('Palm Residency'), findsAtLeastNWidgets(1));
  });

  test('listingFromFirestoreMap & detailFromFirestoreMap surface On Contract status for occupied properties',
      () {
    final occupiedDoc = {
      'id': 'prop-occ-1',
      'ownerId': 'uid-owner-1',
      'ownerName': 'Rafiun Islam',
      'title': 'Green View',
      'unitLabel': 'Flat 2B',
      'address': 'Banani, Dhaka',
      'area': 'Banani',
      'monthlyRent': 38000,
      'occupied': true,
      'status': 'occupied',
      'minLeaseDuration': '12 Months',
      'leaseTemplate': {
        'monthlyRent': 38000,
        'securityDeposit': 76000,
        'serviceCharge': 2500,
        'leaseDurationMonths': 12,
        'noticeDays': 60,
      },
    };
    final listing = listingFromFirestoreMap('prop-occ-1', occupiedDoc);
    expect(listing.isOccupied, isTrue);
    expect(listing.contractInfo, 'On Contract • 12 Months');

    final detail = detailFromFirestoreMap('prop-occ-1', occupiedDoc);
    expect(detail.isOccupied, isTrue);
    expect(detail.moveInReady, isFalse);
    expect(detail.contractInfo, 'On Contract • 12 Months');
    expect(detail.landlord.name, 'Rafiun Islam');
  });

  test('Vacant property maps to readyForLease and occupied property with end label surfaces end date',
      () async {
    final vacantDoc = {
      'id': 'prop-x-1',
      'ownerId': 'uid-x',
      'ownerName': 'Owner X',
      'title': 'X Heights',
      'unitLabel': 'Flat 1A',
      'address': 'Road 3, Banani, Dhaka',
      'area': 'Banani',
      'monthlyRent': 35000,
      'occupied': false,
      'status': 'vacant',
    };
    final vacantListing = listingFromFirestoreMap('prop-x-1', vacantDoc);
    expect(vacantListing.isOccupied, isFalse);
    expect(vacantListing.status, PropertyStatus.readyForLease);
    expect(vacantListing.contractInfo, isEmpty);

    final occupiedWithEnd = {
      ...vacantDoc,
      'occupied': true,
      'status': 'occupied',
      'tenantName': 'Tenant Y',
      'activeLeaseEndMillis': DateTime(2027, 12, 15).millisecondsSinceEpoch,
      'activeLeaseEndLabel': '15 Dec 2027',
    };
    final occListing = listingFromFirestoreMap('prop-x-1', occupiedWithEnd);
    expect(occListing.isOccupied, isTrue);
    expect(occListing.contractInfo, 'On an Active Lease • Ends 15 Dec 2027');

    final occDetail = detailFromFirestoreMap('prop-x-1', occupiedWithEnd);
    expect(occDetail.isOccupied, isTrue);
    expect(occDetail.moveInReady, isFalse);
    expect(occDetail.contractInfo, 'On an Active Lease • Ends 15 Dec 2027');

    // Unified WishlistNotifier persists & toggles cleanly for Tenant Z
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(wishlistProvider), isEmpty);
    final added = await container.read(wishlistProvider.notifier).toggle('prop-x-1');
    expect(added, isTrue);
    expect(container.read(wishlistProvider), contains('prop-x-1'));
    final removed =
        await container.read(wishlistProvider.notifier).toggle('prop-x-1');
    expect(removed, isFalse);
    expect(container.read(wishlistProvider), isEmpty);
  });
}
