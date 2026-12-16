import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  // NEW UPDATE (Feedback #4 - Open Tenant History directly on target tab)
  final int historyTab;

  const InAppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.timeLabel,
    this.route = AppRoutes.notifications,
    this.leasesTab = 0,
    this.historyTab = 0,
  });

  factory InAppNotificationItem.fromJson(Map<String, dynamic> json) =>
      InAppNotificationItem(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        timeLabel: json['timeLabel'] as String? ?? 'Earlier',
        route: json['route'] as String? ?? AppRoutes.notifications,
        leasesTab: (json['leasesTab'] as num?)?.toInt() ?? 0,
        historyTab: (json['historyTab'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'timeLabel': timeLabel,
        'route': route,
        'leasesTab': leasesTab,
        'historyTab': historyTab,
      };
}

// NEW UPDATE (Feedback #4 - Persistent Notifications Store surviving Notifier rebuilds & restarts)
class InAppNotificationsStore {
  static const _kPrefsKey = 'in_app_notifications_v1';

  final Map<String, List<InAppNotificationItem>> _customByUser = {};
  bool _hydrated = false;

  bool get isHydrated => _hydrated;

  List<InAppNotificationItem> customFor(String userKey) =>
      List.unmodifiable(_customByUser[userKey] ?? const <InAppNotificationItem>[]);

  void add(String userKey, InAppNotificationItem item) {
    final list = _customByUser.putIfAbsent(userKey, () => <InAppNotificationItem>[]);
    list.removeWhere((existing) => existing.id == item.id);
    list.insert(0, item);
    unawaited(_saveToPrefs());
  }

  Future<bool> hydrate() async {
    if (_hydrated) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kPrefsKey);
      _hydrated = true;
      if (raw == null || raw.isEmpty) return false;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      var changed = false;
      for (final entry in decoded.entries) {
        final rawList = entry.value as List<dynamic>? ?? const [];
        final loaded = rawList
            .map((e) =>
                InAppNotificationItem.fromJson(e as Map<String, dynamic>))
            .where((item) => item.id.isNotEmpty)
            .toList();
        if (loaded.isEmpty) continue;
        final existing =
            _customByUser.putIfAbsent(entry.key, () => <InAppNotificationItem>[]);
        final existingIds = existing.map((e) => e.id).toSet();
        for (final item in loaded) {
          if (!existingIds.contains(item.id)) {
            existing.add(item);
            existingIds.add(item.id);
            changed = true;
          }
        }
      }
      return changed;
    } catch (_) {
      _hydrated = true;
      return false;
    }
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = <String, dynamic>{
        for (final entry in _customByUser.entries)
          entry.key: entry.value.map((item) => item.toJson()).toList(),
      };
      await prefs.setString(_kPrefsKey, jsonEncode(payload));
    } catch (_) {
      // Non-fatal in constrained test environments.
    }
  }
}

final inAppNotificationsStoreProvider = Provider<InAppNotificationsStore>(
  (ref) => InAppNotificationsStore(),
);

final _notifIdentityProvider =
    Provider<({String userKey, bool isDemo, bool isOwner})>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  final email = user?.email ?? 'guest';
  final role = user?.accountType ?? AccountType.tenant;
  return (
    userKey: '$email|${role.name}',
    isDemo: isDemoAccount(email),
    isOwner: role == AccountType.propertyOwner,
  );
});

class InAppNotificationsNotifier
    extends Notifier<List<InAppNotificationItem>> {
  String _cachedUserKey = 'guest|tenant';
  late InAppNotificationsStore _cachedStore;

  List<InAppNotificationItem> _seededForUser({
    required bool isDemo,
    required bool isOwner,
  }) {
    if (!isDemo) return const <InAppNotificationItem>[];
    return isOwner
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
          ];
  }

  @override
  List<InAppNotificationItem> build() {
    final identity = ref.watch(_notifIdentityProvider);
    final store = ref.watch(inAppNotificationsStoreProvider);
    _cachedUserKey = identity.userKey;
    _cachedStore = store;
    final seeded = _seededForUser(
      isDemo: identity.isDemo,
      isOwner: identity.isOwner,
    );

    var disposed = false;
    ref.onDispose(() => disposed = true);

    if (!store.isHydrated) {
      unawaited(store.hydrate().then((changed) {
        if (!disposed && changed) {
          state = [...store.customFor(identity.userKey), ...seeded];
        }
      }));
    }

    return [...store.customFor(identity.userKey), ...seeded];
  }

  void addNotification({
    required String title,
    required String body,
    String route = AppRoutes.notifications,
    int leasesTab = 0,
    int historyTab = 0,
  }) {
    final item = InAppNotificationItem(
      id: 'notif-${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      timeLabel: 'Just now',
      route: route,
      leasesTab: leasesTab,
      historyTab: historyTab,
    );
    _cachedStore.add(_cachedUserKey, item);
    state = [item, ...state.where((existing) => existing.id != item.id)];
  }
}

final inAppNotificationsProvider = NotifierProvider<
    InAppNotificationsNotifier, List<InAppNotificationItem>>(
  InAppNotificationsNotifier.new,
);
