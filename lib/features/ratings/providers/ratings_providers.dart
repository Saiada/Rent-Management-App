import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/rating_model.dart';

final ratingsListProvider =
    NotifierProvider<RatingsNotifier, List<RatingModel>>(RatingsNotifier.new);

class RatingsNotifier extends Notifier<List<RatingModel>> {
<<<<<<< HEAD
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  Future<void> _persistToFirestore(RatingModel rating) async {
    try {
      final firestore = FirebaseFirestore.instance;
      await firestore.collection('ratings').doc(rating.documentId).set({
        ...rating.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final targetSnap = await firestore
          .collection('ratings')
          .where('toUid', isEqualTo: rating.toUid)
          .get();
      final targetRatings = targetSnap.docs
          .map((d) => RatingModel.fromMap(d.data()))
          .toList();
      final stats = recomputeUserRatingStats(targetRatings);
      if (rating.toUid.trim().isNotEmpty &&
          !rating.toUid.startsWith('owner-') &&
          !rating.toUid.startsWith('tenant-')) {
        await firestore.collection('users').doc(rating.toUid).set({
          'avgRating': stats.avgRating,
          'ratingCount': stats.ratingCount,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (_) {
      // Offline / rule rejections never crash the UI.
    }
  }

  @override
  List<RatingModel> build() {
    _sub?.cancel();
    _sub = null;
    var disposed = false;
    ref.onDispose(() {
      disposed = true;
      _sub?.cancel();
      _sub = null;
    });

    if (!isFlutterTest && FirebaseBootstrap.isReady) {
      try {
        _sub = FirebaseFirestore.instance
            .collection('ratings')
            .snapshots()
            .listen(
          (snap) {
            if (disposed) return;
            final remote = snap.docs
                .map((d) => RatingModel.fromMap(d.data()))
                .toList();
            final remoteIds = remote.map((r) => r.documentId).toSet();
            state = [
              ...remote,
              ...state.where((r) => !remoteIds.contains(r.documentId)),
            ];
          },
          onError: (_) {},
        );
      } catch (_) {}
    }
    return const [];
  }
=======
  @override
  List<RatingModel> build() => const [];
>>>>>>> parent of 9bcdfe7 (Samia 2)

  /// Submits a rating and enforces deterministic duplicate and self-rating prevention.
  String? submitRating(RatingModel rating) {
    if (rating.fromUid.trim().toLowerCase() ==
        rating.toUid.trim().toLowerCase()) {
      return 'You cannot submit a rating for yourself.';
    }
    if (rating.score < 1 || rating.score > 5) {
      return 'Select a rating between 1 and 5 stars.';
    }
    if (rating.comment.trim().isEmpty) {
      return 'Please write a short review comment.';
    }
    final alreadySubmitted =
        state.any((r) => r.documentId == rating.documentId);
    if (alreadySubmitted) {
      return 'You have already submitted a rating for this agreement.';
    }
    state = [rating, ...state];
    return null;
  }
}
