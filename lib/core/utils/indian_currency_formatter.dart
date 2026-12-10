import 'package:flutter/services.dart';

/// Formats a numeric string using Indian grouping (e.g. `150000` -> `1,50,000`).
String formatIndianCommas(String raw) {
  final cleaned = raw.trim();
  if (cleaned.isEmpty) return '';
  final parsed = double.tryParse(cleaned.replaceAll(',', ''));
  final digits = parsed != null
      ? parsed.round().toString()
      : cleaned.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  if (digits.length <= 3) return digits;
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '${groups.join(',')},$last3';
}

/// Strips grouping commas from a formatted currency string.
String stripIndianCommas(String raw) => raw.replaceAll(',', '').trim();

/// Live [TextInputFormatter] that formats digits with Indian-system commas.
class IndianCommaInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final formatted = formatIndianCommas(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
