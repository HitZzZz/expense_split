/// Formats minor units (paise/cents) as e.g. "₹1,234.50".
String formatMoney(int minor, String currency) {
  final negative = minor < 0;
  final abs = minor.abs();
  final whole = (abs ~/ 100).toString();
  final frac = (abs % 100).toString().padLeft(2, '0');
  final grouped = whole.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return '${negative ? '-' : ''}$currency$grouped.$frac';
}

/// Parses user input like "12", "12.5" or "1,200.75" into minor units.
/// Returns null for invalid or non-positive amounts.
int? parseMoney(String input) {
  final text = input.replaceAll(',', '').trim();
  if (!RegExp(r'^\d+(\.\d{0,2})?$').hasMatch(text)) return null;
  final parts = text.split('.');
  final whole = int.parse(parts[0]);
  final frac = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
  final value = whole * 100 + int.parse(frac);
  return value > 0 ? value : null;
}
