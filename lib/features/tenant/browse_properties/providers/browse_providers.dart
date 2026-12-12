import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/browse_properties_models.dart';
import '../../../../core/models/owner_models.dart';
import 'browse_repository.dart';

// When Firebase is ready: swap MockBrowseRepository for
// FirebaseBrowseRepository here. That is the ONLY change needed.
final browseRepositoryProvider = Provider<BrowseRepository>((ref) {
  return MockBrowseRepository();
});

final browsePropertiesProvider =
    AsyncNotifierProvider<BrowsePropertiesNotifier, List<PropertyListing>>(
  BrowsePropertiesNotifier.new,
);

class BrowsePropertiesNotifier extends AsyncNotifier<List<PropertyListing>> {
  @override
  Future<List<PropertyListing>> build() {
    final repo = ref.watch(browseRepositoryProvider);
    return repo.getVacantProperties();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      final repo = ref.read(browseRepositoryProvider);
      return repo.getVacantProperties();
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