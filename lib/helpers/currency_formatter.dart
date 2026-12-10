import 'package:intl/intl.dart';

/// Helper for Indonesian Rupiah formatting and numeric parsing.
/// Example: `15000` -> `Rp 15.000`.
abstract final class CurrencyFormatter {
  static final NumberFormat _decimalFormat = NumberFormat.decimalPattern('id_ID');

  /// Formats [amount] into Indonesian Rupiah, e.g. `Rp 15.000` or `-Rp 15.000`.
  static String format(num amount, {bool withSymbol = true}) {
    final isNegative = amount < 0;
    final rounded = amount.abs().round();
    final formattedNumber = _decimalFormat.format(rounded);
    final prefix = withSymbol ? 'Rp ' : '';
    return isNegative ? '-$prefix$formattedNumber' : '$prefix$formattedNumber';
  }

  /// Formats [amount] with dot thousand separators without the `Rp` prefix,
  /// e.g. `15.000`. Useful for text inputs and numeric tables.
  static String formatPlain(num amount) => format(amount, withSymbol: false);

  /// Parses a formatted Rupiah or numeric string (e.g. `"Rp 15.000"` or `"15000"`)
  /// into an integer. Returns `null` when no digits are present.
  static int? parse(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final isNegative = trimmed.startsWith('-');
    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;

    final value = int.tryParse(digitsOnly);
    if (value == null) return null;
    return isNegative ? -value : value;
  }
}
