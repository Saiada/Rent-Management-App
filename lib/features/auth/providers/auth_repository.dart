import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/validators.dart';
import '../../../core/models/auth_models.dart';

abstract class AuthRepository {
  Future<AppUser?> getPersistedUser();
  Future<AppUser> signIn({
    required String email,
    required String password,
    AccountType? accountType,
  });
  Future<AppUser> createAccount({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
    String phone = '',
  });
  Future<AppUser> signInWithGoogle({
    required String email,
    required String fullName,
    required bool isSignIn,
    AccountType? accountType,
  });
  Future<String> sendPasswordResetCode({required String email});
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });
  Future<AppUser> saveNidInfo({required NidInfo nid});
  // NEW UPDATE (Feedback #1 - Editable Profile Name synced across UI)
  Future<AppUser> updateProfileName({required String fullName});
  // NEW UPDATE (Phone Number Collection & Persistence)
  Future<AppUser> updatePhoneNumber({required String phone});
  Future<AppUser> switchActiveRole({required AccountType role});
  Future<void> clearProfileData();
  Future<void> signOut();
}

class MockAuthRepository implements AuthRepository {
  static const _kEmail = 'auth_email';
  static const _kName = 'auth_name';
  static const _kPhone = 'auth_phone';
  static const _kType = 'auth_account_type';
  static const _kRoles = 'auth_roles';
  static const _kProfileDone = 'auth_profile_setup_complete';
  static const _kNid = 'auth_nid_json';
  // NEW UPDATE (Preserve Registered Account Profile Across Sign Out / Sign In)
  static const _kAccountsByEmail = 'auth_accounts_by_email_v1';

  final _resetCodes = <String, String>{};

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

