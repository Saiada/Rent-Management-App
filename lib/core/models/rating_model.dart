import 'auth_models.dart';

class RatingModel {
  final String agreementId;
  final String propertyId;
  final String fromUid;
  final String fromName;
  final String toUid;
  final AccountType fromRole;
  final int score;
  final int? facilityScore;
  final String comment;
  final DateTime createdAt;

  const RatingModel({
    required this.agreementId,
    required this.propertyId,
    required this.fromUid,
    this.fromName = '',
    required this.toUid,
    required this.fromRole,
    required this.score,
    this.facilityScore,
    this.comment = '',
    required this.createdAt,
  });

  /// Deterministic document ID prevents duplicate ratings per party per agreement.
  String get documentId => '${agreementId}_$fromUid';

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

  factory RatingModel.fromMap(Map<String, dynamic> map) {
    return RatingModel(
      agreementId: map['agreementId'] as String? ?? '',
      propertyId: map['propertyId'] as String? ?? '',
      fromUid: map['fromUid'] as String? ?? '',
      fromName: map['fromName'] as String? ?? '',
      toUid: map['toUid'] as String? ?? '',
      fromRole: AccountType.values.byName(
        map['fromRole'] as String? ?? AccountType.tenant.name,
      ),
      score: (map['score'] as num?)?.toInt() ?? 5,
      facilityScore: (map['facilityScore'] as num?)?.toInt(),
      comment: map['comment'] as String? ?? '',
      createdAt: _parseDate(map['createdAtMillis']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'agreementId': agreementId,
        'propertyId': propertyId,
        'fromUid': fromUid,
        'fromName': fromName,
        'toUid': toUid,
        'fromRole': fromRole.name,
        'score': score,
        'facilityScore': facilityScore,
        'comment': comment,
        'createdAtMillis': createdAt.millisecondsSinceEpoch,
      };
}
