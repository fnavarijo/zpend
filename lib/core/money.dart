import 'package:intl/intl.dart';

import 'currency.dart';

/// Money helpers. The domain stores amounts as `int` minor units (cents).
class Money {
  Money._();

  static final _number = NumberFormat('#,##0.00', 'en_US');

  /// Formats [cents] with the currency's fixed symbol: `Q 1,234.56`, `$100.00`.
  static String format(int cents, [Currency currency = Currency.gtq]) {
    final sign = cents < 0 ? '-' : '';
    final separator = currency == Currency.gtq ? ' ' : '';
    return '$sign${currency.symbol}$separator${_number.format(cents.abs() / 100)}';
  }

  /// Parses user input like "12.50" or "1,234.5" into cents. Returns null on failure.
  static int? parse(String input) {
    final cleaned = input.replaceAll(RegExp(r'[^0-9.\-]'), '');
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null) return null;
    return (value * 100).round();
  }

  /// Percentage of [limit] consumed, 0..∞. Returns 0 when limit is 0.
  static double ratio(int consumed, int limit) => limit <= 0 ? 0 : consumed / limit;
}
