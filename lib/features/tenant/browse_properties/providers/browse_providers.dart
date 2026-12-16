import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/demo_account.dart';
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
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  @override
  Future<List<PropertyListing>> build() {
    final repo = ref.watch(browseRepositoryProvider);
    final scope = ref.watch(_browseUserScopeProvider);
    _sub?.cancel();
    if (!isFlutterTest &&
        FirebaseBootstrap.isReady &&
        !isDemoAccount(scope.email)) {
      _sub = FirebaseFirestore.instance
          .collection('properties')
          .snapshots()
          .listen((_) async {
        try {
          final latest = await repo.getVacantProperties(
            excludeOwnerId: scope.id,
            userEmail: scope.email,
          );
          state = AsyncData(latest);
        } catch (_) {}
      });
      ref.onDispose(() => _sub?.cancel());
    }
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

// Unified persisted wishlist shared across Browse Properties and Property Detail
class WishlistNotifier extends Notifier<Set<String>> {
  String _currentKey = 'rentley_wishlist_guest';

  @override
  Set<String> build() {
    final scope = ref.watch(_browseUserScopeProvider);
    final key = scope.id.trim().isNotEmpty
        ? 'rentley_wishlist_${scope.id.trim()}'
        : 'rentley_wishlist_guest';
    _currentKey = key;
    Future.microtask(() => _loadFromPrefs(key));
    return const <String>{};
  }

  Future<void> _loadFromPrefs(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(key) ?? const <String>[];
      if (_currentKey == key) {
        state = saved.toSet();
      }
    } catch (_) {}
  }

  Future<bool> toggle(String propertyId) async {
    final updated = {...state};
    final added = !updated.contains(propertyId);
    if (added) {
      updated.add(propertyId);
    } else {
      updated.remove(propertyId);
    }
    state = updated;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_currentKey, updated.toList());
    } catch (_) {}
    return added;
  }
}

final wishlistProvider = NotifierProvider<WishlistNotifier, Set<String>>(
  WishlistNotifier.new,
);

final browseFavoritesProvider = wishlistProvider;
