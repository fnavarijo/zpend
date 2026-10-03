import '../../core/currency.dart';

/// An expense. [amount] is positive cents in [currency]. [cardId] null means cash/debit.
class Transaction {
  const Transaction({
    required this.id,
    required this.date,
    required this.amount,
    required this.categoryId,
    this.cardId,
    this.note,
    this.currency = Currency.gtq,
    this.rate = rateScale,
  });

  final int id;
  final DateTime date;
  final int amount;
  final int categoryId;
  final int? cardId;
  final String? note;
  final Currency currency;

  /// Q per unit × [rateScale], snapshotted when the expense was entered.
  final int rate;

  /// Amount in Q cents; what budgets and monthly totals count.
  int get baseAmount => toBase(amount, rate);
}
