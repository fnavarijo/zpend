import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../domain/budget_math.dart';
import '../../domain/statement_period.dart';
import '../../providers.dart';
import '../../ui/meter.dart';
import '../../ui/month_picker.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final txs = ref.watch(transactionsProvider).value ?? const [];
    final income = ref.watch(incomeProvider).value ?? const [];
    final assignments = ref.watch(assignmentsProvider).value ?? const [];
    final cards = ref.watch(cardsProvider).value ?? const [];
    final catNames = ref.watch(categoryNamesProvider);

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
          onPrevious: ref.read(selectedMonthProvider.notifier).previous,
          onNext: ref.read(selectedMonthProvider.notifier).next,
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
