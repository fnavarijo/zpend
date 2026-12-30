import 'package:flutter/semantics.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/currency.dart';
import '../../domain/models/models.dart';
import '../../theme/spacing.dart';
import '../../ui/amount_text.dart';

/// One expense in the list. Tap to edit, swipe to reveal Delete.
class ExpenseRow extends StatelessWidget {
  const ExpenseRow({
    super.key,
    required this.tx,
    required this.category,
    required this.paidWith,
    required this.onTap,
    required this.onDelete,
  });

  final Transaction tx;
  final String category;
  final String paidWith;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final colors = theme.colorScheme;
    return Slidable(
      // Every row shares one group, so opening a row closes the others.
      groupTag: ExpenseRow,
      endActionPane: ActionPane(
        motion: const ScrollMotion(),
        extentRatio: 0.3,
        children: [
          SlidableAction(
            onPressed: (_) => onDelete(),
            icon: Icons.delete_outline,
            label: 'Delete',
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
        ],
      ),
      child: Semantics(
        // Screen readers can't swipe a row open.
        customSemanticsActions: {const CustomSemanticsAction(label: 'Delete'): onDelete},
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
          titleTextStyle: text.bodyMedium,
          subtitleTextStyle: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          title: _CategoryAndAmount(
            category: category,
            amount: AmountText(
              tx.amount,
              currency: tx.currency,
              estimate: tx.currency == Currency.gtq ? null : tx.baseAmount,
            ),
          ),
          subtitle: Text([paidWith, ?tx.note].join(' · ')),
          onTap: onTap,
        ),
      ),
    );
  }
}

/// The category with the amount at the right, or below it when text is large.
class _CategoryAndAmount extends StatelessWidget {
  const _CategoryAndAmount({required this.category, required this.amount});

  final String category;
  final Widget amount;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(category),
          Align(alignment: AlignmentDirectional.centerEnd, child: amount),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        spacing: Spacing.sm,
        children: [
          Expanded(child: Text(category)),
          // Always leaves room for the category beside a very long amount.
          ConstrainedBox(constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.7), child: amount),
        ],
      ),
    );
  }
}
