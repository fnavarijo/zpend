/// An expense. [amount] is positive cents. [cardId] null means cash/debit.
class Transaction {
  const Transaction({
    required this.id,
    required this.date,
    required this.amount,
    required this.categoryId,
    this.cardId,
    this.note,
  });

  final int id;
  final DateTime date;
  final int amount;
  final int categoryId;
  final int? cardId;
  final String? note;
}
