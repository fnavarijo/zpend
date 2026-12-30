import 'package:material_ui/material_ui.dart';

import '../../core/month.dart';
import '../../domain/models/models.dart';
import '../../providers.dart';
import '../../ui/month_picker.dart';
import '../async_content.dart';
import 'expense_row.dart';
import 'transaction_form.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) => AsyncContent(
        providers: [transactionsProvider, categoriesProvider, cardsProvider],
        builder: (_, ref) => _TransactionsContent(
          month: ref.watch(selectedMonthProvider),
          onPreviousMonth: ref.read(selectedMonthProvider.notifier).previous,
          onNextMonth: ref.read(selectedMonthProvider.notifier).next,
          txs: ref.watch(transactionsProvider).requireValue,
          catNames: ref.watch(categoryNamesProvider),
          cardNames: ref.watch(cardNamesProvider),
          onDelete: (tx) => ref.read(transactionRepoProvider).delete(tx.id),
        ),
      );
}

class _TransactionsContent extends StatelessWidget {
  const _TransactionsContent({
    required this.month,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.txs,
    required this.catNames,
    required this.cardNames,
    required this.onDelete,
  });

  final YearMonth month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final List<Transaction> txs;
  final Map<int, String> catNames;
  final Map<int, String> cardNames;
  final ValueChanged<Transaction> onDelete;

  @override
  Widget build(BuildContext context) {
    final list = txs.where((t) => month.contains(t.date)).toList();
    return Column(
      children: [
        MonthPicker(month: month, onPrevious: onPreviousMonth, onNext: onNextMonth),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('No expenses this month. Tap + to add one.'))
              : ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) => _row(context, list[i]),
                ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, Transaction tx) => ExpenseRow(
        key: ValueKey('tx-${tx.id}'),
        tx: tx,
        category: catNames[tx.categoryId] ?? 'Category',
        paidWith: tx.cardId == null ? 'Cash' : (cardNames[tx.cardId] ?? 'Card'),
        onTap: () => showTransactionForm(context, existing: tx),
        onDelete: () => onDelete(tx),
      );
}
