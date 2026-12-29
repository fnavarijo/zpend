import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/app.dart';
import 'package:zpend/core/currency.dart';
import 'package:zpend/data/database.dart';
import 'package:zpend/data/repositories/card_repository.dart';
import 'package:zpend/data/repositories/category_repository.dart';
import 'package:zpend/data/repositories/transaction_repository.dart';
import 'package:zpend/providers.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Widget app() => ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const ZpendApp(),
      );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  Future<void> run(WidgetTester tester, Future<void> Function() body) async {
    try {
      await body();
    } finally {
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  final cardsTab = find.descendant(of: find.byType(NavigationBar), matching: find.text('Cards'));

  Future<void> openNewCardForm(WidgetTester tester) async {
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(cardsTab);
    await settle(tester);
    await tester.tap(find.text('Add a credit card'));
    await settle(tester);
  }

  SegmentedButton<Currency> currencyButton(WidgetTester tester) =>
      tester.widget<SegmentedButton<Currency>>(find.byKey(const Key('currencies')));

  testWidgets('creates a dual-currency card with targets and rate', (tester) => run(tester, () async {
    await openNewCardForm(tester);
    expect(find.byKey(const Key('usdRate')), findsNothing);

    await tester.enterText(find.byKey(const Key('name')), 'Visa');
    await tester.tap(find.text(r'$'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('gtqTarget')), '3000');
    await tester.enterText(find.byKey(const Key('usdTarget')), '200');
    await tester.enterText(find.byKey(const Key('usdRate')), '7.85');
    await tester.tap(find.text('Save'));
    await settle(tester);

    final card = (await tester.runAsync(() => CardRepository(db).getAll()))!.single;
    expect(card.name, 'Visa');
    expect(card.currencies, [Currency.gtq, Currency.usd]);
    expect(card.targetAmount, 300000);
    expect(card.usdTargetAmount, 20000);
    expect(card.usdRate, 7850000);
  }));

  testWidgets('keeps at least one currency selected', (tester) => run(tester, () async {
    await openNewCardForm(tester);
    expect(currencyButton(tester).selected, {Currency.gtq});
    await tester.tap(find.text('Q'));
    await settle(tester);
    expect(currencyButton(tester).selected, {Currency.gtq});
  }));

  testWidgets('rejects invalid rates', (tester) => run(tester, () async {
    await openNewCardForm(tester);
    await tester.enterText(find.byKey(const Key('name')), 'Visa');
    await tester.tap(find.text(r'$'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('gtqTarget')), '3000');
    await tester.enterText(find.byKey(const Key('usdTarget')), '200');

    for (final rate in ['', '0', 'abc', '7.12345']) {
      await tester.enterText(find.byKey(const Key('usdRate')), rate);
      await tester.tap(find.text('Save'));
      await settle(tester);
      expect(find.text('Enter a rate like 7.85'), findsOneWidget, reason: 'rate "$rate"');
    }
    expect(await tester.runAsync(() => CardRepository(db).getAll()), isEmpty);
  }));

  testWidgets('cannot turn off a currency that has expenses', (tester) => run(tester, () async {
    await tester.runAsync(() async {
      final cat = await CategoryRepository(db).create('Food');
      final card = await CardRepository(db)
          .create(name: 'Visa', cutoffDay: 15, targetAmount: 300000, hasUsd: true, usdTargetAmount: 20000, usdRate: 7850000);
      await TransactionRepository(db).add(
          date: DateTime.now(), amount: 1000, categoryId: cat, cardId: card, currency: Currency.usd, rate: 7850000);
    });
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(cardsTab);
    await settle(tester);
    await tester.tap(find.text('Visa'));
    await settle(tester);

    final segments = {for (final s in currencyButton(tester).segments) s.value: s.enabled};
    expect(segments, {Currency.gtq: true, Currency.usd: false});
    expect(find.text(r'Has $ expenses — archive the card instead'), findsOneWidget);
    expect(find.text(r'7.85'), findsOneWidget);
  }));

  testWidgets('dual card shows one meter per pocket in its currency', (tester) => run(tester, () async {
    await tester.runAsync(() async {
      final cat = await CategoryRepository(db).create('Food');
      final card = await CardRepository(db)
          .create(name: 'Visa', cutoffDay: 28, targetAmount: 300000, hasUsd: true, usdTargetAmount: 20000, usdRate: 7850000);
      final tx = TransactionRepository(db);
      await tx.add(date: DateTime.now(), amount: 120000, categoryId: cat, cardId: card);
      await tx.add(
          date: DateTime.now(), amount: 10000, categoryId: cat, cardId: card, currency: Currency.usd, rate: 7850000);
    });
    await tester.pumpWidget(app());
    await settle(tester);

    // Dashboard and Cards tab both show the two pockets.
    expect(find.text('Q 1,200.00 of Q 3,000.00 · 40%'), findsOneWidget);
    expect(find.text(r'$100.00 of $200.00 · 50%'), findsOneWidget);
    await tester.tap(cardsTab);
    await settle(tester);
    expect(find.text('Q 1,200.00 of Q 3,000.00 · 40%'), findsOneWidget);
    expect(find.text(r'$100.00 of $200.00 · 50%'), findsOneWidget);
  }));
}
