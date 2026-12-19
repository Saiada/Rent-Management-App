import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/browse_properties_models.dart';
import '../../../../core/models/owner_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/runtime_env.dart';
import '../../../auth/providers/auth_providers.dart';
import 'browse_repository.dart';

// UPDATED SECTION (Mini Phase 3.2 - Live Firestore Browse when Firebase is active)
final browseRepositoryProvider = Provider<BrowseRepository>((ref) {
  if (!isFlutterTest && FirebaseBootstrap.isReady) {
    return FirebaseBrowseRepository();
  }
  return MockBrowseRepository();
});

final _browseUserScopeProvider =
    Provider<({String id, String email})>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return (id: user?.id ?? '', email: user?.email ?? '');
});

final browsePropertiesProvider =
    AsyncNotifierProvider<BrowsePropertiesNotifier, List<PropertyListing>>(
  BrowsePropertiesNotifier.new,
);

class BrowsePropertiesNotifier extends AsyncNotifier<List<PropertyListing>> {
  @override
  Future<List<PropertyListing>> build() {
    final repo = ref.watch(browseRepositoryProvider);
    final scope = ref.watch(_browseUserScopeProvider);
    return repo.getVacantProperties(
      excludeOwnerId: scope.id,
      userEmail: scope.email,
    );
  }

  Future<void> refresh() async {
    final scope = ref.read(_browseUserScopeProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      final repo = ref.read(browseRepositoryProvider);
      return repo.getVacantProperties(
        excludeOwnerId: scope.id,
        userEmail: scope.email,
      );
    });
  }
}

/// NID owner lookup. Keyed by the digits-only search text; the repo
/// returns [] unless it is exactly 17 digits, so this never fires
/// while the user is still typing an area name.
final ownerSearchProvider =
    FutureProvider.family<List<OwnerSummary>, String>((ref, digits) {
  return ref.watch(browseRepositoryProvider).searchOwnersByNid(digits);
});

final browseSearchQueryProvider = StateProvider<String>((ref) => '');
final browseAreaFilterProvider = StateProvider<String>((ref) => 'All');
final browseFavoritesProvider = StateProvider<Set<String>>((ref) => {});
