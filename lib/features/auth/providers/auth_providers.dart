import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/auth_models.dart';
import 'auth_repository.dart';

// TODO(Phase 3 - Member 3): Swap MockAuthRepository for FirebaseAuthRepository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return MockAuthRepository();
});

/// Tracks in-flight auth mutations without putting [authStateProvider] into
/// AsyncLoading/AsyncError (which previously unmounted MaterialApp.router).
final authBusyProvider = StateProvider<bool>((ref) => false);

final authStateProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final user = await ref.watch(authRepositoryProvider).getPersistedUser();
    return user != null
        ? AuthState.authenticated(user)
        : AuthState.unauthenticated();
  }

  Future<String?> _run(Future<AppUser> Function(AuthRepository repo) action) async {
    ref.read(authBusyProvider.notifier).state = true;
    try {
      final user = await action(ref.read(authRepositoryProvider));
      state = AsyncData(AuthState.authenticated(user));
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      ref.read(authBusyProvider.notifier).state = false;
    }
  }

  Future<String?> saveNid(NidInfo nid) =>
      _run((repo) => repo.saveNidInfo(nid: nid));

  // NEW UPDATE (Feedback #1 - Edit Profile Name)
  Future<String?> updateProfileName(String fullName) =>
      _run((repo) => repo.updateProfileName(fullName: fullName));

  Future<String?> signIn({
    required String email,
    required String password,
    AccountType? accountType,
  }) =>
      _run((repo) => repo.signIn(
            email: email,
            password: password,
            accountType: accountType,
          ));

  Future<String?> createAccount({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
  }) =>
      _run((repo) => repo.createAccount(
            fullName: fullName,
            email: email,
            password: password,
            accountType: accountType,
          ));

  Future<String?> signInWithGoogle({
    required String email,
    required String fullName,
    required bool isSignIn,
    AccountType? accountType,
  }) =>
      _run((repo) => repo.signInWithGoogle(
            email: email,
            fullName: fullName,
            isSignIn: isSignIn,
            accountType: accountType,
          ));

  Future<String?> switchRole(AccountType role) =>
      _run((repo) => repo.switchActiveRole(role: role));

  Future<String?> enableRole(AccountType role) =>
      _run((repo) => repo.switchActiveRole(role: role));

  Future<void> signOut() async {
    ref.read(authBusyProvider.notifier).state = true;
    try {
      await ref.read(authRepositoryProvider).signOut();
      state = AsyncData(AuthState.unauthenticated());
    } finally {
      ref.read(authBusyProvider.notifier).state = false;
    }
  }
}
