/// Amount budgeted to a category for a given month (`YYYY-MM`).
class Assignment {
  const Assignment({
    required this.id,
    required this.categoryId,
    required this.month,
    required this.amount,
  });

  final int id;
  final int categoryId;
  final String month;
  final int amount;
}
