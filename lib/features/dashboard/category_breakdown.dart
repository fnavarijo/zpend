import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../theme/spacing.dart';
import '../../ui/empty_state.dart';
import '../../ui/limit_status.dart';
import '../../ui/meter.dart';
import 'category_donut.dart';
import 'labelled_amount.dart';

/// What was spent on a category in the month, and what was assigned to it.
typedef CategoryUse = ({String name, int spent, int assigned});

/// Where the month's [total] went. Expects [categories] sorted by spend, largest first.
class CategoryBreakdown extends StatelessWidget {
  const CategoryBreakdown({super.key, required this.categories, required this.total, required this.onAddExpense});

  final List<CategoryUse> categories;
  final int total;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return EmptyState(
        message: 'No expenses yet this month.',
        action: (label: 'Log an expense', onPressed: onAddExpense),
      );
    }
    final ranked = categories.take(maxRankedCategories).toList();
    final others = categories.skip(maxRankedCategories).toList();
    final otherSpent = others.fold(0, (sum, category) => sum + category.spent);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Spending can round to zero, which leaves nothing to draw.
        if (total > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
            child: CategoryDonut(slices: [
              for (final (i, category) in ranked.indexed)
                (rank: i + 1, label: category.name, amount: category.spent, percent: _percent(category.spent)),
              if (others.isNotEmpty)
                (rank: null, label: 'Other', amount: otherSpent, percent: _percent(otherSpent)),
            ]),
          ),
        for (final (i, category) in ranked.indexed)
          _CategoryRow(category, rank: i + 1, sharePercent: _percent(category.spent)),
        if (others.isNotEmpty) _OtherHeading(sharePercent: _percent(otherSpent)),
        for (final category in others) _CategoryRow(category, sharePercent: _percent(category.spent)),
      ],
    );
  }

  int _percent(int amount) => (Money.ratio(amount, total) * 100).round();
}

/// Introduces the categories that share the donut's "Other" slice.
class _OtherHeading extends StatelessWidget {
  const _OtherHeading({required this.sharePercent});
  final int sharePercent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.md, bottom: Spacing.xs),
      child: Row(
        spacing: Spacing.sm,
        children: [
          const RankMarker(null),
          Flexible(
            child: Text(
              'Other · $sharePercent%',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Spend on a category. Its budget meter appears only once it needs attention.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow(this.category, {this.rank, required this.sharePercent});
  final CategoryUse category;
  final int? rank;
  final int sharePercent;

  @override
  Widget build(BuildContext context) {
    final (:name, :spent, :assigned) = category;
    final needsAttention = LimitStatus.fromRatio(Money.ratio(spent, assigned)) != LimitStatus.normal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Spacing.xs,
        children: [
          LabelledAmount(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Spacing.sm,
              children: [
                if (rank != null) RankMarker(rank),
                Flexible(child: Text(name)),
              ],
            ),
            cents: spent,
            sharePercent: sharePercent,
          ),
          if (needsAttention) Meter(consumed: spent, limit: assigned),
        ],
      ),
    );
  }
}
