import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/core/currency.dart';
import 'package:zpend/data/database.dart';
import 'package:zpend/data/repositories/card_repository.dart';
import 'package:zpend/data/repositories/category_repository.dart';
import 'package:zpend/data/repositories/transaction_repository.dart';
import 'package:zpend/domain/models/models.dart';
import 'package:zpend/features/transactions/transaction_form.dart';
import 'package:zpend/providers.dart';
import 'package:zpend/theme/app_theme.dart';

import '../ui/pump.dart';

void main() {
  late AppDatabase db;
  late int food;
  late int visa;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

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

  /// Seeds a category, a dual-currency card (rate 7.85) and a GTQ-only card.
  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
        food = await CategoryRepository(db).create('Food');
        visa = await CardRepository(db).create(
            name: 'Visa', cutoffDay: 15, targetAmount: 300000, hasUsd: true, usdTargetAmount: 20000, usdRate: 7850000);
        await CardRepository(db).create(name: 'BI', cutoffDay: 10, targetAmount: 100000);
      });

  Future<void> openForm(WidgetTester tester, {Transaction? existing, ThemeData? theme}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showTransactionForm(context, existing: existing),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Future<List<Transaction>> saved(WidgetTester tester) async => (await tester.runAsync(() => TransactionRepository(db).getAll()))!;

  testWidgets('shows one chip per pocket', (tester) => run(tester, () async {
    await seed(tester);
    await openForm(tester);
    for (final label in ['Cash', 'Visa Q', r'Visa $', 'BI']) {
      expect(find.widgetWithText(ChoiceChip, label), findsOneWidget, reason: label);
    }
  }));

  testWidgets(r'saves a $ expense with the card rate and shows the Q preview', (tester) => run(tester, () async {
    await seed(tester);
    await openForm(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, r'Visa $'));
    await settle(tester);
    expect(find.text(r'$ '), findsOneWidget);

    await tester.enterText(find.byKey(const Key('amount')), '100');
    await tester.pump();
    expect(find.text('≈ Q 785.00 at 7.85'), findsOneWidget);

    await tester.tap(find.byKey(const Key('category')));
    await settle(tester);
    await tester.tap(find.text('Food').last);
    await settle(tester);
    await tester.tap(find.text('Add expense'));
    await settle(tester);

    final t = (await saved(tester)).single;
    expect(t.cardId, visa);
    expect((t.amount, t.currency, t.rate, t.baseAmount), (10000, Currency.usd, 7850000, 78500));
  }));

  testWidgets('editing keeps the saved rate unless the pocket changes', (tester) => run(tester, () async {
    await seed(tester);
    final id = (await tester.runAsync(() => TransactionRepository(db).add(
        date: DateTime(2026, 9, 20), amount: 10000, categoryId: food, cardId: visa, currency: Currency.usd, rate: 7850000)))!;
    // The bank rate moved after the purchase.
    await tester.runAsync(() async {
      final card = (await CardRepository(db).getAll()).firstWhere((c) => c.id == visa);
      await CardRepository(db).update(card.copyWith(usdRate: 8000000));
    });
    var existing = (await saved(tester)).single;

    await openForm(tester, existing: existing);
    await tester.enterText(find.byKey(const Key('amount')), '200');
    await tester.pump();
    expect(find.text('≈ Q 1,570.00 at 7.85'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle(tester);
    existing = (await saved(tester)).single;
    expect((existing.id, existing.amount, existing.rate), (id, 20000, 7850000));

    await openForm(tester, existing: existing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Visa Q'));
    await settle(tester);
    expect(find.textContaining('≈'), findsNothing);
    await tester.tap(find.text('Save'));
    await settle(tester);
    final t = (await saved(tester)).single;
    expect((t.currency, t.rate, t.baseAmount), (Currency.gtq, rateScale, 20000));
  }));

  testWidgets('many dual cards fit without overflow', (tester) => run(tester, () async {
    await tester.runAsync(() async {
      await CategoryRepository(db).create('Food');
      for (final name in ['Visa Gold', 'Mastercard Black', 'Amex Platinum']) {
        await CardRepository(db).create(
            name: name, cutoffDay: 15, targetAmount: 0, hasUsd: true, usdTargetAmount: 0, usdRate: 7850000);
      }
    });
    await openForm(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(ChoiceChip), findsNWidgets(7));
  }));

  testWidgets('a missing category shows a message beside the field until one is picked', (tester) => run(tester, () async {
    await seed(tester);
    await openForm(tester);
    await tester.enterText(find.byKey(const Key('amount')), '100');
    await tester.tap(find.text('Add expense'));
    await settle(tester);
    expect(
      find.descendant(of: find.byKey(const Key('category')), matching: find.text('Pick a category')),
      findsOneWidget,
    );
    expect(await saved(tester), isEmpty);

    await tester.tap(find.byKey(const Key('category')));
    await settle(tester);
    await tester.tap(find.text('Food').last);
    await settle(tester);
    expect(find.text('Pick a category'), findsNothing);
  }));

  testWidgets('fits a narrow phone with large text and scrolls to an invalid field', (tester) => run(tester, () async {
    useNarrowPhoneWithLargeText(tester);
    await seed(tester);
    const longName = 'Food, groceries and eating out';
    await tester.runAsync(() => CategoryRepository(db).create(longName));
    await openForm(tester, theme: AppTheme.light);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await settle(tester);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, r'Visa $'));
    await tester.tap(find.widgetWithText(ChoiceChip, r'Visa $'));
    await tester.enterText(find.byKey(const Key('amount')), '12345.67');
    await tester.ensureVisible(find.text('Note (optional)'));
    await settle(tester);
    expect(find.text('Category').hitTestable(), findsNothing);

    await tester.tap(find.text('Add expense'));
    await settle(tester);
    expect(find.text('Pick a category').hitTestable(), findsOneWidget);

    await tester.tap(find.byKey(const Key('category')));
    await settle(tester);
    await tester.tap(find.text(longName).last);
    await settle(tester);
    expect(tester.takeException(), isNull);
  }));
}
