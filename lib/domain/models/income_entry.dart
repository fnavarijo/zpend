class IncomeEntry {
  const IncomeEntry({required this.id, required this.date, required this.amount, this.note});

  final int id;
  final DateTime date;
  final int amount;
  final String? note;
}
