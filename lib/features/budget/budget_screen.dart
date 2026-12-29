import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../domain/budget_math.dart';
import '../../domain/models/models.dart';
import '../../providers.dart';
import '../../theme/spacing.dart';
import '../../ui/amount_field.dart';
import '../../ui/month_picker.dart';

/// Zero-based budgeting: income for the month, categories, and how much of
/// the income is assigned to each.
class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final assignments = ref.watch(assignmentsProvider).value ?? const [];
    final income = ref.watch(incomeProvider).value ?? const [];
    final txs = ref.watch(transactionsProvider).value ?? const [];

    final earned = monthIncome(income, month);
    final unassigned = toBeAssigned(income: income, assignments: assignments, month: month);
    final monthIncomeEntries = income.where((e) => month.contains(e.date)).toList();
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        MonthPicker(
          month: month,
          onPrevious: ref.read(selectedMonthProvider.notifier).previous,
          onNext: ref.read(selectedMonthProvider.notifier).next,
        ),
        Card(
          margin: const EdgeInsets.all(16),
          color: unassigned == 0
              ? scheme.primaryContainer
              : unassigned < 0
                  ? scheme.errorContainer
                  : scheme.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text('To be assigned', style: Theme.of(context).textTheme.labelLarge),
                Text(Money.format(unassigned), style: Theme.of(context).textTheme.headlineMedium),
                Text(unassigned == 0
                    ? 'Every dollar has a job.'
                    : unassigned < 0
                        ? 'Assigned more than earned.'
                        : 'Give these dollars a job below.'),
              ],
            ),
          ),
        ),
        _SectionHeader(
          title: 'Income · ${Money.format(earned)}',
          action: IconButton(icon: const Icon(Icons.add), onPressed: () => _addIncome(context, ref, month.firstDay)),
        ),
        if (monthIncomeEntries.isEmpty)
          const ListTile(title: Text('No income yet. Add what you earned this month.')),
        for (final e in monthIncomeEntries)
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: Text(Money.format(e.amount)),
            subtitle: Text([DateFormat.MMMd().format(e.date), if (e.note != null) e.note!].join(' · ')),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => ref.read(incomeRepoProvider).delete(e.id),
            ),
          ),
        _SectionHeader(
          title: 'Categories',
          action: IconButton(icon: const Icon(Icons.add), onPressed: () => _addCategory(context, ref)),
        ),
        if (categories.isEmpty) const ListTile(title: Text('Create categories such as Rent, Food, Fun.')),
        for (final c in categories)
          _CategoryTile(
            category: c,
            assigned: categoryAssigned(assignments, categoryId: c.id, month: month),
            spent: categorySpent(txs, categoryId: c.id, month: month),
            onAssign: () => _assign(context, ref, c, month.key,
                categoryAssigned(assignments, categoryId: c.id, month: month)),
          ),
      ],
    );
  }

  Future<void> _addIncome(BuildContext context, WidgetRef ref, DateTime defaultDate) async {
    final amount = TextEditingController();
    final note = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var date = DateTime.now();
    if (!defaultDate.isBefore(DateTime(date.year, date.month, 1)) || defaultDate.month != date.month) {
      date = defaultDate;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add income'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AmountField(controller: amount, autofocus: true),
                const SizedBox(height: Spacing.md),
                TextFormField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(DateFormat.yMMMd().format(date)),
                  onTap: () async {
                    final picked = await showDatePicker(
                        context: ctx, initialDate: date, firstDate: DateTime(2000), lastDate: DateTime(2100));
                    if (picked != null) setState(() => date = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await ref.read(incomeRepoProvider).add(
            date: DateTime(date.year, date.month, date.day),
            amount: Money.parse(amount.text)!,
            note: note.text.trim().isEmpty ? null : note.text.trim(),
          );
    }
  }

  Future<void> _addCategory(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New category'),
        content: TextField(
          controller: name,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
          onSubmitted: (_) => Navigator.pop(ctx, true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create')),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      await ref.read(categoryRepoProvider).create(name.text.trim());
    }
  }

  Future<void> _assign(BuildContext context, WidgetRef ref, Category c, String month, int current) async {
    final amount = TextEditingController(text: AmountField.initialText(current));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Assign to ${c.name}'),
        content: TextField(
          controller: amount,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: r'$ ', labelText: 'Budget for this month'),
          onSubmitted: (_) => Navigator.pop(ctx, true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Assign')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(assignmentRepoProvider).assign(
            categoryId: c.id,
            month: month,
            amount: Money.parse(amount.text) ?? 0,
          );
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.action});
  final String title;
  final Widget action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(title, style: Theme.of(context).textTheme.titleMedium), action],
        ),
      );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.assigned, required this.spent, required this.onAssign});
  final Category category;
  final int assigned;
  final int spent;
  final VoidCallback onAssign;

  @override
  Widget build(BuildContext context) {
    final available = assigned - spent;
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      title: Text(category.name),
      subtitle: Text('Assigned ${Money.format(assigned)} · Spent ${Money.format(spent)}'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(Money.format(available),
              style: TextStyle(fontWeight: FontWeight.bold, color: available < 0 ? scheme.error : null)),
          const Text('available', style: TextStyle(fontSize: 11)),
        ],
      ),
      onTap: onAssign,
    );
  }
}
