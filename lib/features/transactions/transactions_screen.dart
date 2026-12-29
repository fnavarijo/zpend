import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/currency.dart';
import '../../core/money.dart';
import '../../providers.dart';
import '../../ui/month_picker.dart';
import 'transaction_form.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final txs = ref.watch(transactionsProvider);
    final catNames = ref.watch(categoryNamesProvider);
    final cardNames = ref.watch(cardNamesProvider);

    return Column(
      children: [
        MonthPicker(
          month: month,
          onPrevious: ref.read(selectedMonthProvider.notifier).previous,
          onNext: ref.read(selectedMonthProvider.notifier).next,
        ),
        Expanded(
          child: txs.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (all) {
              final list = all.where((t) => month.contains(t.date)).toList();
              if (list.isEmpty) {
                return const Center(child: Text('No expenses this month. Tap + to add one.'));
              }
              return ListView.builder(
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final t = list[i];
                  return Dismissible(
                    key: ValueKey('tx-${t.id}'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Theme.of(context).colorScheme.error,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 16),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) => ref.read(transactionRepoProvider).delete(t.id),
                    child: ListTile(
                      title: Text(catNames[t.categoryId] ?? 'Category'),
                      subtitle: Text([
                        DateFormat.MMMd().format(t.date),
                        t.cardId == null ? 'Cash' : (cardNames[t.cardId] ?? 'Card'),
                        if (t.note != null) t.note!,
                      ].join(' · ')),
                      trailing: Text(
                        t.currency == Currency.gtq
                            ? Money.format(t.amount)
                            : '${Money.format(t.amount, t.currency)} · ≈ ${Money.format(t.baseAmount)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      onTap: () => showTransactionForm(context, existing: t),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
