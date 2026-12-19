import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rentley_app/core/constants/validators.dart';
import 'package:rentley_app/core/models/auth_models.dart';
import 'package:rentley_app/core/models/tenant_history_models.dart';
import 'package:rentley_app/core/routing/app_router.dart';
import 'package:rentley_app/core/services/firebase_bootstrap.dart';
import 'package:rentley_app/features/auth/providers/auth_providers.dart';
import 'package:rentley_app/features/auth/providers/auth_repository.dart';
import 'package:rentley_app/features/notifications/providers/notifications_providers.dart';
import 'package:rentley_app/features/tenant/history/providers/tenant_history_providers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('FirebaseBootstrap returns false safely in headless flutter test', () async {
    final ready = await FirebaseBootstrap.initialize();
    expect(ready, isFalse);
    expect(FirebaseBootstrap.isReady, isFalse);
  });

  test('AppUser Firestore JSON round-trip preserves dual roles and NID address', () {
    final original = AppUser(
      id: 'uid-991',
      fullName: 'Tariqul Islam',
      email: 'tariq@rentley.app',
      accountType: AccountType.propertyOwner,
      roles: const [AccountType.tenant, AccountType.propertyOwner],
      phone: '+8801711002233',
      avgRating: 4.85,
      ratingCount: 14,
      profileSetupComplete: true,
      nid: NidInfo(
        nidNumber: '19922695847000182',
        fullName: 'Tariqul Islam',
        fatherName: 'Md. Nazrul Islam',
        dateOfBirth: DateTime(1992, 5, 14),
        frontImagePath: '/tmp/front.jpg',
        backImagePath: '/tmp/back.jpg',
        address: 'House 22, Road 11, Banani, Dhaka 1213',
      ),
      hasActiveLease: true,
      activeLeaseTitle: 'Emerald Park Flat 4B',
      vacateNoticeSubmitted: true,
    );

    final roundTrip = AppUser.fromJson(original.toJson());
    expect(roundTrip.id, 'uid-991');
    expect(roundTrip.accountType, AccountType.propertyOwner);
    expect(roundTrip.effectiveRoles,
        containsAll([AccountType.tenant, AccountType.propertyOwner]));
    expect(roundTrip.profileSetupComplete, isTrue);
    expect(roundTrip.nid?.nidNumber, '19922695847000182');
    expect(roundTrip.nid?.address, 'House 22, Road 11, Banani, Dhaka 1213');
    expect(roundTrip.hasActiveLease, isTrue);
    expect(roundTrip.activeLeaseTitle, 'Emerald Park Flat 4B');
    expect(roundTrip.vacateNoticeSubmitted, isTrue);

    final switched = roundTrip.copyWith(
      id: 'uid-991-rebound',
      accountType: AccountType.tenant,
      vacateNoticeSubmitted: false,
    );
    expect(switched.id, 'uid-991-rebound');
    expect(switched.accountType, AccountType.tenant);
    expect(switched.effectiveRoles.length, 2);
    expect(switched.vacateNoticeSubmitted, isFalse);
  });

  test('InAppNotificationsNotifier persists across ProviderContainer rebuilds',
      () async {
    final container1 = ProviderContainer();
    addTearDown(container1.dispose);

    await container1
        .read(authStateProvider.notifier)
        .signIn(email: 'fresh.tenant@rentley.app', password: 'Password1');
    container1.read(inAppNotificationsProvider);
    container1.read(inAppNotificationsProvider.notifier).addNotification(
          title: 'Application Sent with Verified NID',
          body: 'Greenwood Heights submitted to Engr. Rafiqul Islam.',
          route: AppRoutes.history,
          historyTab: 2,
        );

    // Allow unawaited SharedPreferences write to flush.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(container1.read(inAppNotificationsProvider).length, 1);
    expect(container1.read(inAppNotificationsProvider).first.historyTab, 2);

    // Simulate a fresh container/restart reading from persisted SharedPreferences.
    final container2 = ProviderContainer();
    addTearDown(container2.dispose);
    await container2.read(authStateProvider.future);
    container2.read(inAppNotificationsProvider);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final reloaded = container2.read(inAppNotificationsProvider);
    expect(reloaded.length, 1);
    expect(reloaded.first.title, 'Application Sent with Verified NID');
    expect(reloaded.first.route, AppRoutes.history);
    expect(reloaded.first.historyTab, 2);
  });

  test('TenantHistorySessionStore keeps requested leases across refresh/invalidate',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container
        .read(authStateProvider.notifier)
        .signIn(email: 'fresh2@rentley.app', password: 'Password1');

    final item = const RequestedLeaseItem(
      id: 'req-prop-002',
      propertyId: 'prop-002',
      propertyTitle: 'Greenwood Heights • Apt 4B',
      address: 'Banani, Dhaka',
      ownerId: 'owner-rafiq',
      landlordName: 'Engr. Rafiqul Islam',
      monthlyRent: 42000,
      requestedAtLabel: 'Just now',
      note: 'Applied with Verified NID',
    );
    await container.read(tenantHistoryProvider.notifier).addRequestedLease(item);

    container.invalidate(tenantHistoryProvider);
    final refreshed = await container.read(tenantHistoryProvider.future);
    expect(refreshed.requestedLeases.any((e) => e.id == 'req-prop-002'), isTrue);
  });

  test('validateBdPhone & normalizeBdPhone validate Bangladesh mobile numbers',
      () {
    expect(validateBdPhone('01712345678'), isNull);
    expect(validateBdPhone('+880 1812-345678'), isNull);
    expect(validateBdPhone('8801912345678'), isNull);
    expect(normalizeBdPhone('+880 1712-345678'), '+8801712345678');

    expect(validateBdPhone(''), isNotNull);
    expect(validateBdPhone('01212345678'), isNotNull);
    expect(validateBdPhone('0171234'), isNotNull);
  });

  test('MockAuthRepository persists phone during createAccount & updatePhoneNumber',
      () async {
    final repo = MockAuthRepository();
    final created = await repo.createAccount(
      fullName: 'Nadia Karim',
      email: 'nadia@rentley.app',
      password: 'Password1',
      accountType: AccountType.tenant,
      phone: '017 1234-5678',
    );
    expect(created.phone, '01712345678');

    final reloaded = await repo.getPersistedUser();
    expect(reloaded?.phone, '01712345678');

    final updated = await repo.updatePhoneNumber(phone: '+880 1812-345678');
    expect(updated.phone, '+8801812345678');

    final reloadedAgain = await repo.getPersistedUser();
    expect(reloadedAgain?.phone, '+8801812345678');
  });

  test(
      'MockAuthRepository signIn after signOut preserves registered fullName instead of email prefix',
      () async {
    final repo = MockAuthRepository();
    await repo.createAccount(
      fullName: 'Rafiun Islam',
      email: 'rafiun7@gmail.com',
      password: 'Password1',
      accountType: AccountType.propertyOwner,
      phone: '01712345678',
    );
    await repo.signOut();
    expect(await repo.getPersistedUser(), isNull);

    final signedIn = await repo.signIn(
      email: 'rafiun7@gmail.com',
      password: 'Password1',
      accountType: AccountType.propertyOwner,
    );
    expect(signedIn.fullName, 'Rafiun Islam');
    expect(signedIn.fullName, isNot('rafiun7'));
    expect(signedIn.phone, '01712345678');
    expect(signedIn.accountType, AccountType.propertyOwner);
  });

  test('formatNotificationTime returns relevant relative time labels', () {
    final now = DateTime(2026, 12, 14, 14, 0);
    expect(
      formatNotificationTime(
        now.subtract(const Duration(seconds: 25)).millisecondsSinceEpoch,
        'Just now',
        now: now,
      ),
      'Just now',
    );
    expect(
      formatNotificationTime(
        now.subtract(const Duration(minutes: 12)).millisecondsSinceEpoch,
        'Just now',
        now: now,
      ),
      '12m ago',
    );
    expect(
      formatNotificationTime(
        now.subtract(const Duration(hours: 3)).millisecondsSinceEpoch,
        'Just now',
        now: now,
      ),
      '3h ago',
    );
    expect(
      formatNotificationTime(
        DateTime(2026, 12, 13, 18, 0).millisecondsSinceEpoch,
        'Just now',
        now: now,
      ),
      'Yesterday',
    );
    expect(
      formatNotificationTime(
        DateTime(2026, 12, 10, 9, 30).millisecondsSinceEpoch,
        'Just now',
        now: now,
      ),
      '10 Dec, 09:30 AM',
    );
  });
}