  Future<void> _saveToDirectory(SharedPreferences prefs, AppUser user) async {
    final emailKey = user.email.trim().toLowerCase();
    if (emailKey.isEmpty) return;
    final raw = prefs.getString(_kAccountsByEmail);
    final map = raw == null || raw.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(raw) as Map<String, dynamic>);
    map[emailKey] = user.toJson();
    await prefs.setString(_kAccountsByEmail, jsonEncode(map));
  }

  Future<AppUser?> _loadFromDirectory(String email) async {
    final emailKey = email.trim().toLowerCase();
    if (emailKey.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAccountsByEmail);
    if (raw == null || raw.isEmpty) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final entry = map[emailKey];
    if (entry is Map<String, dynamic>) {
      return AppUser.fromJson(entry);
    }
    return null;
  }

  Future<void> _persist(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kEmail, user.email);
    await prefs.setString(_kName, user.fullName);
    await prefs.setString(_kPhone, user.phone);
    await prefs.setString(_kType, user.accountType.name);
    await prefs.setStringList(
      _kRoles,
      user.effectiveRoles.map((r) => r.name).toList(),
    );
    await prefs.setBool(_kProfileDone, user.profileSetupComplete);
    await prefs.setString(_kNid, jsonEncode(user.nid?.toJson() ?? const {}));
    await _saveToDirectory(prefs, user);
  }

  @override
  Future<AppUser?> getPersistedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_kEmail);
    if (email == null) return null;
    final nidJson = prefs.getString(_kNid);
    final activeRole = AccountType.values.byName(
      prefs.getString(_kType) ?? AccountType.tenant.name,
    );
    final rawRoles = prefs.getStringList(_kRoles);
    final roles = rawRoles
            ?.map((r) => AccountType.values.byName(r))
            .toList() ??
        <AccountType>[activeRole];
    return AppUser(
      id: email,
      fullName: prefs.getString(_kName) ?? email.split('@').first,
      email: email,
      accountType: activeRole,
      roles: roles,
      phone: prefs.getString(_kPhone) ?? '',
      profileSetupComplete: prefs.getBool(_kProfileDone) ?? false,
      nid: (nidJson == null || nidJson == '{}')
          ? null
          : NidInfo.fromJson(jsonDecode(nidJson) as Map<String, dynamic>),
    );
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
    AccountType? accountType,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final trimmed = email.trim();
    _validateEmail(trimmed);
    if (password.isEmpty) throw Exception('Enter your password.');

    final existingUser = await getPersistedUser();
    final savedUser =
        (existingUser != null &&
                existingUser.email.trim().toLowerCase() == trimmed.toLowerCase())
            ? existingUser
            : await _loadFromDirectory(trimmed);

    if (savedUser != null) {
      final updated = savedUser.copyWith(
        accountType: accountType ?? savedUser.accountType,
        profileSetupComplete: true,
      );
      await _persist(updated);
      return updated;
    }

    final role = accountType ?? AccountType.tenant;
    final user = AppUser(
      id: trimmed,
      fullName: trimmed.split('@').first,
      email: trimmed,
      accountType: role,
      roles: [role],
      profileSetupComplete: true,
    );
    await _persist(user);
    return user;
  }

  @override
  Future<AppUser> createAccount({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
    String phone = '',
  }) async {
    await Future.delayed(const Duration(milliseconds: 700));
    if (fullName.trim().isEmpty) throw Exception('Enter your full name.');
    _validateEmail(email.trim());
    _validatePassword(password);
    var normalizedPhone = '';
    if (phone.trim().isNotEmpty) {
      final phoneError = validateBdPhone(phone);
      if (phoneError != null) throw Exception(phoneError);
      normalizedPhone = normalizeBdPhone(phone);
    }

    final user = AppUser(
      id: email.trim(),
      fullName: fullName.trim(),
      email: email.trim(),
      accountType: accountType,
      roles: [accountType],
      phone: normalizedPhone,
      profileSetupComplete: false,
    );
    await _persist(user);
    return user;
  }

  @override
  Future<AppUser> signInWithGoogle({
    required String email,
    required String fullName,
    required bool isSignIn,
    AccountType? accountType,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));

    final existingUser = await getPersistedUser();
    final role = accountType ?? AccountType.tenant;

    if (isSignIn) {
      final savedUser = (existingUser != null &&
              existingUser.email.trim().toLowerCase() ==
                  email.trim().toLowerCase())
          ? existingUser
          : await _loadFromDirectory(email);
      if (savedUser != null) {
        final updated = savedUser.copyWith(
          accountType: accountType ?? savedUser.accountType,
          profileSetupComplete: true,
        );
        await _persist(updated);
        return updated;
      }
      final user = AppUser(
        id: email,
        fullName: fullName,
        email: email,
        accountType: role,
        roles: [role],
        profileSetupComplete: true,
      );
      await _persist(user);
      return user;
    } else {
      final user = AppUser(
        id: email,
        fullName: fullName,
        email: email,
        accountType: role,
        roles: [role],
        profileSetupComplete: false,
      );
      await _persist(user);
      return user;
    }
  }

  @override
  Future<String> sendPasswordResetCode({required String email}) async {
    await Future.delayed(const Duration(milliseconds: 600));
    _validateEmail(email.trim());
    const code = '123456';
    _resetCodes[email.trim()] = code;
    return code;
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));
    if (_resetCodes[email.trim()] != code.trim()) {
      throw Exception('Invalid or expired code.');
    }
    _validatePassword(newPassword);
    _resetCodes.remove(email.trim());
  }

  @override
  Future<AppUser> saveNidInfo({required NidInfo nid}) async {
    await Future.delayed(const Duration(milliseconds: 800));
    final current = await getPersistedUser();
    if (current == null) throw Exception('No signed-in user.');
    // UPDATED SECTION (Feedback #1 - Sync profile fullName from confirmed NID name)
    final syncedName = nid.fullName.trim().isNotEmpty
        ? nid.fullName.trim()
        : current.fullName;
    final updated = current.copyWith(
      fullName: syncedName,
      profileSetupComplete: true,
      nid: nid,
    );
    await _persist(updated);
    return updated;
  }

  // NEW UPDATE (Feedback #1 - Edit Profile Name synced everywhere)
  @override
  Future<AppUser> updateProfileName({required String fullName}) async {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) {
      throw Exception('Full name cannot be empty.');
    }
    final current = await getPersistedUser();
    if (current == null) throw Exception('No signed-in user.');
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
    await _persist(updated);
    return updated;
  }

  // NEW UPDATE (Phone Number Collection & Persistence)
  @override
  Future<AppUser> updatePhoneNumber({required String phone}) async {
    final err = validateBdPhone(phone);
    if (err != null) throw Exception(err);
    final normalized = normalizeBdPhone(phone);
    final current = await getPersistedUser();
    if (current == null) throw Exception('No signed-in user.');
    final updated = current.copyWith(phone: normalized);
    await _persist(updated);
    return updated;
  }

  @override
  Future<AppUser> switchActiveRole({required AccountType role}) async {
    final current = await getPersistedUser();
    if (current == null) throw Exception('No signed-in user.');
    final updated = current.copyWith(accountType: role);
    await _persist(updated);
    return updated;
  }

  @override
  Future<void> clearProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kProfileDone);
    await prefs.remove(_kNid);
  }

  @override
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kEmail);
    await prefs.remove(_kName);
    await prefs.remove(_kPhone);
    await prefs.remove(_kType);
    await prefs.remove(_kRoles);
    await prefs.remove(_kProfileDone);
    await prefs.remove(_kNid);
  }
}
