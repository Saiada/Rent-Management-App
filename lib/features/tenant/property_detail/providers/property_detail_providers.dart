import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/property_detail_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/property_firestore_mapper.dart';
import '../../../../core/services/runtime_env.dart';
import 'property_detail_repository.dart';

// UPDATED SECTION (Live Firestore stream so Z sees occupancy immediately when Y confirms)
final propertyDetailRepositoryProvider = Provider<PropertyDetailRepository>((ref) {
  if (!isFlutterTest && FirebaseBootstrap.isReady) {
    return FirebasePropertyDetailRepository();
  }
  return MockPropertyDetailRepository();
});

// .family.autoDispose — streams live updates from Cloud Firestore in production,
// and resolves cleanly from MockPropertyDetailRepository during tests.
final propertyDetailProvider = StreamProvider.autoDispose
    .family<PropertyDetail, String>((ref, propertyId) {
  final repo = ref.watch(propertyDetailRepositoryProvider);
  if (!isFlutterTest && FirebaseBootstrap.isReady) {
    return FirebaseFirestore.instance
        .collection('properties')
        .doc(propertyId)
        .snapshots()
        .asyncMap((snap) {
      if (snap.exists && snap.data() != null) {
        return detailFromFirestoreMap(snap.id, snap.data()!);
      }
      return repo.getPropertyDetail(propertyId);
    });
  }
  return Stream.fromFuture(repo.getPropertyDetail(propertyId));
});