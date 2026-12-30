import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency.dart';
import '../../core/money.dart';
import '../../domain/models/models.dart';
import '../../providers.dart';
import '../../theme/spacing.dart';
import '../../ui/amount_field.dart';
import '../../ui/date_field.dart';
import '../../ui/form_sheet.dart';
import 'pocket_chips.dart';

/// Opens the add/edit sheet. Returns true when a transaction was saved.
Future<bool> showTransactionForm(BuildContext context, {Transaction? existing}) async {
  final saved = await showFormSheet<bool>(context, builder: (_) => TransactionForm(existing: existing));
  return saved ?? false;
}

class TransactionForm extends ConsumerStatefulWidget {
  const TransactionForm({super.key, this.existing});
  final Transaction? existing;

  @override
  ConsumerState<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<TransactionForm> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: AmountField.initialText(widget.existing?.amount));
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late DateTime _date = widget.existing?.date ?? DateTime.now();
  late int? _categoryId = widget.existing?.categoryId;
  late Pocket _pocket = widget.existing == null
      ? cashPocket
      : (cardId: widget.existing!.cardId, currency: widget.existing!.currency);
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Rate for [pocket]: the saved rate when editing within the same pocket
  /// (SPEC R3), otherwise the card's current bank rate (R2).
  int _rateFor(Pocket pocket, List<CreditCard> cards) {
    if (pocket.currency == Currency.gtq) return rateScale;
    final e = widget.existing;
    if (e != null && e.cardId == pocket.cardId && e.currency == pocket.currency) return e.rate;
    return cards.firstWhere((c) => c.id == pocket.cardId).usdRate!;
  }

  Future<void> _save() async {
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      // The message may be scrolled out of view.
      await Scrollable.ensureVisible(invalid.first.context);
      return;
    }
    setState(() => _saving = true);
    final amount = Money.parse(_amount.text)!;
    final date = DateTime(_date.year, _date.month, _date.day);
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    final repo = ref.read(transactionRepoProvider);
    final cardId = _pocket.cardId;
    final currency = _pocket.currency;
    final rate = _rateFor(_pocket, ref.read(cardsProvider).value ?? const []);
    final Transaction saved;
    if (widget.existing == null) {
      final id = await repo.add(
        date: date,
        amount: amount,
        categoryId: _categoryId!,
        cardId: cardId,
        note: note,
        currency: currency,
        rate: rate,
      );
      saved = Transaction(
        id: id,
        date: date,
        amount: amount,
        categoryId: _categoryId!,
        cardId: cardId,
        note: note,
        currency: currency,
        rate: rate,
      );
    } else {
      saved = Transaction(
        id: widget.existing!.id,
        date: date,
        amount: amount,
        categoryId: _categoryId!,
        cardId: cardId,
        note: note,
        currency: currency,
        rate: rate,
      );
      await repo.update(saved);
    }
    final raised = await ref.read(alertServiceProvider).evaluateAfterTransaction(saved);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop(true);
    for (final a in raised) {
      messenger.showSnackBar(SnackBar(content: Text('${a.title}\n${a.body}'), duration: const Duration(seconds: 5)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final cards = ref.watch(cardsProvider).value ?? const [];
    final isNew = widget.existing == null;
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: FormSheet(
        title: isNew ? 'New expense' : 'Edit expense',
        actionLabel: isNew ? 'Add expense' : 'Save',
        onAction: _saving ? null : _save,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AmountField(
              key: const Key('amount'),
              controller: _amount,
              autofocus: isNew,
              currency: _pocket.currency,
              prominent: true,
            ),
            if (_pocket.currency != Currency.gtq)
              _BaseEstimate(amount: _amount, rate: _rateFor(_pocket, cards)),
            const SizedBox(height: Spacing.lg),
            DropdownButtonFormField<int>(
              key: const Key('category'),
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name))],
              validator: (id) => id == null ? 'Pick a category' : null,
              onChanged: (id) => setState(() => _categoryId = id),
            ),
            const SizedBox(height: Spacing.lg),
            Text('Paid with', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Spacing.sm),
            PocketChips(
              cards: cards,
              selected: _pocket,
              onSelected: (pocket) => setState(() => _pocket = pocket),
            ),
            const SizedBox(height: Spacing.lg),
            DateField(
              label: 'Purchase date',
              date: _date,
              onChanged: (date) => setState(() => _date = date),
            ),
            const SizedBox(height: Spacing.lg),
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live quetzal estimate for a foreign-currency [amount] at [rate].
class _BaseEstimate extends StatelessWidget {
  const _BaseEstimate({required this.amount, required this.rate});

  final TextEditingController amount;
  final int rate;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: amount,
        builder: (context, value, _) {
          final cents = Money.parse(value.text);
          if (cents == null || cents <= 0) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: Spacing.xs),
            child: Text(
              '≈ ${Money.format(toBase(cents, rate))} at ${formatRate(rate)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          );
        },
      );
}
