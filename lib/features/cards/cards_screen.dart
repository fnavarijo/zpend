import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../domain/budget_math.dart';
import '../../domain/models/models.dart';
import '../../domain/statement_period.dart';
import '../../providers.dart';
import '../shared/amount_field.dart';
import '../shared/meter.dart';

class CardsScreen extends ConsumerWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardsProvider).value ?? const [];
    final txs = ref.watch(transactionsProvider).value ?? const [];
    final today = DateTime.now();

    if (cards.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No cards yet.'),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => showCardForm(context, ref),
              icon: const Icon(Icons.add_card),
              label: const Text('Add a credit card'),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        for (final card in cards)
          Builder(builder: (context) {
            final current = statementPeriodFor(cutoffDay: card.cutoffDay, date: today);
            final previous = current.previous;
            final fmt = DateFormat.MMMd();
            return Card(
              child: InkWell(
                onTap: () => showCardForm(context, ref, existing: card),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.credit_card),
                          const SizedBox(width: 8),
                          Expanded(child: Text(card.name, style: Theme.of(context).textTheme.titleMedium)),
                          Text('closes on day ${card.cutoffDay}', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('Current statement · ${fmt.format(current.start)} – ${fmt.format(current.end)}'),
                      const SizedBox(height: 4),
                      Meter(
                          consumed: cardStatementSpent(txs, cardId: card.id, period: current),
                          limit: card.targetAmount),
                      const SizedBox(height: 12),
                      Text('Previous · ${fmt.format(previous.start)} – ${fmt.format(previous.end)}',
                          style: Theme.of(context).textTheme.bodySmall),
                      Text(
                        Money.format(cardStatementSpent(txs, cardId: card.id, period: previous)),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

Future<void> showCardForm(BuildContext context, WidgetRef ref, {CreditCard? existing}) async {
  final name = TextEditingController(text: existing?.name ?? '');
  final target = TextEditingController(text: AmountField.initialText(existing?.targetAmount));
  final formKey = GlobalKey<FormState>();
  var cutoff = existing?.cutoffDay ?? 15;
  var archived = existing?.archived ?? false;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(existing == null ? 'New card' : 'Edit card'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                autofocus: existing == null,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a name' : null,
              ),
              AmountField(controller: target, label: 'Target spend per statement'),
              DropdownButtonFormField<int>(
                initialValue: cutoff,
                decoration: const InputDecoration(labelText: 'Statement closes on day'),
                items: [for (var d = 1; d <= 28; d++) DropdownMenuItem(value: d, child: Text('$d'))],
                onChanged: (v) => setState(() => cutoff = v ?? cutoff),
              ),
              if (existing != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Archived'),
                  value: archived,
                  onChanged: (v) => setState(() => archived = v),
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
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (ok != true) return;
  final repo = ref.read(cardRepoProvider);
  final amount = Money.parse(target.text)!;
  if (existing == null) {
    await repo.create(name: name.text.trim(), cutoffDay: cutoff, targetAmount: amount);
  } else {
    await repo.update(CreditCard(
        id: existing.id, name: name.text.trim(), cutoffDay: cutoff, targetAmount: amount, archived: archived));
  }
}
