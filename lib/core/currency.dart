/// Currencies an expense can be recorded in. The budget currency is always [gtq].
enum Currency {
  gtq('GTQ', 'Q'),
  usd('USD', r'$');

  const Currency(this.code, this.symbol);

  /// ISO 4217 code, as stored in the database.
  final String code;

  /// Fixed display symbol, independent of device locale.
  final String symbol;

  static Currency fromCode(String code) => values.firstWhere(
        (c) => c.code == code,
        orElse: () => throw ArgumentError.value(code, 'code', 'Unknown currency'),
      );
}

/// Rates are stored as Q per unit × [rateScale]; 7.85 is `7850000`.
const rateScale = 1000000;

/// Q cents for [amount] cents converted at [rate], rounded half up.
int toBase(int amount, int rate) => (amount * rate + rateScale ~/ 2) ~/ rateScale;

final _rateInput = RegExp(r'^(\d+)(?:\.(\d{1,4}))?$');

/// Parses a decimal rate like "7.85" (up to 4 decimals) into micro-units.
/// Returns null for empty, malformed, or non-positive input.
int? parseRate(String input) {
  final match = _rateInput.firstMatch(input.trim());
  if (match == null) return null;
  final whole = int.parse(match.group(1)!);
  final fraction = int.parse((match.group(2) ?? '').padRight(6, '0'));
  final rate = whole * rateScale + fraction;
  return rate > 0 ? rate : null;
}

/// Formats a micro-unit rate with 2 to 4 decimals: `7850000` → "7.85".
String formatRate(int rate) {
  final whole = rate ~/ rateScale;
  var fraction = (rate % rateScale).toString().padLeft(6, '0').substring(0, 4);
  while (fraction.length > 2 && fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  return '$whole.$fraction';
}
