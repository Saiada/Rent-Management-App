final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _bdNidRegex = RegExp(r'^(?:\d{10}|\d{13}|\d{17})$');

String? validateEmail(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Email address is required.';
  if (!_emailRegex.hasMatch(v)) return 'Enter a valid email address.';
  return null;
}

String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.length < 8 || !v.contains(RegExp(r'[0-9]'))) {
    return 'Use 8+ characters with at least one number.';
  }
  return null;
}

/// Validates Bangladesh NID lengths: 10-digit Smart Card, 13-digit, or 17-digit NID.
String? validateBdNid(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'NID number is required.';
  if (!_bdNidRegex.hasMatch(v)) {
    return 'Enter a valid 10, 13, or 17 digit Bangladesh NID number.';
  }
  return null;
}

String? validatePositiveBdt(String? value, {String label = 'Amount'}) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return '$label is required.';
  final parsed = int.tryParse(v);
  if (parsed == null || parsed <= 0) {
    return '$label must be a positive whole number in BDT.';
  }
  return null;
}

/// Enforces that one user cannot be both Owner and Tenant on the same apartment/lease.
String? validateDistinctParties({
  required String ownerId,
  required String tenantId,
}) {
  if (ownerId.trim().isNotEmpty &&
      ownerId.trim().toLowerCase() == tenantId.trim().toLowerCase()) {
    return 'The same user cannot be both Owner and Tenant for the same property.';
  }
  return null;
}
