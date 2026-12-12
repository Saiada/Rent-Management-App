import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/agreement_model.dart';
import '../../../../core/models/rating_model.dart';

class FirebaseRatingsRepository {
  final FirebaseFirestore _firestore;

  FirebaseRatingsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<RatingModel>> watchRatingsForUser(String uid) {
    return _firestore
        .collection('ratings')
        .where('toUid', isEqualTo: uid)
        .orderBy('createdAtMillis', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => RatingModel.fromMap(d.data())).toList(),
        );
  }

  Future<void> submitRating(RatingModel rating) async {
    if (rating.fromUid.trim().toLowerCase() ==
        rating.toUid.trim().toLowerCase()) {
      throw Exception('You cannot submit a rating for yourself.');
    }
    if (rating.score < 1 || rating.score > 5) {
      throw Exception('Rating score must be between 1 and 5.');
    }
    if (rating.comment.trim().isEmpty) {
      throw Exception('Review comment is required.');
    }

    await _firestore.runTransaction((tx) async {
      final agrRef =
          _firestore.collection('agreements').doc(rating.agreementId);
      final agrSnap = await tx.get(agrRef);
      if (!agrSnap.exists || agrSnap.data() == null) {
        throw Exception('Agreement not found.');
      }
      final agr =
          RentalAgreementModel.fromMap(agrSnap.data()!, id: agrSnap.id);

      final isParty =
          rating.fromUid == agr.ownerId || rating.fromUid == agr.tenantId;
      final isValidTarget =
          rating.toUid == agr.ownerId || rating.toUid == agr.tenantId;
      if (!isParty || !isValidTarget) {
        throw Exception('Only parties of this agreement can rate each other.');
      }
      if (agr.status != AgreementStatus.active &&
          agr.status != AgreementStatus.completed) {
        throw Exception('Ratings are allowed only for active or completed leases.');
      }

      final ratingRef =
          _firestore.collection('ratings').doc(rating.documentId);
      final existingRating = await tx.get(ratingRef);
      if (existingRating.exists) {
        throw Exception('You have already rated this agreement.');
      }

      final targetUserRef = _firestore.collection('users').doc(rating.toUid);
      final targetUserSnap = await tx.get(targetUserRef);
      final prevCount =
          (targetUserSnap.data()?['ratingCount'] as num?)?.toInt() ?? 0;
      final prevAvg =
          (targetUserSnap.data()?['avgRating'] as num?)?.toDouble() ?? 0.0;
      final nextCount = prevCount + 1;
      final nextAvg = ((prevAvg * prevCount) + rating.score) / nextCount;

      tx.set(ratingRef, rating.toMap());
      tx.set(
        targetUserRef,
        {
          'avgRating': double.parse(nextAvg.toStringAsFixed(2)),
          'ratingCount': nextCount,
        },
        SetOptions(merge: true),
      );
    });
  }
}

final firebaseRatingsRepositoryProvider = Provider<FirebaseRatingsRepository>(
  (ref) => FirebaseRatingsRepository(),
);
