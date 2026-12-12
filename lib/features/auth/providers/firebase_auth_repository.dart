import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/constants/validators.dart';
import '../../../core/models/auth_models.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn();

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  Future<AppUser> _loadOrCreateUserDoc({
    required User firebaseUser,
    required AccountType defaultRole,
    String? overrideName,
    bool forceNewSetup = false,
  }) async {
    final ref = _userDoc(firebaseUser.uid);
    final snap = await ref.get();
    final email = firebaseUser.email ?? '';
    final displayName = (overrideName?.trim().isNotEmpty ?? false)
        ? overrideName!.trim()
        : (firebaseUser.displayName?.trim().isNotEmpty ?? false)
            ? firebaseUser.displayName!.trim()
            : email.split('@').first;

    if (!snap.exists || snap.data() == null) {
      final newUser = AppUser(
        id: firebaseUser.uid,
        fullName: displayName,
        email: email,
        accountType: defaultRole,
        roles: [defaultRole],
        profileSetupComplete: false,
      );
      await ref.set({
        ...newUser.toJson(),
        'nidNumber': '',
        'nidStatus': 'not_submitted',
        'createdAtMillis': DateTime.now().millisecondsSinceEpoch,
        'updatedAtMillis': DateTime.now().millisecondsSinceEpoch,
      });
      return newUser;
    }

    final existing = AppUser.fromJson({...snap.data()!, 'id': firebaseUser.uid});
    final updatedRoles = List<AccountType>.from(existing.effectiveRoles);
    if (!updatedRoles.contains(defaultRole)) {
      updatedRoles.add(defaultRole);
    }

    final updated = existing.copyWith(
      accountType: defaultRole,
      roles: updatedRoles,
      profileSetupComplete:
          forceNewSetup ? false : existing.profileSetupComplete,
    );

    await ref.set({
      'accountType': updated.accountType.name,
      'roles': updated.effectiveRoles.map((r) => r.name).toList(),
      'updatedAtMillis': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));

    return updated;
  }

  @override
  Future<AppUser?> getPersistedUser() async {
    final current = _auth.currentUser;
    if (current == null) return null;
    final snap = await _userDoc(current.uid).get();
    if (!snap.exists || snap.data() == null) {
      return _loadOrCreateUserDoc(
        firebaseUser: current,
        defaultRole: AccountType.tenant,
      );
    }
    return AppUser.fromJson({...snap.data()!, 'id': current.uid});
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
    AccountType? accountType,
  }) async {
    final emailErr = validateEmail(email);
    if (emailErr != null) throw Exception(emailErr);
    if (password.isEmpty) throw Exception('Enter your password.');

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) throw Exception('Sign-in failed. Please try again.');
      return await _loadOrCreateUserDoc(
        firebaseUser: user,
        defaultRole: accountType ?? AccountType.tenant,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? 'Authentication failed.');
    }
  }

  @override
  Future<AppUser> createAccount({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
  }) async {
    if (fullName.trim().isEmpty) throw Exception('Enter your full name.');
    final emailErr = validateEmail(email);
    if (emailErr != null) throw Exception(emailErr);
    final passErr = validatePassword(password);
    if (passErr != null) throw Exception(passErr);

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) throw Exception('Registration failed.');
      await user.updateDisplayName(fullName.trim());
      return await _loadOrCreateUserDoc(
        firebaseUser: user,
        defaultRole: accountType,
        overrideName: fullName.trim(),
        forceNewSetup: true,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? 'Could not create account.');
    }
  }

  @override
  Future<AppUser> signInWithGoogle({
    required String email,
    required String fullName,
    required bool isSignIn,
    AccountType? accountType,
  }) async {
    final googleAccount = await _googleSignIn.signIn();
    if (googleAccount == null) {
      throw Exception('Google sign-in was cancelled.');
    }
    final googleAuth = await googleAccount.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    try {
      final userCred = await _auth.signInWithCredential(credential);
      final user = userCred.user;
      if (user == null) throw Exception('Google sign-in failed.');
      return await _loadOrCreateUserDoc(
        firebaseUser: user,
        defaultRole: accountType ?? AccountType.tenant,
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message ?? 'Google authentication failed.');
    }
  }

  @override
  Future<String> sendPasswordResetCode({required String email}) async {
    final emailErr = validateEmail(email);
    if (emailErr != null) throw Exception(emailErr);
    await _auth.sendPasswordResetEmail(email: email.trim());
    return 'EMAIL_SENT';
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    // Firebase sends a reset link email via sendPasswordResetEmail;
    // in-app code confirmation is only used by MockAuthRepository.
    await sendPasswordResetCode(email: email);
  }

  @override
  Future<AppUser> saveNidInfo({required NidInfo nid}) async {
    final current = _auth.currentUser;
    if (current == null) throw Exception('No signed-in user.');
    final nidErr = validateBdNid(nid.nidNumber);
    if (nidErr != null) throw Exception(nidErr);

    final ref = _userDoc(current.uid);
    await ref.set({
      'nid': nid.toJson(),
      'nidNumber': nid.nidNumber.trim(),
      'nidStatus': 'submitted',
      'profileSetupComplete': true,
      'updatedAtMillis': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));

    final updated = await getPersistedUser();
    if (updated == null) throw Exception('Unable to reload user profile.');
    return updated;
  }

  @override
  Future<AppUser> switchActiveRole({required AccountType role}) async {
    final current = _auth.currentUser;
    if (current == null) throw Exception('No signed-in user.');

    await _userDoc(current.uid).set({
      'accountType': role.name,
      'roles': FieldValue.arrayUnion([role.name]),
      'updatedAtMillis': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));

    final updated = await getPersistedUser();
    if (updated == null) throw Exception('Unable to switch role.');
    return updated;
  }

  @override
  Future<void> clearProfileData() async {
    final current = _auth.currentUser;
    if (current == null) return;
    await _userDoc(current.uid).set({
      'profileSetupComplete': false,
      'nid': null,
      'nidNumber': '',
      'nidStatus': 'not_submitted',
      'updatedAtMillis': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Ignore if Google Sign-In wasn't used for this session.
    }
    await _auth.signOut();
  }
}
