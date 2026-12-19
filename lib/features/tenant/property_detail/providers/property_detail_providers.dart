import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/property_detail_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/runtime_env.dart';
import 'property_detail_repository.dart';

// UPDATED SECTION (Mini Phase 3.2 - Live Firestore Property Detail when Firebase is active)
final propertyDetailRepositoryProvider = Provider<PropertyDetailRepository>((ref) {
  if (!isFlutterTest && FirebaseBootstrap.isReady) {
    return FirebasePropertyDetailRepository();
  }
  return MockPropertyDetailRepository();
});

// .family — one cached detail per property id, matched by route param.
final propertyDetailProvider =
    FutureProvider.family<PropertyDetail, String>((ref, propertyId) {
  final repo = ref.watch(propertyDetailRepositoryProvider);
  return repo.getPropertyDetail(propertyId);
});

// Heart state is shared with the browse screen so a favorite
// tapped here is already filled when the user goes back.
final propertyDetailFavoritesProvider = StateProvider<Set<String>>((ref) => {});