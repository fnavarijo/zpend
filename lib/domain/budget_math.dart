import '../core/currency.dart';
import '../core/month.dart';
import 'models/models.dart';
import 'statement_period.dart';

int monthIncome(Iterable<IncomeEntry> income, YearMonth month) =>
    income.where((e) => month.contains(e.date)).fold(0, (sum, e) => sum + e.amount);

int monthSpent(Iterable<Transaction> transactions, YearMonth month) =>
    transactions.where((t) => month.contains(t.date)).fold(0, (sum, t) => sum + t.baseAmount);

int totalAssigned(Iterable<Assignment> assignments, YearMonth month) =>
    assignments.where((a) => a.month == month.key).fold(0, (sum, a) => sum + a.amount);

int toBeAssigned({
  required Iterable<IncomeEntry> income,
  required Iterable<Assignment> assignments,
  required YearMonth month,
}) =>
    monthIncome(income, month) - totalAssigned(assignments, month);

int categorySpent(Iterable<Transaction> transactions, {required int categoryId, required YearMonth month}) =>
    transactions
        .where((t) => t.categoryId == categoryId && month.contains(t.date))
        .fold(0, (sum, t) => sum + t.baseAmount);

int categoryAssigned(Iterable<Assignment> assignments, {required int categoryId, required YearMonth month}) =>
    assignments
        .where((a) => a.categoryId == categoryId && a.month == month.key)
        .fold(0, (sum, a) => sum + a.amount);

int categoryAvailable({
  required Iterable<Transaction> transactions,
  required Iterable<Assignment> assignments,
  required int categoryId,
  required YearMonth month,
}) =>
    categoryAssigned(assignments, categoryId: categoryId, month: month) -
    categorySpent(transactions, categoryId: categoryId, month: month);

/// Spend on one pocket of a card within [period], in that pocket's [currency].
int cardStatementSpent(
  Iterable<Transaction> transactions, {
  required int cardId,
  required Currency currency,
  required StatementPeriod period,
}) =>
    transactions
        .where((t) => t.cardId == cardId && t.currency == currency && period.contains(t.date))
        .fold(0, (sum, t) => sum + t.amount);

class CategorySpend {
  const CategorySpend({required this.categoryId, required this.amount});
  final int categoryId;
  final int amount;
}

/// Spend per category within [month] in Q cents, sorted descending by amount.
List<CategorySpend> spendByCategory(Iterable<Transaction> transactions, YearMonth month) {
  final totals = <int, int>{};
  for (final t in transactions.where((t) => month.contains(t.date))) {
    totals.update(t.categoryId, (v) => v + t.baseAmount, ifAbsent: () => t.baseAmount);
  }
  final list = totals.entries.map((e) => CategorySpend(categoryId: e.key, amount: e.value)).toList();
  list.sort((a, b) => b.amount.compareTo(a.amount));
  return list;
}
