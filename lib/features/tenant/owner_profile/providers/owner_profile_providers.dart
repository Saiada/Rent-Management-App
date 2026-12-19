import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/owner_models.dart';
import 'owner_profile_repository.dart';

// Swap mock for Firebase here. ONLY change needed.
final ownerProfileRepositoryProvider = Provider<OwnerProfileRepository>(
  (ref) => MockOwnerProfileRepository(),
);

final ownerProfileProvider =
    FutureProvider.family<OwnerProfileData, String>((ref, ownerId) {
  return ref.watch(ownerProfileRepositoryProvider).getOwnerProfile(ownerId);
});