import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/month.dart';
import '../../domain/budget_math.dart';
import '../../domain/models/models.dart';
import '../../domain/statement_period.dart';
import '../../providers.dart';
import '../../theme/spacing.dart';
import '../../theme/text_styles.dart';
import '../../ui/amount_text.dart';
import '../../ui/empty_state.dart';
import '../../ui/limit_status.dart';
import '../../ui/meter.dart';
import '../../ui/month_picker.dart';
import '../../ui/section_header.dart';
import '../../ui/statement_meters.dart';
import '../async_content.dart';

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
    final byCategory = spendByCategory(txs, month);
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
        _LabelledAmount(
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
        if (byCategory.isEmpty)
          EmptyState(
            message: 'No expenses yet this month.',
            action: (label: 'Log an expense', onPressed: onAddExpense),
          ),
        for (final row in byCategory)
          _CategoryRow(
            name: catNames[row.categoryId] ?? 'Category',
            spent: row.amount,
            assigned: categoryAssigned(assignments, categoryId: row.categoryId, month: month),
            sharePercent: (Money.ratio(row.amount, spent) * 100).round(),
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

/// Spend on a category. Its budget meter appears only once it needs attention.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.name, required this.spent, required this.assigned, required this.sharePercent});
  final String name;
  final int spent;
  final int assigned;
  final int sharePercent;

  @override
  Widget build(BuildContext context) {
    final needsAttention = LimitStatus.fromRatio(Money.ratio(spent, assigned)) != LimitStatus.normal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Spacing.xs,
        children: [
          _LabelledAmount(label: Text(name), cents: spent, sharePercent: sharePercent),
          if (needsAttention) Meter(consumed: spent, limit: assigned),
        ],
      ),
    );
  }
}

/// A label and its amount on one line, or on two when they don't fit.
class _LabelledAmount extends StatelessWidget {
  const _LabelledAmount({required this.label, required this.cents, this.sharePercent});
  final Widget label;
  final int cents;
  final int? sharePercent;

  @override
  Widget build(BuildContext context) {
    final share = sharePercent;
    return MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: Spacing.sm,
        children: [
          label,
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Spacing.sm,
            children: [
              Flexible(child: AmountText(cents)),
              if (share != null) _Share(share),
            ],
          ),
        ],
      ),
    );
  }
}

/// A percentage that always takes the width of "100%", so the amounts beside
/// it line up across rows.
class _Share extends StatelessWidget {
  const _Share(this.percent);
  final int percent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant).tabular;
    return Stack(
      alignment: AlignmentDirectional.centerEnd,
      children: [
        ExcludeSemantics(child: Visibility.maintain(visible: false, child: Text('100%', style: style))),
        Text('$percent%', style: style),
      ],
    );
  }
}
