import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/demo_account.dart';
import '../../../core/constants/validators.dart';
import '../../../core/models/auth_models.dart';
import 'auth_repository.dart';

// NEW UPDATE (Mini Phase 3.1 - Real Firebase Auth & Single-UID Dual-Role users/{uid} Persistence)
class FirebaseAuthRepository implements AuthRepository {
  static const String firebaseEmailLinkSentinel = 'FIREBASE_EMAIL_LINK';
  static const String _kProfileCacheKey = 'fb_user_profile_cache_v1';

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;
  final GoogleSignIn? _googleSignInOverride;
  final MockAuthRepository _demoFallback;

  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
    MockAuthRepository? demoFallback,
  })  : _authOverride = auth,
        _firestoreOverride = firestore,
        _googleSignInOverride = googleSignIn,
        _demoFallback = demoFallback ?? MockAuthRepository();

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;
  GoogleSignIn get _googleSignIn => _googleSignInOverride ?? GoogleSignIn();

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  Future<void> _saveProfileCache(AppUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kProfileCacheKey);
      final map = raw == null || raw.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(raw) as Map<String, dynamic>);
      final encoded = user.toJson();
      if (user.id.isNotEmpty) {
        map['uid:${user.id}'] = encoded;
      }
      final emailKey = user.email.trim().toLowerCase();
      if (emailKey.isNotEmpty) {
        map['email:$emailKey'] = encoded;
      }
      await prefs.setString(_kProfileCacheKey, jsonEncode(map));
    } catch (_) {
      // Cache failure is non-fatal.
    }
  }

  Future<AppUser?> _loadProfileCache({
    required String uid,
    required String email,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kProfileCacheKey);
      if (raw == null || raw.isEmpty) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final byUid = map['uid:$uid'];
      if (byUid is Map<String, dynamic>) {
        return AppUser.fromJson(byUid);
      }
      final emailKey = email.trim().toLowerCase();
      if (emailKey.isNotEmpty) {
        final byEmail = map['email:$emailKey'];
        if (byEmail is Map<String, dynamic>) {
          return AppUser.fromJson(byEmail);
        }
      }
    } catch (_) {
      // Cache read failure is non-fatal.
    }
    return null;
  }

  void _validateEmail(String email) {
    if (!email.contains('@') || !email.contains('.')) {
      throw Exception('Enter a valid email address.');
    }
  }

  void _validatePassword(String password) {
    if (password.length < 8 || !password.contains(RegExp(r'[0-9]'))) {
      throw Exception('Use 8+ characters with at least one number.');
    }
  }

  Exception _mapFirebaseAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' =>
        Exception('Incorrect email or password. Please check and try again.'),
      'invalid-email' => Exception('Enter a valid email address.'),
      'email-already-in-use' =>
        Exception('An account with this email already exists.'),
      'weak-password' =>
        Exception('Use 8+ characters with at least one number.'),
      'user-disabled' =>
        Exception('This account has been disabled. Contact support.'),
      'too-many-requests' =>
        Exception('Too many attempts. Please wait a moment and try again.'),
      'network-request-failed' =>
        Exception('Network error. Check your internet connection.'),
      'operation-not-allowed' =>
        Exception('This sign-in method is not enabled in Firebase Console.'),
      _ => Exception(e.message ?? 'Authentication failed. Please try again.'),
    };
  }

  Future<AppUser> _loadOrCreateProfile(
    User fbUser, {
    AccountType? preferredRole,
    String? fallbackName,
    bool forcePreferredRole = false,
  }) async {
    final docRef = _userDoc(fbUser.uid);
    final email = fbUser.email ?? '';
    final cached = await _loadProfileCache(uid: fbUser.uid, email: email);

    try {
      final snap = await docRef.get();
      if (snap.exists && snap.data() != null) {
        final data = Map<String, dynamic>.from(snap.data()!);
        data['id'] = fbUser.uid;
        if ((data['email'] as String? ?? '').isEmpty && email.isNotEmpty) {
          data['email'] = email;
        }
        var user = AppUser.fromJson(data);
        final resolvedName = user.fullName.trim().isNotEmpty
            ? user.fullName.trim()
            : ((fbUser.displayName ?? '').trim().isNotEmpty
                ? fbUser.displayName!.trim()
                : ((cached?.fullName ?? '').trim().isNotEmpty
                    ? cached!.fullName.trim()
                    : ((fallbackName ?? '').trim().isNotEmpty
                        ? fallbackName!.trim()
                        : (email.isNotEmpty
                            ? email.split('@').first
                            : 'Rentley User'))));
        final needsNameRepair = user.fullName.trim().isEmpty;
        if (needsNameRepair) {
          user = user.copyWith(fullName: resolvedName);
        }
        if (forcePreferredRole &&
            preferredRole != null &&
            user.accountType != preferredRole) {
          user = user.copyWith(accountType: preferredRole);
          await docRef.set({
            if (needsNameRepair) 'fullName': user.fullName,
            'accountType': user.accountType.name,
            'roles': user.effectiveRoles.map((r) => r.name).toList(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } else if (needsNameRepair) {
          await docRef.set({
            'fullName': user.fullName,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
        await _saveProfileCache(user);
        return user;
      }
    } catch (_) {
      // Fall back to local cache + FirebaseAuth profile if Firestore is unavailable.
    }

    final name = (cached?.fullName ?? '').trim().isNotEmpty
        ? cached!.fullName.trim()
        : ((fbUser.displayName ?? '').trim().isNotEmpty
            ? fbUser.displayName!.trim()
            : ((fallbackName ?? '').trim().isNotEmpty
                ? fallbackName!.trim()
                : (email.isNotEmpty ? email.split('@').first : 'Rentley User')));
    final role = preferredRole ?? cached?.accountType ?? AccountType.tenant;
    final created = (cached != null)
        ? cached.copyWith(
            fullName: name,
            accountType: role,
          )
        : AppUser(
            id: fbUser.uid,
            fullName: name,
            email: email,
            accountType: role,
            roles: [role],
            profileSetupComplete: false,
          );
    try {
      await docRef.set({
        ...created.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Non-fatal if Firestore rules/network temporarily reject.
    }
    await _saveProfileCache(created);
    return created;
  }

  @override
  Future<AppUser?> getPersistedUser() async {
    final fbUser = _auth.currentUser;
    if (fbUser != null) {
      return _loadOrCreateProfile(fbUser);
    }
    final demoUser = await _demoFallback.getPersistedUser();
    if (demoUser != null && isDemoAccount(demoUser.email)) {
      return demoUser;
    }
    return null;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
    AccountType? accountType,
  }) async {
    final trimmed = email.trim();
    _validateEmail(trimmed);
    if (password.isEmpty) throw Exception('Enter your password.');

    if (isDemoAccount(trimmed)) {
      return _demoFallback.signIn(
        email: trimmed,
        password: password,
        accountType: accountType,
      );
    }

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: trimmed,
        password: password,
      );
      final fbUser = cred.user;
      if (fbUser == null) {
        throw Exception('Unable to sign in right now. Please try again.');
      }
      return await _loadOrCreateProfile(
        fbUser,
        preferredRole: accountType,
        forcePreferredRole: accountType != null,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  @override
  Future<AppUser> createAccount({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
    String phone = '',
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim();
    if (trimmedName.isEmpty) throw Exception('Enter your full name.');
    _validateEmail(trimmedEmail);
    _validatePassword(password);
    var normalizedPhone = '';
    if (phone.trim().isNotEmpty) {
      final phoneError = validateBdPhone(phone);
      if (phoneError != null) throw Exception(phoneError);
      normalizedPhone = normalizeBdPhone(phone);
    }

    if (isDemoAccount(trimmedEmail)) {
      return _demoFallback.createAccount(
        fullName: trimmedName,
        email: trimmedEmail,
        password: password,
        accountType: accountType,
        phone: normalizedPhone,
      );
    }

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
      final fbUser = cred.user;
      if (fbUser == null) {
        throw Exception('Account creation failed. Please try again.');
      }
      await fbUser.updateDisplayName(trimmedName);
      try {
        await fbUser.reload();
      } catch (_) {}
      final user = AppUser(
        id: fbUser.uid,
        fullName: trimmedName,
        email: trimmedEmail,
        accountType: accountType,
        roles: [accountType],
        phone: normalizedPhone,
        profileSetupComplete: false,
      );
      await _saveProfileCache(user);
      try {
        await _userDoc(fbUser.uid).set({
          ...user.toJson(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {
        // Local profile cache keeps the registered name & phone even if Firestore is offline.
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  @override
  Future<AppUser> signInWithGoogle({
    required String email,
    required String fullName,
    required bool isSignIn,
    AccountType? accountType,
  }) async {
    if (email.trim().isNotEmpty && isDemoAccount(email)) {
      return _demoFallback.signInWithGoogle(
        email: email,
        fullName: fullName,
        isSignIn: isSignIn,
        accountType: accountType,
      );
    }

    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Google sign-in was cancelled.');
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCred = await _auth.signInWithCredential(credential);
      final fbUser = userCred.user;
      if (fbUser == null) {
        throw Exception('Google authentication failed.');
      }
      return await _loadOrCreateProfile(
        fbUser,
        preferredRole: accountType,
        fallbackName: googleUser.displayName ?? fullName,
        forcePreferredRole: accountType != null,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  @override
  Future<String> sendPasswordResetCode({required String email}) async {
    final trimmed = email.trim();
    _validateEmail(trimmed);
    if (isDemoAccount(trimmed)) {
      return _demoFallback.sendPasswordResetCode(email: trimmed);
    }
    try {
      await _auth.sendPasswordResetEmail(email: trimmed);
      return firebaseEmailLinkSentinel;
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthError(e);
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    if (isDemoAccount(email)) {
      return _demoFallback.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
      );
    }
    throw Exception('Use the password reset link sent to your email address.');
  }

  @override
  Future<AppUser> saveNidInfo({required NidInfo nid}) async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      return _demoFallback.saveNidInfo(nid: nid);
    }
    final current = await _loadOrCreateProfile(fbUser);
    final syncedName = nid.fullName.trim().isNotEmpty
        ? nid.fullName.trim()
        : current.fullName;
    final updated = current.copyWith(
      fullName: syncedName,
      profileSetupComplete: true,
      nid: nid,
    );
    await _saveProfileCache(updated);
    try {
      await _userDoc(fbUser.uid).set({
        ...updated.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
    if (syncedName.isNotEmpty) {
      await fbUser.updateDisplayName(syncedName);
    }
    return updated;
  }

  @override
  Future<AppUser> updateProfileName({required String fullName}) async {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) {
      throw Exception('Full name cannot be empty.');
    }
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      return _demoFallback.updateProfileName(fullName: trimmed);
    }
    final current = await _loadOrCreateProfile(fbUser);
    final updatedNid = current.nid == null
        ? null
        : NidInfo(
            nidNumber: current.nid!.nidNumber,
            fullName: trimmed,
            fatherName: current.nid!.fatherName,
            dateOfBirth: current.nid!.dateOfBirth,
            frontImagePath: current.nid!.frontImagePath,
            backImagePath: current.nid!.backImagePath,
            address: current.nid!.address,
          );
    final updated = current.copyWith(
      fullName: trimmed,
      nid: updatedNid,
    );
    await _saveProfileCache(updated);
    try {
      await _userDoc(fbUser.uid).set({
        'fullName': updated.fullName,
        'nid': updated.nid?.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
    await fbUser.updateDisplayName(trimmed);
    return updated;
  }

  // NEW UPDATE (Phone Number Collection & Firestore users/{uid} Persistence)
  @override
  Future<AppUser> updatePhoneNumber({required String phone}) async {
    final err = validateBdPhone(phone);
    if (err != null) throw Exception(err);
    final normalized = normalizeBdPhone(phone);
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      return _demoFallback.updatePhoneNumber(phone: normalized);
    }
    final current = await _loadOrCreateProfile(fbUser);
    final updated = current.copyWith(phone: normalized);
    await _saveProfileCache(updated);
    try {
      await _userDoc(fbUser.uid).set({
        'phone': normalized,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
    return updated;
  }

  @override
  Future<AppUser> switchActiveRole({required AccountType role}) async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      return _demoFallback.switchActiveRole(role: role);
    }
    final current = await _loadOrCreateProfile(fbUser);
    final updated = current.copyWith(accountType: role);
    await _saveProfileCache(updated);
    try {
      await _userDoc(fbUser.uid).set({
        'accountType': updated.accountType.name,
        'roles': updated.effectiveRoles.map((r) => r.name).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
    return updated;
  }

  @override
  Future<void> clearProfileData() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      await _demoFallback.clearProfileData();
      return;
    }
    await _userDoc(fbUser.uid).set({
      'profileSetupComplete': false,
      'nid': null,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> signOut() async {
    await _demoFallback.signOut();
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Ignore if not signed in via Google.
    }
    await _auth.signOut();
  }
}
