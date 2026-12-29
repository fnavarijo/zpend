import 'package:material_ui/material_ui.dart';

extension TabularFigures on TextStyle {
  /// Equal-width digits, so amounts line up.
  TextStyle get tabular => copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
