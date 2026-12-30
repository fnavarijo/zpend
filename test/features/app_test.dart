import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/app.dart';
import 'package:zpend/core/currency.dart';
import 'package:zpend/data/database.dart';
import 'package:zpend/data/repositories/card_repository.dart';
import 'package:zpend/data/repositories/category_repository.dart';
import 'package:zpend/data/repositories/income_repository.dart';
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

  /// Drift runs queries behind stream refreshes scheduled on the fake clock,
  /// so alternate real async waits with timed pumps until the UI is idle.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  /// Runs [body], then unmounts inside the test body so snackbar and drift
  /// stream-close timers run before the database is closed in tearDown.
  Future<void> run(WidgetTester tester, Future<void> Function() body) async {
    try {
      await body();
    } finally {
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  testWidgets('shell renders four tabs and navigates', (tester) => run(tester, () async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Spent vs. earned'), findsOneWidget);
    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();
    expect(find.text('To be assigned'), findsOneWidget);
    await tester.tap(find.text('Cards'));
    await tester.pumpAndSettle();
    expect(find.text('Add a credit card'), findsOneWidget);
  }));

  testWidgets('adding an expense shows it in the list and updates the dashboard', (tester) => run(tester, () async {
    await CategoryRepository(db).create('Food');
    await IncomeRepository(db).add(date: DateTime.now(), amount: 100000);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add expense'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '800');
    await tester.tap(find.byKey(const Key('category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add expense'));
    await settle(tester);

    // 80% of income: the month alert fires and shows a banner.
    expect(find.textContaining('Spending at 80%'), findsOneWidget);
    await tester.tap(find.text('Expenses'));
    await tester.pumpAndSettle();
    expect(find.text('Food'), findsOneWidget);
  }));

  testWidgets('expense rows show the original amount and, for \$, the Q estimate', (tester) => run(tester, () async {
    await tester.runAsync(() async {
      final food = await CategoryRepository(db).create('Food');
      final visa = await CardRepository(db)
          .create(name: 'Visa', cutoffDay: 15, targetAmount: 0, hasUsd: true, usdTargetAmount: 0, usdRate: 7850000);
      final tx = TransactionRepository(db);
      await tx.add(date: DateTime.now(), amount: 12000, categoryId: food);
      await tx.add(
          date: DateTime.now(), amount: 10000, categoryId: food, cardId: visa, currency: Currency.usd, rate: 7850000);
    });
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Expenses'));
    await settle(tester);

    expect(find.text('Q 120.00'), findsOneWidget);
    expect(find.text(r'$100.00 · ≈ Q 785.00'), findsOneWidget);
  }));

  testWidgets('deleting an expense removes it and leaves the others usable', (tester) => run(tester, () async {
    await tester.runAsync(() async {
      final food = await CategoryRepository(db).create('Food');
      final fun = await CategoryRepository(db).create('Fun');
      final tx = TransactionRepository(db);
      await tx.add(date: DateTime.now(), amount: 100, categoryId: food);
      await tx.add(date: DateTime.now(), amount: 200, categoryId: fun);
    });
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Expenses'));
    await settle(tester);

    await tester.drag(find.text('Food'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(find.text('Food'), findsNothing);
    final left = await tester.runAsync(TransactionRepository(db).getAll);
    expect([for (final t in left!) t.amount], [200]);

    await tester.tap(find.text('Fun'));
    await tester.pumpAndSettle();
    expect(find.text('Edit expense'), findsOneWidget);
  }));
}
