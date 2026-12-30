import 'package:material_ui/material_ui.dart';

import '../../core/month.dart';
import '../../domain/budget_math.dart';
import '../../domain/models/models.dart';
import '../../domain/statement_period.dart';
import '../../providers.dart';
import '../../theme/spacing.dart';
import '../../ui/amount_text.dart';
import '../../ui/empty_state.dart';
import '../../ui/meter.dart';
import '../../ui/month_picker.dart';
import '../../ui/section_header.dart';
import '../../ui/statement_meters.dart';
import '../async_content.dart';
import 'category_breakdown.dart';
import 'labelled_amount.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onAddCard, required this.onAddExpense});

  final VoidCallback onAddCard;
  final VoidCallback onAddExpense;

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
          onAddCard: onAddCard,
          onAddExpense: onAddExpense,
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
    required this.onAddCard,
    required this.onAddExpense,
  });

  final YearMonth month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final List<Transaction> txs;
  final List<IncomeEntry> income;
  final List<Assignment> assignments;
  final List<CreditCard> cards;
  final Map<int, String> catNames;
  final VoidCallback onAddCard;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final earned = monthIncome(income, month);
    final spent = monthSpent(txs, month);
    final today = DateTime.now();

    return ListView(
      // Room at the bottom so the last row can scroll clear of the add button.
      padding: const EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, 96),
      children: [
        MonthPicker(month: month, onPrevious: onPreviousMonth, onNext: onNextMonth),
        const SizedBox(height: Spacing.sm),
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Left this month', style: quiet),
              AmountText(earned - spent, style: theme.textTheme.displayMedium),
            ],
          ),
        ),
        const SizedBox(height: Spacing.lg),
        Text('Spent vs. earned', style: theme.textTheme.titleSmall),
        const SizedBox(height: Spacing.sm),
        Meter(consumed: spent, limit: earned, emptyLabel: 'no income yet'),
        const SizedBox(height: Spacing.md),
        const Divider(),
        LabelledAmount(
          label: Text('Unassigned', style: quiet),
          cents: toBeAssigned(income: income, assignments: assignments, month: month),
        ),
        const Divider(),
        const SectionHeader('Cards'),
        if (cards.isEmpty)
          EmptyState(
            message: 'Add a card to track its statement targets.',
            action: (label: 'Add a card', onPressed: onAddCard),
          ),
        for (final card in cards)
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.lg),
            child: _statement(card, statementPeriodFor(cutoffDay: card.cutoffDay, date: today)),
          ),
        const SectionHeader('Where the money went'),
        CategoryBreakdown(
          total: spent,
          categories: [
            for (final row in spendByCategory(txs, month))
              (
                name: catNames[row.categoryId] ?? 'Category',
                spent: row.amount,
                assigned: categoryAssigned(assignments, categoryId: row.categoryId, month: month),
              ),
          ],
          onAddExpense: onAddExpense,
        ),
      ],
    );
  }

  Widget _statement(CreditCard card, StatementPeriod period) => StatementMeters(
        cardName: card.name,
        start: period.start,
        end: period.end,
        pockets: [
          for (final c in card.currencies)
            (
              currency: c,
              spent: cardStatementSpent(txs, cardId: card.id, currency: c, period: period),
              target: card.targetFor(c),
            ),
        ],
      );
}
