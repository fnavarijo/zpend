import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/currency.dart';
import '../../core/money.dart';
import '../../domain/budget_math.dart';
import '../../domain/models/models.dart';
import '../../domain/statement_period.dart';
import '../../providers.dart';
import '../../theme/spacing.dart';
import '../../ui/amount_field.dart';
import '../../ui/meter.dart';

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
                      for (final c in card.currencies) ...[
                        Meter(
                          consumed: cardStatementSpent(txs, cardId: card.id, currency: c, period: current),
                          limit: card.targetFor(c),
                          currency: c,
                        ),
                        const SizedBox(height: 4),
                      ],
                      const SizedBox(height: 8),
                      Text('Previous · ${fmt.format(previous.start)} – ${fmt.format(previous.end)}',
                          style: Theme.of(context).textTheme.bodySmall),
                      Text(
                        [
                          for (final c in card.currencies)
                            Money.format(cardStatementSpent(txs, cardId: card.id, currency: c, period: previous), c),
                        ].join(' · '),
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
  final gtqTarget = TextEditingController(text: AmountField.initialText(existing?.targetAmount));
  final usdTarget = TextEditingController(text: AmountField.initialText(existing?.usdTargetAmount));
  final usdRate = TextEditingController(text: existing?.usdRate == null ? '' : formatRate(existing!.usdRate!));
  final formKey = GlobalKey<FormState>();
  var cutoff = existing?.cutoffDay ?? 15;
  var archived = existing?.archived ?? false;
  var currencies = {...?existing?.currencies};
  if (currencies.isEmpty) currencies = {Currency.gtq};

  // A pocket with expenses cannot be switched off (SPEC R5).
  final txRepo = ref.read(transactionRepoProvider);
  final locked = <Currency>{
    if (existing != null)
      for (final c in existing.currencies)
        if (await txRepo.hasExpenses(existing.id, c)) c,
  };
  if (!context.mounted) return;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(existing == null ? 'New card' : 'Edit card'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  key: const Key('name'),
                  controller: name,
                  autofocus: existing == null,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a name' : null,
                ),
                const SizedBox(height: 16),
                Text('Currencies', style: Theme.of(ctx).textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<Currency>(
                  key: const Key('currencies'),
                  multiSelectionEnabled: true,
                  segments: [
                    for (final c in Currency.values)
                      ButtonSegment(value: c, label: Text(c.symbol), enabled: !locked.contains(c)),
                  ],
                  selected: currencies,
                  onSelectionChanged: (v) => setState(() => currencies = v),
                ),
                for (final c in locked)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('Has ${c.symbol} expenses — archive the card instead',
                        style: Theme.of(ctx).textTheme.bodySmall),
                  ),
                const SizedBox(height: Spacing.md),
                if (currencies.contains(Currency.gtq)) ...[
                  AmountField(
                      key: const Key('gtqTarget'), controller: gtqTarget, label: 'Q target per statement'),
                  const SizedBox(height: Spacing.md),
                ],
                if (currencies.contains(Currency.usd)) ...[
                  AmountField(
                    key: const Key('usdTarget'),
                    controller: usdTarget,
                    label: r'$ target per statement',
                    currency: Currency.usd,
                  ),
                  const SizedBox(height: Spacing.md),
                  TextFormField(
                    key: const Key('usdRate'),
                    controller: usdRate,
                    decoration: const InputDecoration(labelText: r'Bank rate (Q per $)'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) => parseRate(v ?? '') == null ? 'Enter a rate like 7.85' : null,
                  ),
                  const SizedBox(height: Spacing.md),
                ],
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
  final hasGtq = currencies.contains(Currency.gtq);
  final hasUsd = currencies.contains(Currency.usd);
  final targetAmount = hasGtq ? Money.parse(gtqTarget.text)! : 0;
  final usdTargetAmount = hasUsd ? Money.parse(usdTarget.text)! : 0;
  final rate = hasUsd ? parseRate(usdRate.text) : null;
  if (existing == null) {
    await repo.create(
      name: name.text.trim(),
      cutoffDay: cutoff,
      targetAmount: targetAmount,
      hasGtq: hasGtq,
      hasUsd: hasUsd,
      usdTargetAmount: usdTargetAmount,
      usdRate: rate,
    );
  } else {
    await repo.update(CreditCard(
      id: existing.id,
      name: name.text.trim(),
      cutoffDay: cutoff,
      targetAmount: targetAmount,
      archived: archived,
      hasGtq: hasGtq,
      hasUsd: hasUsd,
      usdTargetAmount: usdTargetAmount,
      usdRate: rate,
    ));
  }
}
