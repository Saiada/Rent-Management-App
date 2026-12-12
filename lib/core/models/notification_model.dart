enum NotificationType { application, editRequest, agreement, payment, reminder }

class AppNotificationModel {
  final String id;
  final String recipientUid;
  final NotificationType type;
  final String title;
  final String body;
  final String? targetRoute;
  final String? entityId;
  final bool isRead;
  final DateTime createdAt;

  const AppNotificationModel({
    required this.id,
    required this.recipientUid,
    required this.type,
    required this.title,
    required this.body,
    this.targetRoute,
    this.entityId,
    this.isRead = false,
    required this.createdAt,
  });

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String) return DateTime.tryParse(v);
    if (v is DateTime) return v;
    try {
      return (v as dynamic).toDate() as DateTime;
    } catch (_) {
      return null;
    }
  }

  factory AppNotificationModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return AppNotificationModel(
      id: id ?? (map['id'] as String? ?? ''),
      recipientUid: map['recipientUid'] as String? ?? '',
      type: NotificationType.values.byName(
        map['type'] as String? ?? NotificationType.reminder.name,
      ),
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      targetRoute: map['targetRoute'] as String?,
      entityId: map['entityId'] as String?,
      isRead: map['isRead'] as bool? ?? false,
      createdAt: _parseDate(map['createdAtMillis']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'recipientUid': recipientUid,
        'type': type.name,
        'title': title,
        'body': body,
        'targetRoute': targetRoute,
        'entityId': entityId,
        'isRead': isRead,
        'createdAtMillis': createdAt.millisecondsSinceEpoch,
      };
}
