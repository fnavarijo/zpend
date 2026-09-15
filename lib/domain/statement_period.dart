/// Inclusive date range of a credit-card statement.
class StatementPeriod {
  const StatementPeriod({required this.start, required this.end, required this.cutoffDay});

  /// First day of the period (midnight).
  final DateTime start;

  /// Last day of the period (midnight); the card's cutoff day.
  final DateTime end;
  final int cutoffDay;

  /// Storage key: the start date as `YYYY-MM-DD`.
  String get key =>
      '${start.year}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}';

  bool contains(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  StatementPeriod get next => statementPeriodFor(cutoffDay: cutoffDay, date: DateTime(end.year, end.month, end.day + 1));

  StatementPeriod get previous =>
      statementPeriodFor(cutoffDay: cutoffDay, date: DateTime(start.year, start.month, start.day - 1));
}

/// Returns the statement period that contains [date] for a card whose
/// statement closes on [cutoffDay] (1..28). The period runs from the day
/// after the previous cutoff through the cutoff day, inclusive.
StatementPeriod statementPeriodFor({required int cutoffDay, required DateTime date}) {
  assert(cutoffDay >= 1 && cutoffDay <= 28);
  final day = DateTime(date.year, date.month, date.day);
  final closesThisMonth = DateTime(day.year, day.month, cutoffDay);
  final end = day.isAfter(closesThisMonth) ? DateTime(day.year, day.month + 1, cutoffDay) : closesThisMonth;
  final start = DateTime(end.year, end.month - 1, cutoffDay + 1);
  return StatementPeriod(start: start, end: end, cutoffDay: cutoffDay);
}
