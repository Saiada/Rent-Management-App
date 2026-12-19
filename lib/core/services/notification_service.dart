import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'runtime_env.dart';

// NEW UPDATE (Mini Phase 4.1 - Local Rent & Lease Reminder Notifications)
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    if (_initialized || isFlutterTest) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(initSettings);
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _initialized = true;
    } on MissingPluginException {
      _initialized = false;
    } on PlatformException {
      _initialized = false;
    } on Error {
      _initialized = false;
    }
  }

  Future<void> showReminderNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (isFlutterTest) return;
    try {
      await initialize();
      const androidDetails = AndroidNotificationDetails(
        'rentley_reminders',
        'Rent & Lease Reminders',
        channelDescription:
            'Notifications for rent due dates, lease approvals, and reminders.',
        importance: Importance.high,
        priority: Priority.high,
      );
      const details = NotificationDetails(android: androidDetails);
      await _plugin.show(id, title, body, details);
    } on MissingPluginException {
      // No-op in headless widget tests or desktop targets without plugin channel.
    } on PlatformException {
      // Ignore permission or channel unavailability cleanly.
    } on Error {
      // Ignore uninitialized platform implementation / UnimplementedError in headless tests.
    }
  }
}

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NotificationService());
