import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zpend/theme/app_theme.dart';
import 'package:zpend/ui/form_sheet.dart';

import 'pump.dart';

void main() {
  testWidgets('the button stays above the keyboard while the body scrolls', (tester) async {
    useNarrowPhoneWithLargeText(tester);
    var saved = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showFormSheet<void>(
              context,
              builder: (_) => FormSheet(
                title: 'New thing',
                actionLabel: 'Save',
                onAction: () => saved++,
                children: [for (var i = 0; i < 12; i++) TextField(key: Key('field $i'))],
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    const keyboardHeight = 300.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final button = find.widgetWithText(FilledButton, 'Save');
    void expectButtonAboveKeyboard() =>
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(800 - keyboardHeight));

    expectButtonAboveKeyboard();
    await tester.ensureVisible(find.byKey(const Key('field 11')));
    await tester.pumpAndSettle();
    expectButtonAboveKeyboard();
    expect(tester.getRect(find.byKey(const Key('field 11'))).bottom, lessThanOrEqualTo(tester.getRect(button).top));

    await tester.tap(button);
    expect(saved, 1);
  });

  testWidgets('an invalid form scrolls to the topmost invalid field', (tester) async {
    final form = GlobalKey<FormState>();
    Widget field(String name) => TextFormField(
          key: Key(name),
          decoration: InputDecoration(labelText: name),
          validator: (_) => '$name is required',
        );
    Future<void> pump({required bool showFirst}) => tester.pumpWidget(MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Form(
              key: form,
              child: FormSheet(
                title: 'New thing',
                actionLabel: 'Save',
                onAction: () => validateAndReveal(form.currentState!),
                children: [
                  if (showFirst) field('first'),
                  const SizedBox(height: 700),
                  field('last'),
                ],
              ),
            ),
          ),
        ));
    // The first field appears later, so the form knows about it last.
    await pump(showFirst: false);
    await pump(showFirst: true);
    await tester.ensureVisible(find.byKey(const Key('last')));
    await tester.pumpAndSettle();
    expect(find.text('first').hitTestable(), findsNothing);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('first is required').hitTestable(), findsOneWidget);
  });
}
