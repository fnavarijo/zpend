import 'package:material_ui/material_ui.dart';

/// Colours for a limit that is close to being, or has been, reached.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({required this.warning, required this.over});

  /// Going over a limit uses Material's error colour; only the warning is ours.
  factory StatusColors.from(ColorScheme scheme) => StatusColors(
        warning: scheme.brightness == Brightness.dark ? const Color(0xFFFFB870) : const Color(0xFF8A5000),
        over: scheme.error,
      );

  /// The theme's colours, or the defaults when the app theme isn't installed.
  static StatusColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<StatusColors>() ?? StatusColors.from(theme.colorScheme);
  }

  final Color warning;
  final Color over;

  @override
  StatusColors copyWith({Color? warning, Color? over}) =>
      StatusColors(warning: warning ?? this.warning, over: over ?? this.over);

  @override
  StatusColors lerp(StatusColors? other, double t) => other == null
      ? this
      : StatusColors(warning: Color.lerp(warning, other.warning, t)!, over: Color.lerp(over, other.over, t)!);
}
