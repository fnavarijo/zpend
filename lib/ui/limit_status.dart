import 'package:material_ui/material_ui.dart';

import '../theme/status_colors.dart';

/// How close spending is to a limit.
///
/// The 75 % and 100 % boundaries must match the alert engine's thresholds.
enum LimitStatus {
  normal('On track', null),
  warning('Near limit', Icons.warning_amber),
  over('Over limit', Icons.error_outline);

  const LimitStatus(this.label, this.icon);

  factory LimitStatus.fromRatio(double ratio) => ratio >= 1
      ? over
      : ratio >= 0.75
          ? warning
          : normal;

  final String label;
  final IconData? icon;

  Color color(BuildContext context) => switch (this) {
        normal => Theme.of(context).colorScheme.primary,
        warning => StatusColors.of(context).warning,
        over => StatusColors.of(context).over,
      };
}
