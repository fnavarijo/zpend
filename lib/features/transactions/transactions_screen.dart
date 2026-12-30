import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/month.dart';
import '../../domain/models/models.dart';
import '../../providers.dart';
import '../../theme/spacing.dart';
import '../../ui/empty_state.dart';
import '../../ui/month_picker.dart';
import '../../ui/section_header.dart';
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
    final days = _byDay(txs.where((tx) => month.contains(tx.date)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
          child: MonthPicker(month: month, onPrevious: onPreviousMonth, onNext: onNextMonth),
        ),
        Expanded(
          child: days.isEmpty
              ? SingleChildScrollView(
                  padding: const EdgeInsets.all(Spacing.lg),
                  child: EmptyState(
                    message: 'No expenses this month.',
                    action: (label: 'Log an expense', onPressed: () => showTransactionForm(context)),
                  ),
                )
              // Keeps at most one row open.
              : SlidableAutoCloseBehavior(
                  child: ListView(
                    // Room at the bottom so the last row can scroll clear of the add button.
                    padding: const EdgeInsets.only(bottom: 96),
                    children: [
                      for (final MapEntry(key: day, value: dayTxs) in days.entries)
                        Column(
                          key: ValueKey(day),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
                              child: SectionHeader(DateFormat.MMMEd().format(day)),
                            ),
                            for (final tx in dayTxs) _row(context, tx),
                          ],
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  /// Groups [txs] by day, keeping their order: newest first.
  Map<DateTime, List<Transaction>> _byDay(Iterable<Transaction> txs) {
    final days = <DateTime, List<Transaction>>{};
    for (final tx in txs) {
      days.putIfAbsent(DateUtils.dateOnly(tx.date), () => []).add(tx);
    }
    return days;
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
