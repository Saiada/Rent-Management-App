/// Formats an integer amount in BDT using South Asian lakh/thousand grouping,
/// e.g. `115000` -> `৳ 1,15,000`.
String formatBdt(int amount, {bool withSpace = true}) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    final lastThree = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final pairs = <String>[];
    for (int i = rest.length; i > 0; i -= 2) {
      final start = (i - 2).clamp(0, i);
      pairs.insert(0, rest.substring(start, i));
    }
    grouped = '${pairs.join(',')},$lastThree';
  }
  final prefix = withSpace ? '৳ ' : '৳';
  return negative ? '-$prefix$grouped' : '$prefix$grouped';
}

/// Safely computes 1–2 uppercase initials without throwing RangeError on short names.
String safeInitials(String name, {String fallback = 'U'}) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return fallback;
  if (parts.length == 1) {
    final word = parts.first;
    return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
  }
  return (parts.first[0] + parts.last[0]).toUpperCase();
}
