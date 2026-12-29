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

  testWidgets('only negative amounts use the error colour', (tester) async {
    await pumpComponent(tester, const Column(children: [AmountText(-100), AmountText(0)]));
    expect(colorOf(tester, '-Q 1.00'), error);
    expect(colorOf(tester, 'Q 0.00'), isNot(error));
  });

  testWidgets('a long amount shrinks to fit a narrow phone', (tester) async {
    useNarrowPhone(tester);
    await pumpComponent(
      tester,
      AmountText(-12345678900, style: AppTheme.light.textTheme.displayMedium),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('-Q 123,456,789.00')).right, lessThanOrEqualTo(360.5));
  });
}
