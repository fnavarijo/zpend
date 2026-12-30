import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/ui/date_field.dart';

import 'pump.dart';

void main() {
  testWidgets('reports a picked date, and nothing when cancelled', (tester) async {
    final picked = <DateTime>[];
    await pumpComponent(tester, DateField(label: 'Purchase date', date: DateTime(2026, 9, 20), onChanged: picked.add));
    expect(find.text('Sep 20, 2026'), findsOneWidget);

    await tester.tap(find.text('Sep 20, 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(picked, isEmpty);

    await tester.tap(find.text('Sep 20, 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(picked, [DateTime(2026, 9, 15)]);
  });
}
