import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zpend/core/currency.dart';
import 'package:zpend/theme/app_theme.dart';
import 'package:zpend/ui/amount_text.dart';

import 'pump.dart';

void main() {
  Color? colorOf(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).style?.color;
  final error = AppTheme.light.colorScheme.error;

  testWidgets('formats the amount in its currency', (tester) async {
    await pumpComponent(tester, const AmountText(123456, currency: Currency.usd));
    expect(colorOf(tester, r'$1,234.56'), isNot(error));
  });

  testWidgets('shows the quetzal estimate after a foreign amount', (tester) async {
    await pumpComponent(tester, const AmountText(10000, currency: Currency.usd, estimate: 78500));
    expect(find.text(r'$100.00 · ≈ Q 785.00'), findsOneWidget);
  });

  testWidgets('uses equal-width digits', (tester) async {
    await pumpComponent(tester, const AmountText(100));
    expect(tester.widget<Text>(find.text('Q 1.00')).style?.fontFeatures, [const FontFeature.tabularFigures()]);
  });

  testWidgets('only negative amounts use the error colour', (tester) async {
    await pumpComponent(tester, const Column(children: [AmountText(-100), AmountText(0)]));
    expect(colorOf(tester, '-Q 1.00'), error);
    expect(colorOf(tester, 'Q 0.00'), isNot(error));
  });

  testWidgets('a long amount shrinks to fit a narrow phone', (tester) async {
    useNarrowPhoneWithLargeText(tester);
    await pumpComponent(
      tester,
      AmountText(-12345678900, style: AppTheme.light.textTheme.displayMedium),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('-Q 123,456,789.00')).right, lessThanOrEqualTo(360.5));
  });
}
