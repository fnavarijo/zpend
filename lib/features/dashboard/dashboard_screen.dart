import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/month.dart';
import '../../domain/budget_math.dart';
import '../../domain/models/models.dart';
import '../../domain/statement_period.dart';
import '../../providers.dart';
import '../../ui/meter.dart';
import '../../ui/month_picker.dart';
import '../async_content.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => AsyncContent(
        providers: [transactionsProvider, incomeProvider, assignmentsProvider, cardsProvider, categoriesProvider],
        builder: (_, ref) => _DashboardContent(
          month: ref.watch(selectedMonthProvider),
          onPreviousMonth: ref.read(selectedMonthProvider.notifier).previous,
          onNextMonth: ref.read(selectedMonthProvider.notifier).next,
          txs: ref.watch(transactionsProvider).requireValue,
          income: ref.watch(incomeProvider).requireValue,
          assignments: ref.watch(assignmentsProvider).requireValue,
          cards: ref.watch(cardsProvider).requireValue,
          catNames: ref.watch(categoryNamesProvider),
        ),
      );
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.month,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.txs,
    required this.income,
    required this.assignments,
    required this.cards,
    required this.catNames,
  });

  final YearMonth month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final List<Transaction> txs;
  final List<IncomeEntry> income;
  final List<Assignment> assignments;
  final List<CreditCard> cards;
  final Map<int, String> catNames;

  @override
  Widget build(BuildContext context) {
    final earned = monthIncome(income, month);
    final spent = monthSpent(txs, month);
    final unassigned = toBeAssigned(income: income, assignments: assignments, month: month);
    final byCategory = spendByCategory(txs, month);
    final text = Theme.of(context).textTheme;
    final fmt = DateFormat.MMMd();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        MonthPicker(
          month: month,
          onPrevious: onPreviousMonth,
          onNext: onNextMonth,
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Spent vs. earned', style: text.titleMedium),
                const SizedBox(height: 8),
                Meter(consumed: spent, limit: earned, emptyLabel: 'no income yet'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _Stat(label: 'Earned', value: earned),
                    _Stat(label: 'Spent', value: spent),
                    _Stat(label: 'Left', value: earned - spent, highlightNegative: true),
                    _Stat(label: 'Unassigned', value: unassigned, highlightNegative: true),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Cards', style: text.titleMedium),
        if (cards.isEmpty) const ListTile(title: Text('Add a card to track statement targets.')),
        for (final card in cards)
          Builder(builder: (context) {
            final period = statementPeriodFor(cutoffDay: card.cutoffDay, date: DateTime.now());
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${card.name} · ${fmt.format(period.start)} – ${fmt.format(period.end)}'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final c in card.currencies)
                    Meter(
                      consumed: cardStatementSpent(txs, cardId: card.id, currency: c, period: period),
                      limit: card.targetFor(c),
                      currency: c,
                    ),
                ],
              ),
            );
          }),
        const SizedBox(height: 16),
        Text('Where the money went', style: text.titleMedium),
        if (byCategory.isEmpty) const ListTile(title: Text('No expenses yet this month.')),
        for (final row in byCategory)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(catNames[row.categoryId] ?? 'Category'),
            subtitle: Meter(
              consumed: row.amount,
              limit: categoryAssigned(assignments, categoryId: row.categoryId, month: month),
            ),
            trailing: Text(
              spent == 0 ? '' : '${(row.amount * 100 / spent).round()}%',
              style: text.labelLarge,
            ),
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.highlightNegative = false});
  final String label;
  final int value;
  final bool highlightNegative;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          Text(
            Money.format(value),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: highlightNegative && value < 0 ? scheme.error : null,
            ),
          ),
        ],
      ),
    );
  }
}
