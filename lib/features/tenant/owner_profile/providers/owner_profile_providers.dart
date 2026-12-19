import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/owner_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/runtime_env.dart';
import 'owner_profile_repository.dart';

// UPDATED SECTION (Mini Phase 4.2 - Live Firestore Owner Profile when Firebase is active)
final ownerProfileRepositoryProvider = Provider<OwnerProfileRepository>(
  (ref) {
    if (!isFlutterTest && FirebaseBootstrap.isReady) {
      return FirebaseOwnerProfileRepository();
    }
    return MockOwnerProfileRepository();
  },
);

final ownerProfileProvider =
    FutureProvider.family<OwnerProfileData, String>((ref, ownerId) {
  return ref.watch(ownerProfileRepositoryProvider).getOwnerProfile(ownerId);
});