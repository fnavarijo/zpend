import 'package:material_ui/material_ui.dart';

import '../../theme/spacing.dart';
import '../../theme/text_styles.dart';
import '../../ui/amount_text.dart';

/// A label and its amount on one line, or on two when they don't fit.
class LabelledAmount extends StatelessWidget {
  const LabelledAmount({super.key, required this.label, required this.cents, this.sharePercent});
  final Widget label;
  final int cents;
  final int? sharePercent;

  @override
  Widget build(BuildContext context) {
    final share = sharePercent;
    return MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: Spacing.sm,
        children: [
          label,
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Spacing.sm,
            children: [
              Flexible(child: AmountText(cents)),
              if (share != null) _Share(share),
            ],
          ),
        ],
      ),
    );
  }
}

/// A percentage that always takes the width of "100%", so the amounts beside
/// it line up across rows.
class _Share extends StatelessWidget {
  const _Share(this.percent);
  final int percent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant).tabular;
    return Stack(
      alignment: AlignmentDirectional.centerEnd,
      children: [
        ExcludeSemantics(child: Visibility.maintain(visible: false, child: Text('100%', style: style))),
        Text('$percent%', style: style),
      ],
    );
  }
}
