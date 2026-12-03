/// Reusable form validators (return null when valid).
abstract final class Validators {
  static String? required(String? v, [String field = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$field is required' : null;

  static String? minLength(String? v, int min, [String field = 'This field']) {
    final r = required(v, field);
    if (r != null) return r;
    return v!.trim().length < min ? '$field must be at least $min characters' : null;
  }

  static String? email(String? v) {
    final r = required(v, 'Email');
    if (r != null) return r;
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v!.trim()) ? null : 'Enter a valid email';
  }

  /// Sign-in id: an email address or a mobile number (KT 6).
  static String? emailOrPhone(String? v) {
    final r = required(v, 'Email or mobile number');
    if (r != null) return r;
    if (v!.contains('@')) return email(v);
    return phone(v) == null ? null : 'Enter a valid email or mobile number';
  }

  /// 8-15 digits; spaces, dashes and a leading + are fine.
  static String? phone(String? v) {
    final r = required(v, 'Mobile number');
    if (r != null) return r;
    final digits = v!.replaceAll(RegExp(r'[^0-9]'), '');
    return RegExp(r'^\+?[0-9 ()-]+$').hasMatch(v.trim()) && digits.length >= 8 && digits.length <= 15 ? null : 'Enter a valid mobile number';
  }

  /// Positive whole-or-decimal rupee amount, e.g. "1250" or "1250.50".
  static String? amount(String? v) {
    final r = required(v, 'Amount');
    if (r != null) return r;
    final parsed = parseRupeesToPaise(v!);
    return (parsed == null || parsed <= 0) ? 'Enter a valid amount' : null;
  }

  static String? positiveInt(String? v, [String field = 'Quantity']) {
    final r = required(v, field);
    if (r != null) return r;
    final n = int.tryParse(v!.trim());
    return (n == null || n <= 0) ? '$field must be a positive number' : null;
  }
}

/// Parses "1250.5" -> 125050 paise without floating-point math.
int? parseRupeesToPaise(String input) {
  final s = input.trim().replaceAll(',', '');
  final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(s);
  if (m == null) return null;
  final rupees = int.parse(m.group(1)!);
  final frac = (m.group(2) ?? '').padRight(2, '0');
  return rupees * 100 + (frac.isEmpty ? 0 : int.parse(frac));
}
