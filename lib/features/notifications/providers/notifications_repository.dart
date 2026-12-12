import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/notification_model.dart';

abstract class NotificationsRepository {
  Stream<List<AppNotificationModel>> watchUserNotifications(String uid);
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead(String uid);
}

class FirebaseNotificationsRepository implements NotificationsRepository {
  final FirebaseFirestore _firestore;

  FirebaseNotificationsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('notifications');

  @override
  Stream<List<AppNotificationModel>> watchUserNotifications(String uid) {
    return _col
        .where('recipientUid', isEqualTo: uid)
        .orderBy('createdAtMillis', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => AppNotificationModel.fromMap(d.data(), id: d.id))
              .toList(),
        );
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    await _col.doc(notificationId).update({'isRead': true});
  }

  @override
  Future<void> markAllAsRead(String uid) async {
    final unread = await _col
        .where('recipientUid', isEqualTo: uid)
        .where('isRead', isEqualTo: false)
        .get();
    if (unread.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => FirebaseNotificationsRepository(),
);
