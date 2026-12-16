import '../constants/formatters.dart';
import '../models/owner_workspace_models.dart';
import '../models/payment_submission_models.dart';
import '../models/rating_model.dart';
import '../models/tenant_history_models.dart';

// NEW UPDATE (Mini Phase 3.4 - Canonical Payment & Rating Firestore Mappers)
Map<String, dynamic> paymentToFirestoreMap({
  required String id,
  required String agreementId,
  required String propertyId,
  required String propertyTitle,
  String unitLabel = '',
  required String ownerId,
  required String ownerName,
  required String tenantId,
  required String tenantName,
  required int amount,
  required String rentMonth,
  required String method,
  required SubmissionMode mode,
  required String submittedAtLabel,
  String proofDescription = '',
  String reference = '',
  String proofBlobId = '',
  String direction = 'tenantToOwner',
  OwnerPaymentStatus status = OwnerPaymentStatus.pending,
  String rejectionReason = '',
}) =>
    {
      'id': id,
      'agreementId': agreementId,
      'propertyId': propertyId,
      'propertyTitle': propertyTitle,
      'unitLabel': unitLabel,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'tenantId': tenantId,
      'tenantName': tenantName,
      'amount': amount,
      'rentMonth': rentMonth,
      'method': method,
      'mode': mode.name,
      'submittedAtLabel': submittedAtLabel,
      'proofDescription': proofDescription,
      'reference': reference,
      'proofBlobId': proofBlobId,
      'direction': direction,
      'status': status.name,
      'rejectionReason': rejectionReason,
    };

OwnerPaymentStatus _parseOwnerPaymentStatus(String? raw) => switch (raw) {
      'confirmed' => OwnerPaymentStatus.confirmed,
      'rejected' => OwnerPaymentStatus.rejected,
      _ => OwnerPaymentStatus.pending,
    };

SubmissionMode _parseSubmissionMode(String? raw) => switch (raw) {
      'cashHandover' => SubmissionMode.cashHandover,
      _ => SubmissionMode.digitalProof,
    };

OwnerPaymentItem ownerPaymentFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  return OwnerPaymentItem(
    id: data['id'] as String? ?? docId,
    propertyTitle: data['propertyTitle'] as String? ?? 'Property',
    unitLabel: data['unitLabel'] as String? ?? '',
    tenantName: data['tenantName'] as String? ?? 'Tenant',
    tenantId: data['tenantId'] as String? ?? '',
    amount: (data['amount'] as num?)?.toInt() ?? 0,
    rentMonth: data['rentMonth'] as String? ?? '',
    method: data['method'] as String? ?? 'bKash',
    submittedAt: data['submittedAtLabel'] as String? ?? 'Just now',
    proofDescription: data['proofDescription'] as String? ?? 'Payment proof',
    reference: data['reference'] as String? ?? '',
    proofBlobId: data['proofBlobId'] as String? ?? '',
    direction: data['direction'] as String? ?? 'tenantToOwner',
    status: _parseOwnerPaymentStatus(data['status'] as String?),
    rejectionReason: data['rejectionReason'] as String? ?? '',
  );
}

PaymentRecord tenantPaymentRecordFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  final mode = _parseSubmissionMode(data['mode'] as String?);
  final status = _parseOwnerPaymentStatus(data['status'] as String?);
  final amount = (data['amount'] as num?)?.toInt() ?? 0;
  final submittedLabel = data['submittedAtLabel'] as String? ?? 'Just now';
  final rejectionReason = (data['rejectionReason'] as String? ?? '').trim();
  final unit = (data['unitLabel'] as String? ?? '').trim();
  final prop = (data['propertyTitle'] as String? ?? '').trim();
  final propLabel = unit.isNotEmpty ? '$prop ($unit)' : prop;

  final recordStatus = status == OwnerPaymentStatus.confirmed
      ? (mode == SubmissionMode.cashHandover
          ? PaymentRecordStatus.cashConfirmed
          : PaymentRecordStatus.approved)
      : PaymentRecordStatus.pendingApproval;

  final effectiveLabel = status == OwnerPaymentStatus.rejected &&
          rejectionReason.isNotEmpty
      ? '$submittedLabel • Rejected: $rejectionReason'
      : submittedLabel;

  return PaymentRecord(
    id: data['id'] as String? ?? docId,
    mode: mode,
    amountLabel: formatBdt(amount),
    submittedAtLabel: effectiveLabel,
    status: recordStatus,
    direction: data['direction'] as String? ?? 'tenantToOwner',
    proofBlobId: data['proofBlobId'] as String? ?? '',
    proofDescription: data['proofDescription'] as String? ?? '',
    reference: data['reference'] as String? ?? '',
    rentMonth: data['rentMonth'] as String? ?? '',
    propertyTitle: propLabel,
    method: data['method'] as String? ?? '',
    rejectionReason: rejectionReason,
    isRejected: status == OwnerPaymentStatus.rejected,
  );
}

PaymentHistoryItem tenantHistoryPaymentFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  final mode = _parseSubmissionMode(data['mode'] as String?);
  final isCash = mode == SubmissionMode.cashHandover;
  final status = _parseOwnerPaymentStatus(data['status'] as String?);
  final amount = (data['amount'] as num?)?.toInt() ?? 0;
  final method = data['method'] as String? ?? (isCash ? 'Cash Handover' : 'Digital Proof');
  final ref = (data['reference'] as String? ?? '').trim();

  return PaymentHistoryItem(
    id: data['id'] as String? ?? docId,
    amountLabel: formatBdt(amount),
    dateLabel: data['submittedAtLabel'] as String? ?? 'Just now',
    methodLabel: ref.isNotEmpty ? '$method • $ref' : method,
    isCash: isCash,
    status: status == OwnerPaymentStatus.confirmed
        ? (isCash ? PaymentStatusKind.cashConfirmed : PaymentStatusKind.approved)
        : status == OwnerPaymentStatus.rejected
            ? PaymentStatusKind.rejected
            : PaymentStatusKind.pending,
    rejectionReason: status == OwnerPaymentStatus.rejected
        ? (data['rejectionReason'] as String? ?? '').trim()
        : '',
  );
}

({double avgRating, int ratingCount}) recomputeUserRatingStats(
  List<RatingModel> ratingsForUser,
) {
  if (ratingsForUser.isEmpty) {
    return (avgRating: 0.0, ratingCount: 0);
  }
  final total = ratingsForUser.fold<int>(0, (sum, r) => sum + r.score);
  final avg = total / ratingsForUser.length;
  return (
    avgRating: double.parse(avg.toStringAsFixed(2)),
    ratingCount: ratingsForUser.length,
  );
}
