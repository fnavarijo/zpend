import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zpend/features/dashboard/category_donut.dart';
import 'package:zpend/theme/app_theme.dart';

void main() {
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    final scheme = theme.colorScheme;
    test('slice shades are distinct and readable in ${scheme.brightness.name}', () {
      double contrast(Color shade) {
        final [darker, lighter] = [shade.computeLuminance(), scheme.surface.computeLuminance()]..sort();
        return (lighter + 0.05) / (darker + 0.05);
      }

      final ranked = [for (var rank = 1; rank <= rankedCategories; rank++) rankColor(scheme, rank)];
      final other = rankColor(scheme, null);
      expect({...ranked, other}, hasLength(rankedCategories + 1));
      expect(ranked.map(contrast), everyElement(greaterThanOrEqualTo(4.5)), reason: 'they carry a number');
      expect(contrast(other), greaterThanOrEqualTo(3));
    });
  }
}
