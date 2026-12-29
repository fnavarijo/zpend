import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/core/currency.dart';
import 'package:zpend/ui/meter.dart';
import 'package:zpend/ui/statement_meters.dart';

import 'pump.dart';

void main() {
  const q = (currency: Currency.gtq, spent: 246000, target: 300000);
  const usd = (currency: Currency.usd, spent: 21000, target: 20000);

  StatementMeters statement(List<PocketSpend> pockets) => StatementMeters(
        cardName: 'Mastercard Black',
        start: DateTime(2026, 12, 16),
        end: DateTime(2027, 1, 15),
        pockets: pockets,
      );

  testWidgets('shows the card, the statement dates and its pocket', (tester) async {
    await pumpComponent(tester, statement([q]));
    expect(find.text('Mastercard Black'), findsOneWidget);
    expect(find.text('Statement Dec 16 – Jan 15'), findsOneWidget);
    expect(find.byType(Meter), findsOneWidget);
  });

  testWidgets('keeps each pocket in its own currency', (tester) async {
    await pumpComponent(tester, statement([q, usd]));
    expect(find.text('Q 2,460.00 of Q 3,000.00 · 82%'), findsOneWidget);
    expect(find.text(r'$210.00 of $200.00 · 105%'), findsOneWidget);
  });

  testWidgets('fits a narrow phone with large text', (tester) async {
    useNarrowPhone(tester);
    await pumpComponent(tester, statement([q, usd]), textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
