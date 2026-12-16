enum AccountType { tenant, propertyOwner }

class NidInfo {
  final String nidNumber;
  final String fullName;
  final String fatherName;
  final DateTime? dateOfBirth;
  final String frontImagePath;
  final String backImagePath;
  // NEW UPDATE (Mini Phase 4.1 - Present Address from NID Back Side)
  final String address;

  const NidInfo({
    required this.nidNumber,
    required this.fullName,
    required this.fatherName,
    this.dateOfBirth,
    required this.frontImagePath,
    this.backImagePath = '',
    this.address = '',
  });

  factory NidInfo.fromJson(Map<String, dynamic> json) => NidInfo(
        nidNumber: json['nidNumber'] as String? ?? '',
        fullName: json['fullName'] as String? ?? '',
        fatherName: json['fatherName'] as String? ?? '',
        dateOfBirth: json['dateOfBirthMillis'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                json['dateOfBirthMillis'] as int),
        frontImagePath: json['frontImagePath'] as String? ?? '',
        backImagePath: json['backImagePath'] as String? ?? '',
        address: json['address'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'nidNumber': nidNumber,
        'fullName': fullName,
        'fatherName': fatherName,
        'dateOfBirthMillis': dateOfBirth?.millisecondsSinceEpoch,
        'frontImagePath': frontImagePath,
        'backImagePath': backImagePath,
        'address': address,
      };
}

class AppUser {
  final String id;
  final String fullName;
  final String email;
  final AccountType accountType;
  final List<AccountType> roles;
  final String phone;
  final double avgRating;
  final int ratingCount;
  final bool profileSetupComplete;
  final NidInfo? nid;
  final bool hasActiveLease;
  final String? activeLeaseTitle;
  final bool vacateNoticeSubmitted;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.accountType,
    List<AccountType>? roles,
    this.phone = '',
    this.avgRating = 0.0,
    this.ratingCount = 0,
    this.profileSetupComplete = false,
    this.nid,
    this.hasActiveLease = false,
    this.activeLeaseTitle,
    this.vacateNoticeSubmitted = false,
  }) : roles = roles ?? const [];

  /// Effective roles assigned to this single Firebase Auth identity.
  List<AccountType> get effectiveRoles =>
      roles.isEmpty ? <AccountType>[accountType] : roles;

  bool hasRole(AccountType role) => effectiveRoles.contains(role);

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final activeRole = AccountType.values.byName(
      json['accountType'] as String? ?? AccountType.tenant.name,
    );
    final rawRoles = (json['roles'] as List<dynamic>?)
            ?.map((e) => AccountType.values.byName(e as String))
            .toList() ??
        <AccountType>[activeRole];
    if (!rawRoles.contains(activeRole)) {
      rawRoles.add(activeRole);
    }

    return AppUser(
      id: json['id'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      accountType: activeRole,
      roles: rawRoles,
      phone: json['phone'] as String? ?? '',
      avgRating: (json['avgRating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      profileSetupComplete: json['profileSetupComplete'] as bool? ?? false,
      nid: json['nid'] == null
          ? null
          : NidInfo.fromJson(json['nid'] as Map<String, dynamic>),
      hasActiveLease: json['hasActiveLease'] as bool? ?? false,
      activeLeaseTitle: json['activeLeaseTitle'] as String?,
      vacateNoticeSubmitted: json['vacateNoticeSubmitted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'accountType': accountType.name,
        'roles': effectiveRoles.map((r) => r.name).toList(),
        'phone': phone,
        'avgRating': avgRating,
        'ratingCount': ratingCount,
        'profileSetupComplete': profileSetupComplete,
        'nid': nid?.toJson(),
        'hasActiveLease': hasActiveLease,
        'activeLeaseTitle': activeLeaseTitle,
        'vacateNoticeSubmitted': vacateNoticeSubmitted,
      };

  AppUser copyWith({
    String? id,
    String? fullName,
    AccountType? accountType,
    List<AccountType>? roles,
    String? phone,
    double? avgRating,
    int? ratingCount,
    bool? profileSetupComplete,
    NidInfo? nid,
    bool? hasActiveLease,
    String? activeLeaseTitle,
    bool? vacateNoticeSubmitted,
  }) {
    final nextRole = accountType ?? this.accountType;
    final nextRoles = List<AccountType>.from(roles ?? effectiveRoles);
    if (!nextRoles.contains(nextRole)) {
      nextRoles.add(nextRole);
    }
    return AppUser(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email,
      accountType: nextRole,
      roles: nextRoles,
      phone: phone ?? this.phone,
      avgRating: avgRating ?? this.avgRating,
      ratingCount: ratingCount ?? this.ratingCount,
      profileSetupComplete: profileSetupComplete ?? this.profileSetupComplete,
      nid: nid ?? this.nid,
      hasActiveLease: hasActiveLease ?? this.hasActiveLease,
      activeLeaseTitle: activeLeaseTitle ?? this.activeLeaseTitle,
      vacateNoticeSubmitted:
          vacateNoticeSubmitted ?? this.vacateNoticeSubmitted,
    );
  }
}

enum AuthStatus { unknown, unauthenticated, authenticated }

class AuthState {
  final AuthStatus status;
  final AppUser? user;

  const AuthState._(this.status, this.user);

  factory AuthState.unknown() => const AuthState._(AuthStatus.unknown, null);
  factory AuthState.unauthenticated() =>
      const AuthState._(AuthStatus.unauthenticated, null);
  factory AuthState.authenticated(AppUser user) =>
      AuthState._(AuthStatus.authenticated, user);
}
