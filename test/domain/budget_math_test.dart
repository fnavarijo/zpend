import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/core/month.dart';
import 'package:zpend/domain/budget_math.dart';
import 'package:zpend/domain/models/models.dart';
import 'package:zpend/domain/statement_period.dart';

void main() {
  const sep = YearMonth(2026, 9);
  final income = [
    IncomeEntry(id: 1, date: DateTime(2026, 9, 1), amount: 100000),
    IncomeEntry(id: 2, date: DateTime(2026, 9, 15), amount: 100000),
    IncomeEntry(id: 3, date: DateTime(2026, 10, 1), amount: 999),
  ];
  final txs = [
    Transaction(id: 1, date: DateTime(2026, 9, 2), amount: 5000, categoryId: 1, cardId: 1),
    Transaction(id: 2, date: DateTime(2026, 9, 20), amount: 7000, categoryId: 1, cardId: 1),
    Transaction(id: 3, date: DateTime(2026, 9, 21), amount: 3000, categoryId: 2),
    Transaction(id: 4, date: DateTime(2026, 8, 20), amount: 1000, categoryId: 1, cardId: 1),
  ];
  const assignments = [
    Assignment(id: 1, categoryId: 1, month: '2026-09', amount: 20000),
    Assignment(id: 2, categoryId: 2, month: '2026-09', amount: 50000),
    Assignment(id: 3, categoryId: 2, month: '2026-08', amount: 1),
  ];

  test('monthIncome', () => expect(monthIncome(income, sep), 200000));
  test('monthSpent', () => expect(monthSpent(txs, sep), 15000));
  test('toBeAssigned', () => expect(toBeAssigned(income: income, assignments: assignments, month: sep), 130000));
  test('categorySpent', () => expect(categorySpent(txs, categoryId: 1, month: sep), 12000));
  test('categoryAssigned', () => expect(categoryAssigned(assignments, categoryId: 2, month: sep), 50000));
  test('categoryAvailable', () {
    expect(categoryAvailable(transactions: txs, assignments: assignments, categoryId: 1, month: sep), 8000);
  });
  test('cardStatementSpent uses statement period not month', () {
    final period = statementPeriodFor(cutoffDay: 15, date: DateTime(2026, 9, 20));
    // Sep 16..Oct 15: only tx 2.
    expect(cardStatementSpent(txs, cardId: 1, period: period), 7000);
    final prev = period.previous; // Aug 16..Sep 15: tx 1 and tx 4.
    expect(cardStatementSpent(txs, cardId: 1, period: prev), 6000);
  });
  test('spendByCategory sorted desc', () {
    final result = spendByCategory(txs, sep);
    expect(result.map((e) => e.categoryId).toList(), [1, 2]);
    expect(result.first.amount, 12000);
  });
}
