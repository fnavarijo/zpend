class CreditCard {
  const CreditCard({
    required this.id,
    required this.name,
    required this.cutoffDay,
    required this.targetAmount,
    this.archived = false,
  }) : assert(cutoffDay >= 1 && cutoffDay <= 28);

  final int id;
  final String name;

  /// Day of month (1..28) on which the statement closes.
  final int cutoffDay;

  /// Desired maximum spend per statement period, in cents.
  final int targetAmount;
  final bool archived;
}
