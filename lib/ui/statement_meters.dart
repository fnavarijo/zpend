import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/currency.dart';
import '../theme/spacing.dart';
import 'meter.dart';

/// Spending on one currency of a card, in that currency's cents.
typedef PocketSpend = ({Currency currency, int spent, int target});

/// A card statement: its name, its dates, and one [Meter] per pocket.
class StatementMeters extends StatelessWidget {
  const StatementMeters({
    super.key,
    required this.cardName,
    required this.start,
    required this.end,
    required this.pockets,
  });

  final String cardName;
  final DateTime start;
  final DateTime end;
  final List<PocketSpend> pockets;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final day = DateFormat.MMMd();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Spacing.sm,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Spacing.sm,
          children: [
            Text(cardName, style: theme.textTheme.bodyMedium),
            Text(
              'Statement ${day.format(start)} – ${day.format(end)}',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        for (final p in pockets) Meter(consumed: p.spent, limit: p.target, currency: p.currency),
      ],
    );
  }
}
