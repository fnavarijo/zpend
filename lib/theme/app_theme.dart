import 'package:material_ui/material_ui.dart';

import 'spacing.dart';
import 'status_colors.dart';

abstract final class AppTheme {
  static final light = _build(Brightness.light);
  static final dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: Colors.teal, brightness: brightness);
    final base = ThemeData(colorScheme: scheme);
    const buttonSize = Size(64, 48);
    return base.copyWith(
      extensions: [brightness == Brightness.dark ? StatusColors.dark : StatusColors.light],
      textTheme: base.textTheme.copyWith(
        displayMedium: base.textTheme.displayMedium?.copyWith(fontWeight: FontWeight.w500),
      ),
      inputDecorationTheme: const InputDecorationThemeData(
        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.md))),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
        clipBehavior: Clip.antiAlias,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.sm)),
      ),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: buttonSize)),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: buttonSize)),
    );
  }
}

extension TabularFigures on TextStyle {
  /// Equal-width digits, so amounts line up.
  TextStyle get tabular => copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
