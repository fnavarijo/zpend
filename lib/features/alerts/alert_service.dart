import '../../core/currency.dart';
import '../../core/money.dart';
import '../../core/month.dart';
import '../../data/repositories/alert_repository.dart';
import '../../data/repositories/assignment_repository.dart';
import '../../data/repositories/card_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/income_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../domain/alert_engine.dart';
import '../../domain/budget_math.dart';
import '../../domain/models/models.dart';
import '../../domain/statement_period.dart';
import 'alert_notifier.dart';

/// A fired alert with a human-readable message for banners and notifications.
class RaisedAlert {
  const RaisedAlert({required this.pending, required this.title, required this.body});
  final PendingAlert pending;
  final String title;
  final String body;
}

/// Evaluates every alert scope touched by a transaction, records new alerts,
/// and pushes them to the OS notifier.
class AlertService {
  AlertService({
    required this._transactions,
    required this._assignments,
    required this._income,
    required this._cards,
    required this._categories,
    required this._alerts,
    required this._notifier,
  });

  final TransactionRepository _transactions;
  final AssignmentRepository _assignments;
  final IncomeRepository _income;
  final CardRepository _cards;
  final CategoryRepository _categories;
  final AlertRepository _alerts;
  final AlertNotifier _notifier;

  Future<List<RaisedAlert>> evaluateAfterTransaction(Transaction t, {DateTime? now}) async {
    final firedAt = now ?? DateTime.now();
    final month = YearMonth.fromDate(t.date);
    final txs = await _transactions.getAll();
    // One-shot reads: drift shares active watch streams, and a cached stream
    // does not re-emit for a new `.first` listener.
    final assignments = await _assignments.getAll();
    final income = await _income.getAll();
    final cards = await _cards.getAll();
    final categories = await _categories.getAll();
    final already = await _alerts.getAll();

    final raised = <RaisedAlert>[];

    // Category budget for the calendar month.
    final categoryName = categories.where((c) => c.id == t.categoryId).map((c) => c.name).firstOrNull ?? 'Category';
    for (final p in evaluateThresholds(
      scope: AlertScope.category,
      scopeId: t.categoryId,
      periodKey: month.key,
      consumed: categorySpent(txs, categoryId: t.categoryId, month: month),
      limit: categoryAssigned(assignments, categoryId: t.categoryId, month: month),
      alreadyFired: already,
    )) {
      raised.add(RaisedAlert(
        pending: p,
        title: '$categoryName at ${p.percent}% of budget',
        body: '${Money.format(p.consumed)} of ${Money.format(p.limit)} spent in ${month.key}',
      ));
    }

    // Target of the card pocket paid from, for the statement period containing
    // the purchase date, in that pocket's currency.
    final cardId = t.cardId;
    if (cardId != null) {
      final card = cards.where((c) => c.id == cardId).firstOrNull;
      if (card != null && card.currencies.contains(t.currency)) {
        final currency = t.currency;
        final period = statementPeriodFor(cutoffDay: card.cutoffDay, date: t.date);
        final pocketName = currency == Currency.usd ? '${card.name} ${currency.symbol}' : card.name;
        for (final p in evaluateThresholds(
          scope: currency == Currency.usd ? AlertScope.cardUsd : AlertScope.card,
          scopeId: card.id,
          periodKey: period.key,
          consumed: cardStatementSpent(txs, cardId: card.id, currency: currency, period: period),
          limit: card.targetFor(currency),
          alreadyFired: already,
        )) {
          raised.add(RaisedAlert(
            pending: p,
            title: '$pocketName at ${p.percent}% of target',
            body: '${Money.format(p.consumed, currency)} of ${Money.format(p.limit, currency)} this statement',
          ));
        }
      }
    }

    // Total spend vs. calendar-month income, across all payment methods.
    for (final p in evaluateThresholds(
      scope: AlertScope.month,
      scopeId: 0,
      periodKey: month.key,
      consumed: monthSpent(txs, month),
      limit: monthIncome(income, month),
      alreadyFired: already,
    )) {
      raised.add(RaisedAlert(
        pending: p,
        title: 'Spending at ${p.percent}% of ${month.key} income',
        body: '${Money.format(p.consumed)} spent of ${Money.format(p.limit)} earned',
      ));
    }

    for (final a in raised) {
      await _alerts.record(a.pending, firedAt);
      await _notifier.show(id: a.hashCode & 0x7fffffff, title: a.title, body: a.body);
    }
    return raised;
  }
}
