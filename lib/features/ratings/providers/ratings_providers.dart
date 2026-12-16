import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/rating_model.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../../core/services/payment_rating_mapper.dart';
import '../../../core/services/runtime_env.dart';

final ratingsListProvider =
    NotifierProvider<RatingsNotifier, List<RatingModel>>(RatingsNotifier.new);

class RatingsNotifier extends Notifier<List<RatingModel>> {
  bool _hydrated = false;

  Future<void> _hydrateFromFirestore(bool Function() isDisposed) async {
    if (_hydrated) return;
    _hydrated = true;
    try {
      final snap =
          await FirebaseFirestore.instance.collection('ratings').get();
      if (isDisposed()) return;
      final loaded = snap.docs
          .map((d) => RatingModel.fromMap(d.data()))
          .toList();
      if (loaded.isEmpty) return;
      final existingIds = state.map((r) => r.documentId).toSet();
      final merged = [
        ...state,
        ...loaded.where((r) => !existingIds.contains(r.documentId)),
      ];
      state = merged;
    } catch (_) {
      // Non-fatal offline/unauthenticated startup check.
    }
  }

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
    var disposed = false;
    ref.onDispose(() => disposed = true);

    if (!isFlutterTest && FirebaseBootstrap.isReady && !_hydrated) {
      unawaited(_hydrateFromFirestore(() => disposed));
    }
    return const [];
  }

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
    if (!isFlutterTest && FirebaseBootstrap.isReady) {
      unawaited(_persistToFirestore(rating));
    }
    return null;
  }
}
