/// Builds an E.164 number ("+919876543210") from a country code and the
/// number the user typed. Returns null if it doesn't look valid.
String? normalizePhone(String countryCode, String input) {
  final cc = countryCode.replaceAll(RegExp(r'[^0-9]'), '');
  var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (cc.isEmpty || digits.isEmpty) return null;
  // People often type the leading 0 or repeat the country code.
  if (digits.startsWith('0')) digits = digits.substring(1);
  if (digits.length > 10 && digits.startsWith(cc)) {
    digits = digits.substring(cc.length);
  }
  if (cc == '91' && !RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) return null;
  final total = cc.length + digits.length;
  if (total < 8 || total > 15) return null;
  return '+$cc$digits';
}

/// "+919876543210" -> "+91 98765 43210" (Indian numbers), else unchanged.
String prettyPhone(String e164) {
  final m = RegExp(r'^\+91(\d{5})(\d{5})$').firstMatch(e164);
  return m == null ? e164 : '+91 ${m[1]} ${m[2]}';
}
