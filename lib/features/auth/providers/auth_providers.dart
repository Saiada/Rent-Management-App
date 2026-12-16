import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/auth_models.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../../core/services/runtime_env.dart';
import 'auth_repository.dart';
import 'firebase_auth_repository.dart';

// UPDATED SECTION (Mini Phase 3.1 - Use FirebaseAuthRepository when Firebase is active; MockAuthRepository in tests)
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (!isFlutterTest && FirebaseBootstrap.isReady) {
    return FirebaseAuthRepository();
  }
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

  // NEW UPDATE (Phone Number Collection & Persistence)
  Future<String?> updatePhoneNumber(String phone) =>
      _run((repo) => repo.updatePhoneNumber(phone: phone));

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
    String phone = '',
  }) =>
      _run((repo) => repo.createAccount(
            fullName: fullName,
            email: email,
            password: password,
            accountType: accountType,
            phone: phone,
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
