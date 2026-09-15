/// A calendar month, e.g. 2026-09. Immutable value type.
class YearMonth implements Comparable<YearMonth> {
  const YearMonth(this.year, this.month)
      : assert(month >= 1 && month <= 12);

  final int year;
  final int month;

  factory YearMonth.fromDate(DateTime d) => YearMonth(d.year, d.month);

  factory YearMonth.now() => YearMonth.fromDate(DateTime.now());

  /// Parses `YYYY-MM`.
  factory YearMonth.parse(String key) {
    final parts = key.split('-');
    return YearMonth(int.parse(parts[0]), int.parse(parts[1]));
  }

  /// `YYYY-MM`, used as a storage/period key.
  String get key => '$year-${month.toString().padLeft(2, '0')}';

  DateTime get firstDay => DateTime(year, month, 1);

  /// Last day of the month at midnight.
  DateTime get lastDay => DateTime(year, month + 1, 0);

  YearMonth get next => month == 12 ? YearMonth(year + 1, 1) : YearMonth(year, month + 1);

  YearMonth get previous => month == 1 ? YearMonth(year - 1, 12) : YearMonth(year, month - 1);

  bool contains(DateTime d) => d.year == year && d.month == month;

  @override
  int compareTo(YearMonth other) =>
      year != other.year ? year.compareTo(other.year) : month.compareTo(other.month);

  @override
  bool operator ==(Object other) =>
      other is YearMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => key;
}
