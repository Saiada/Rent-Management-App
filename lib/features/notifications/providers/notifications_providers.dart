import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/demo_account.dart';
import '../../../core/models/auth_models.dart';
import '../../../core/routing/app_router.dart';
import '../../auth/providers/auth_providers.dart';

// NEW UPDATE (Feedback #4 - Live In-App Notifications Synced with Local Notifications)
class InAppNotificationItem {
  final String id;
  final String title;
  final String body;
  final String timeLabel;
  final String route;
  final int leasesTab;

  const InAppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    this.route = AppRoutes.notifications,
    this.leasesTab = 0,
  });
}

class InAppNotificationsNotifier
    extends Notifier<List<InAppNotificationItem>> {
  final Map<String, List<InAppNotificationItem>> _customByUser = {};

  @override
  List<InAppNotificationItem> build() {
    final user = ref.watch(authStateProvider).value?.user;
    final userKey = '${user?.email ?? 'guest'}|${user?.accountType.name ?? 'tenant'}';
    final isDemo = isDemoAccount(user?.email);
    final isOwner = user?.accountType == AccountType.propertyOwner;

    final custom = _customByUser[userKey] ?? const <InAppNotificationItem>[];
    final seeded = isDemo
        ? (isOwner
            ? const [
                InAppNotificationItem(
                  id: 'demo-own-1',
                  title: 'Lease Edit Requested',
                  body:
                      'Farhan Ahmed proposed ৳ 28,000/mo for Palm Residency Flat 1C.',
                  timeLabel: 'Just now',
                  route: AppRoutes.ownerLeases,
                  leasesTab: 1,
                ),
                InAppNotificationItem(
                  id: 'demo-own-2',
                  title: 'Payment Proof Received',
                  body:
                      'Samira Khan uploaded ৳ 38,000 bKash slip for Green View Residency Flat 2B.',
                  timeLabel: '2h ago',
                  route: AppRoutes.ownerPayments,
                ),
              ]
            : const [
                InAppNotificationItem(
                  id: 'demo-ten-1',
                  title: 'Rent Due Reminder',
                  body:
                      'Monthly rent of ৳ 75,000 + ৳ 8,000 service charge is due soon.',
                  timeLabel: '1h ago',
                  route: AppRoutes.payments,
                ),
                InAppNotificationItem(
                  id: 'demo-ten-2',
                  title: 'Lease Agreement Ready',
                  body: 'Review and confirm your Skyline Terrace Apt 5C terms.',
                  timeLabel: 'Yesterday',
                  route: AppRoutes.leaseReview,
                ),
              ])
        : const <InAppNotificationItem>[];

    return [...custom, ...seeded];
  }

  void addNotification({
    required String title,
    required String body,
    String route = AppRoutes.notifications,
    int leasesTab = 0,
  }) {
    final user = ref.read(authStateProvider).value?.user;
    final userKey = '${user?.email ?? 'guest'}|${user?.accountType.name ?? 'tenant'}';
    final item = InAppNotificationItem(
      id: 'notif-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      timeLabel: 'Just now',
      route: route,
      leasesTab: leasesTab,
    );
    _customByUser.putIfAbsent(userKey, () => []).insert(0, item);
    state = [item, ...state];
  }
}

final inAppNotificationsProvider = NotifierProvider<
    InAppNotificationsNotifier, List<InAppNotificationItem>>(
  InAppNotificationsNotifier.new,
);
