import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zpend/core/currency.dart';
import 'package:zpend/ui/amount_field.dart';

import 'pump.dart';

void main() {
  for (final (currency, prefix) in [(Currency.gtq, 'Q '), (Currency.usd, r'$ ')]) {
    testWidgets('${currency.name} shows the prefix "$prefix"', (tester) async {
      final controller = TextEditingController(text: '10.00');
      addTearDown(controller.dispose);
      await pumpComponent(tester, AmountField(controller: controller, currency: currency));
      expect(find.text(prefix), findsOneWidget);
    });
  }

  testWidgets('accepts only amounts greater than zero', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final form = GlobalKey<FormState>();
    await pumpComponent(tester, Form(key: form, child: AmountField(controller: controller)));
    for (final (text, valid) in [('', false), ('abc', false), ('0', false), ('12.50', true)]) {
      controller.text = text;
      expect(form.currentState!.validate(), valid, reason: '"$text"');
      await tester.pump();
      expect(find.text('Enter an amount greater than 0'), valid ? findsNothing : findsOneWidget, reason: '"$text"');
    }
  });

  testWidgets('fits a narrow phone with large text', (tester) async {
    useNarrowPhone(tester);
    final controller = TextEditingController(text: '1,234,567.89');
    addTearDown(controller.dispose);
    await pumpComponent(tester, AmountField(controller: controller), textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
