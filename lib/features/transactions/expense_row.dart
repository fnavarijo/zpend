import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/currency.dart';
import '../../core/money.dart';
import '../../domain/models/models.dart';

/// One expense in the list. Tap to edit, swipe to delete.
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
    return Dismissible(
      key: ValueKey(tx.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: theme.colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: Icon(Icons.delete, color: theme.colorScheme.onError),
      ),
      onDismissed: (_) => onDelete(),
      child: ListTile(
        title: Text(category),
        subtitle: Text([DateFormat.MMMd().format(tx.date), paidWith, ?tx.note].join(' · ')),
        trailing: Text(
          tx.currency == Currency.gtq
              ? Money.format(tx.amount)
              : '${Money.format(tx.amount, tx.currency)} · ≈ ${Money.format(tx.baseAmount)}',
          style: theme.textTheme.titleMedium,
        ),
        onTap: onTap,
      ),
    );
  }
}
