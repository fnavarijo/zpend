import 'package:material_ui/material_ui.dart';

import '../../core/currency.dart';
import '../../domain/models/models.dart';
import '../../theme/spacing.dart';

/// Where an expense was paid from: cash (always GTQ) or one currency of a card.
typedef Pocket = ({int? cardId, Currency currency});

const Pocket cashPocket = (cardId: null, currency: Currency.gtq);

/// "Paid with": one chip for cash and one for each pocket of [cards].
class PocketChips extends StatelessWidget {
  const PocketChips({super.key, required this.cards, required this.selected, required this.onSelected});

  final List<CreditCard> cards;
  final Pocket selected;
  final ValueChanged<Pocket> onSelected;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.sm,
        children: [
          Text('Paid with', style: Theme.of(context).textTheme.bodyMedium),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.sm,
            children: [
              _chip('Cash', cashPocket),
              for (final card in cards)
                for (final currency in card.currencies)
                  _chip(
                    card.currencies.length > 1 ? '${card.name} ${currency.symbol}' : card.name,
                    (cardId: card.id, currency: currency),
                  ),
            ],
          ),
        ],
      );

  Widget _chip(String label, Pocket pocket) => ChoiceChip(
        label: Text(label),
        selected: selected == pocket,
        onSelected: (_) => onSelected(pocket),
      );
}
