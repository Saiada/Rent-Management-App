import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/rating_model.dart';

final ratingsListProvider =
    NotifierProvider<RatingsNotifier, List<RatingModel>>(RatingsNotifier.new);

class RatingsNotifier extends Notifier<List<RatingModel>> {
  @override
  List<RatingModel> build() => const [];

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
