import 'package:material_ui/material_ui.dart';

import '../../core/currency.dart';
import '../../core/money.dart';

/// Progress bar coloured by the 75 % / 100 % thresholds.
class Meter extends StatelessWidget {
  const Meter({
    super.key,
    required this.consumed,
    required this.limit,
    this.emptyLabel = 'no budget set',
    this.currency = Currency.gtq,
  });

  final int consumed;
  final int limit;
  final Currency currency;

  /// Shown after the amount when [limit] is zero.
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final ratio = Money.ratio(consumed, limit);
    final scheme = Theme.of(context).colorScheme;
    final color = ratio >= 1
        ? scheme.error
        : ratio >= 0.75
            ? Colors.orange
            : scheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(value: ratio.clamp(0, 1).toDouble(), color: color, minHeight: 6),
        const SizedBox(height: 4),
        Text(
          limit > 0
              ? '${Money.format(consumed, currency)} of ${Money.format(limit, currency)} · ${(ratio * 100).round()}%'
              : '${Money.format(consumed, currency)} · $emptyLabel',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
