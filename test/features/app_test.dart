import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/app.dart';
import 'package:zpend/data/database.dart';
import 'package:zpend/data/repositories/category_repository.dart';
import 'package:zpend/data/repositories/income_repository.dart';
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
}
