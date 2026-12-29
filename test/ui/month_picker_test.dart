import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/core/month.dart';
import 'package:zpend/ui/month_picker.dart';

import 'pump.dart';

void main() {
  testWidgets('shows the month and reports each arrow', (tester) async {
    final taps = <String>[];
    await pumpComponent(
      tester,
      MonthPicker(
        month: const YearMonth(2026, 12),
        onPrevious: () => taps.add('previous'),
        onNext: () => taps.add('next'),
      ),
    );
    expect(find.text('December 2026'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.tap(find.byTooltip('Next month'));
    expect(taps, ['previous', 'next']);
  });

  testWidgets('fits a narrow phone with large text', (tester) async {
    useNarrowPhone(tester);
    await pumpComponent(
      tester,
      MonthPicker(month: const YearMonth(2026, 9), onPrevious: () {}, onNext: () {}),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
