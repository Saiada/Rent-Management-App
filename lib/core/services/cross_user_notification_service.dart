import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/demo_account.dart';
import 'firebase_bootstrap.dart';
import 'runtime_env.dart';

// NEW UPDATE (Mini Phase 4.2 - Cross-User Firestore Notification Dispatch)
Map<String, dynamic> buildCrossUserNotificationPayload({
  required String id,
  required String recipientUid,
  required String title,
  required String body,
  required String route,
  int leasesTab = 0,
  int historyTab = 0,
  int? createdAtMillis,
}) =>
    {
      'id': id,
      'recipientUid': recipientUid,
      'title': title,
      'body': body,
      'timeLabel': 'Just now',
      'route': route,
      'leasesTab': leasesTab.clamp(0, 10),
      'historyTab': historyTab.clamp(0, 10),
      'isRead': false,
      'createdAtMillis':
          createdAtMillis ?? DateTime.now().millisecondsSinceEpoch,
    };

class CrossUserNotificationService {
  static Future<void> notifyUser({
    required String recipientUid,
    required String title,
    required String body,
    required String route,
    int leasesTab = 0,
    int historyTab = 0,
    FirebaseFirestore? firestore,
  }) async {
    final target = recipientUid.trim();
    if (isFlutterTest ||
        !FirebaseBootstrap.isReady ||
        target.isEmpty ||
        isDemoAccount(target) ||
        target.startsWith('owner-') ||
        target.startsWith('tenant-')) {
      return;
    }

    try {
      final db = firestore ?? FirebaseFirestore.instance;
      final notifId = 'notif-${DateTime.now().microsecondsSinceEpoch}';
      final payload = buildCrossUserNotificationPayload(
        id: notifId,
        recipientUid: target,
        title: title,
        body: body,
        route: route,
        leasesTab: leasesTab,
        historyTab: historyTab,
      );
      await db.collection('notifications').doc(notifId).set({
        ...payload,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Non-fatal: cross-user alert failure must not block primary lease/payment flow.
    }
  }
}
