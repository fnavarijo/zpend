import '../../core/currency.dart';

class CreditCard {
  const CreditCard({
    required this.id,
    required this.name,
    required this.cutoffDay,
    required this.targetAmount,
    this.archived = false,
    this.hasGtq = true,
    this.hasUsd = false,
    this.usdTargetAmount = 0,
    this.usdRate,
  })  : assert(cutoffDay >= 1 && cutoffDay <= 28),
        assert(hasGtq || hasUsd),
        assert(!hasUsd || (usdRate != null && usdRate > 0));

  final int id;
  final String name;

  /// Day of month (1..28) on which the statement closes.
  final int cutoffDay;

  /// Desired maximum Q spend per statement period, in cents.
  final int targetAmount;
  final bool archived;
  final bool hasGtq;
  final bool hasUsd;

  /// Desired maximum $ spend per statement period, in cents.
  final int usdTargetAmount;

  /// The user's bank rate, Q per $ × [rateScale]; null when [hasUsd] is false.
  final int? usdRate;

  /// The card's pockets, GTQ first.
  List<Currency> get currencies => [if (hasGtq) Currency.gtq, if (hasUsd) Currency.usd];

  /// Statement target of the [currency] pocket, in that currency's cents.
  int targetFor(Currency currency) => switch (currency) {
        Currency.gtq => targetAmount,
        Currency.usd => usdTargetAmount,
      };

  CreditCard copyWith({
    String? name,
    int? cutoffDay,
    int? targetAmount,
    bool? archived,
    bool? hasGtq,
    bool? hasUsd,
    int? usdTargetAmount,
    int? usdRate,
  }) =>
      CreditCard(
        id: id,
        name: name ?? this.name,
        cutoffDay: cutoffDay ?? this.cutoffDay,
        targetAmount: targetAmount ?? this.targetAmount,
        archived: archived ?? this.archived,
        hasGtq: hasGtq ?? this.hasGtq,
        hasUsd: hasUsd ?? this.hasUsd,
        usdTargetAmount: usdTargetAmount ?? this.usdTargetAmount,
        usdRate: usdRate ?? this.usdRate,
      );
}
