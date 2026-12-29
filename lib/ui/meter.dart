import 'package:material_ui/material_ui.dart';

import '../core/currency.dart';
import '../core/money.dart';
import '../theme/app_theme.dart';
import '../theme/spacing.dart';
import 'limit_status.dart';

/// Spending against a limit, with its [LimitStatus] in colour and words.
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
    final theme = Theme.of(context);
    final ratio = Money.ratio(consumed, limit);
    final status = LimitStatus.fromRatio(ratio);
    final color = status.color(context);
    final spent = Money.format(consumed, currency);
    final hasLimit = limit > 0;
    final detail = hasLimit
        ? '$spent of ${Money.format(limit, currency)} · ${(ratio * 100).round()}%'
        : '$spent · $emptyLabel';
    final small = (theme.textTheme.bodySmall ?? const TextStyle())
        .copyWith(color: theme.colorScheme.onSurfaceVariant)
        .tabular;

    return Semantics(
      label: hasLimit ? '$detail, ${status.label}' : detail,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: ratio.clamp(0, 1).toDouble(),
            color: color,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            minHeight: 8,
            borderRadius: BorderRadius.circular(Spacing.xs),
          ),
          const SizedBox(height: Spacing.xs),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: Spacing.sm,
            children: [
              Text(detail, style: small),
              if (hasLimit) _StatusLabel(status: status, style: small),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status, required this.style});
  final LimitStatus status;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final icon = status.icon;
    if (icon == null) return Text(status.label, style: style);
    final color = status.color(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: MediaQuery.textScalerOf(context).scale(14), color: color),
        const SizedBox(width: Spacing.xs),
        Flexible(child: Text(status.label, style: style.copyWith(color: color))),
      ],
    );
  }
}
