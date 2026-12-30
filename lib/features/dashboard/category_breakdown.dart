import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../theme/spacing.dart';
import '../../ui/empty_state.dart';
import '../../ui/limit_status.dart';
import '../../ui/meter.dart';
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final category in categories)
          _CategoryRow(
            name: category.name,
            spent: category.spent,
            assigned: category.assigned,
            sharePercent: (Money.ratio(category.spent, total) * 100).round(),
          ),
      ],
    );
  }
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
          LabelledAmount(label: Text(name), cents: spent, sharePercent: sharePercent),
          if (needsAttention) Meter(consumed: spent, limit: assigned),
        ],
      ),
    );
  }
}
