import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zpend/core/currency.dart';
import 'package:zpend/domain/alert_engine.dart';
import 'package:zpend/theme/app_theme.dart';
import 'package:zpend/theme/status_colors.dart';
import 'package:zpend/ui/limit_status.dart';
import 'package:zpend/ui/meter.dart';

import 'pump.dart';

void main() {
  Color? fill(WidgetTester tester) =>
      tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).color;

  for (final (percent, label, color) in [
    (74, 'On track', AppTheme.light.colorScheme.primary),
    (75, 'Near limit', StatusColors.light.warning),
    (100, 'Over limit', StatusColors.light.over),
  ]) {
    testWidgets('$percent% reads "$label"', (tester) async {
      await pumpComponent(tester, Meter(consumed: percent * 100, limit: 10000));
      expect(find.text('Q $percent.00 of Q 100.00 · $percent%'), findsOneWidget);
      expect(find.text(label), findsOneWidget);
      expect(fill(tester), color);
      expect(find.bySemanticsLabel('Q $percent.00 of Q 100.00 · $percent%, $label'), findsOneWidget);
    });
  }

  testWidgets('without a limit it shows no status', (tester) async {
    await pumpComponent(tester, const Meter(consumed: 5000, limit: 0, currency: Currency.usd));
    expect(find.text(r'$50.00 · no budget set'), findsOneWidget);
    for (final status in LimitStatus.values) {
      expect(find.text(status.label), findsNothing);
    }
  });

  testWidgets('falls back to default status colours without the app theme', (tester) async {
    await pumpComponent(tester, const Meter(consumed: 80, limit: 100), theme: ThemeData.dark());
    expect(fill(tester), StatusColors.dark.warning);
  });

  test('status changes at the alert thresholds', () {
    final [warning, over] = alertThresholds;
    expect(LimitStatus.fromRatio((warning - 1) / 100), LimitStatus.normal);
    expect(LimitStatus.fromRatio(warning / 100), LimitStatus.warning);
    expect(LimitStatus.fromRatio((over - 1) / 100), LimitStatus.warning);
    expect(LimitStatus.fromRatio(over / 100), LimitStatus.over);
  });

  testWidgets('fits a narrow phone with large text', (tester) async {
    useNarrowPhone(tester);
    await pumpComponent(tester, const Meter(consumed: 123456789, limit: 100000000), textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
