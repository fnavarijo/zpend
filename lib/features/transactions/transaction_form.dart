import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../domain/models/models.dart';
import '../../providers.dart';
import '../shared/amount_field.dart';

/// Opens the add/edit sheet. Returns true when a transaction was saved.
Future<bool> showTransactionForm(BuildContext context, {Transaction? existing}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: TransactionForm(existing: existing),
    ),
  );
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
  late int? _cardId = widget.existing?.cardId;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _categoryId == null) {
      if (_categoryId == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pick a category')));
      }
      return;
    }
    setState(() => _saving = true);
    final amount = Money.parse(_amount.text)!;
    final date = DateTime(_date.year, _date.month, _date.day);
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    final repo = ref.read(transactionRepoProvider);
    final Transaction saved;
    if (widget.existing == null) {
      final id = await repo.add(date: date, amount: amount, categoryId: _categoryId!, cardId: _cardId, note: note);
      saved = Transaction(id: id, date: date, amount: amount, categoryId: _categoryId!, cardId: _cardId, note: note);
    } else {
      saved = Transaction(
          id: widget.existing!.id, date: date, amount: amount, categoryId: _categoryId!, cardId: _cardId, note: note);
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
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.existing == null ? 'New expense' : 'Edit expense',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              AmountField(controller: _amount, autofocus: widget.existing == null),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                key: const Key('category'),
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name))],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                key: const Key('card'),
                initialValue: _cardId,
                decoration: const InputDecoration(labelText: 'Paid with'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('Cash / debit')),
                  for (final c in cards) DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
                ],
                onChanged: (v) => setState(() => _cardId = v),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: Text(DateFormat.yMMMd().format(_date)),
                subtitle: const Text('Purchase date'),
                onTap: _pickDate,
              ),
              TextFormField(controller: _note, decoration: const InputDecoration(labelText: 'Note (optional)')),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(widget.existing == null ? 'Add expense' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
