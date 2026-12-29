import 'package:material_ui/material_ui.dart';

/// Colours for a limit that is close to being, or has been, reached.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({required this.warning, required this.over});

  static const light = StatusColors(warning: Color(0xFF8A5000), over: Color(0xFFBA1A1A));
  static const dark = StatusColors(warning: Color(0xFFFFB870), over: Color(0xFFFFB4AB));

  /// The theme's colours, or the defaults when the app theme isn't installed.
  static StatusColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<StatusColors>() ?? (theme.brightness == Brightness.dark ? dark : light);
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
