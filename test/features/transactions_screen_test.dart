import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zpend/core/currency.dart';
import 'package:zpend/data/database.dart' show AppDatabase;
import 'package:zpend/data/repositories/transaction_repository.dart';
import 'package:zpend/domain/models/models.dart';
import 'package:zpend/features/transactions/transactions_screen.dart';
import 'package:zpend/providers.dart';
import 'package:zpend/theme/app_theme.dart';

import '../ui/pump.dart';

/// Records deletes instead of running them.
class _FakeTransactionRepository extends TransactionRepository {
  _FakeTransactionRepository(super.db);
  final deleted = <int>[];

  @override
  Future<void> delete(int id) async => deleted.add(id);
}

void main() {
  final now = DateTime.now();
  // Fixed days of the current month, which is the month the screen opens on.
  DateTime day(int d, [int hour = 0]) => DateTime(now.year, now.month, d, hour);

  late AppDatabase db;
  late _FakeTransactionRepository repo;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = _FakeTransactionRepository(db);
  });
  tearDown(() => db.close());

  Transaction expense(int id, DateTime date, {int amount = 1000, int? cardId, String? note}) =>
      Transaction(id: id, date: date, amount: amount, categoryId: 1, cardId: cardId, note: note);

  Future<void> pump(
    WidgetTester tester, {
    List<Transaction> txs = const [],
    Stream<List<Transaction>> Function()? stream,
    String category = 'Food',
  }) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        transactionRepoProvider.overrideWithValue(repo),
        transactionsProvider.overrideWith((_) => stream?.call() ?? Stream.value(txs)),
        categoriesProvider.overrideWith((_) => Stream.value([Category(id: 1, name: category)])),
        cardsProvider.overrideWith((_) => Stream.value(
            const [CreditCard(id: 1, name: 'Mastercard Black Platinum', cutoffDay: 15, targetAmount: 0)])),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const Scaffold(body: TransactionsScreen())),
    ));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('groups expenses by day, newest first', (tester) async {
    await pump(tester, txs: [
      expense(3, day(9, 18), amount: 300),
      expense(2, day(9, 8), amount: 200),
      expense(1, day(4), amount: 100),
    ]);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    String header(int d) => DateFormat.MMMEd().format(day(d));

    final tops = [top(header(9)), top('Q 3.00'), top('Q 2.00'), top(header(4)), top('Q 1.00')];
    expect(tops, [...tops]..sort());
  });

  testWidgets('shows only the expenses of the selected month', (tester) async {
    await pump(tester, txs: [
      expense(2, day(4), amount: 200),
      expense(1, DateTime(now.year, now.month - 1, 4), amount: 100),
    ]);
    expect(find.text('Q 2.00'), findsOneWidget);
    expect(find.text('Q 1.00'), findsNothing);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pump();
    expect(find.text('Q 2.00'), findsNothing);
    expect(find.text('Q 1.00'), findsOneWidget);
  });

  testWidgets('rows show the payment method and note, with amounts aligned right', (tester) async {
    await pump(tester, txs: [
      expense(2, day(4), amount: 123456, cardId: 1, note: 'Team lunch'),
      expense(1, day(4), amount: 500),
    ]);
    expect(find.text('Mastercard Black Platinum · Team lunch'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(tester.getRect(find.text('Q 1,234.56')).right, tester.getRect(find.text('Q 5.00')).right);
  });

  testWidgets('swiping only reveals Delete, and tapping it deletes that expense', (tester) async {
    await pump(tester, txs: [expense(2, day(4), amount: 200), expense(1, day(4), amount: 100)]);
    expect(find.text('Delete'), findsNothing);

    await tester.fling(find.text('Q 1.00'), const Offset(-700, 0), 2000);
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsOneWidget);
    expect(repo.deleted, isEmpty);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(repo.deleted, [1]);
  });

  testWidgets('opening a row closes the one already open', (tester) async {
    await pump(tester, txs: [expense(2, day(4), amount: 200), expense(1, day(4), amount: 100)]);
    double left(String amount) => tester.getRect(find.text(amount)).left;
    final closed = (left('Q 2.00'), left('Q 1.00'));

    await tester.drag(find.byType(Slidable).last, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(left('Q 1.00'), lessThan(closed.$2));

    await tester.drag(find.byType(Slidable).first, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(left('Q 2.00'), lessThan(closed.$1));
    expect(left('Q 1.00'), closed.$2);
  });

  testWidgets('screen readers can delete without swiping', (tester) async {
    await pump(tester, txs: [expense(1, day(4))]);
    final node = tester.getSemantics(find.text('Food'));
    expect(node.label, isNot(contains(DateFormat.MMMEd().format(day(4)))), reason: 'the date is read on its own');
    tester.binding.performSemanticsAction(SemanticsActionEvent(
      type: SemanticsAction.customAction,
      viewId: tester.view.viewId,
      nodeId: node.id,
      arguments: CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'Delete')),
    ));
    await tester.pump();
    expect(repo.deleted, [1]);
  });

  testWidgets('tapping a row opens the edit form', (tester) async {
    await pump(tester, txs: [expense(1, day(4))]);
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    expect(find.text('Edit expense'), findsOneWidget);
  });

  testWidgets('a month without expenses offers to log one', (tester) async {
    await pump(tester);
    expect(find.text('No expenses this month.'), findsOneWidget);
    await tester.tap(find.text('Log an expense'));
    await tester.pumpAndSettle();
    expect(find.text('New expense'), findsOneWidget);
  });

  testWidgets('loading does not look like an empty month', (tester) async {
    final txs = StreamController<List<Transaction>>();
    await pump(tester, stream: () => txs.stream);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('No expenses this month.'), findsNothing);
  });

  testWidgets('a failed load offers a retry that recovers', (tester) async {
    var failing = true;
    await pump(
      tester,
      stream: () => failing ? Stream.error(Exception('disk')) : Stream.value([expense(1, day(4))]),
    );
    expect(find.text("Couldn't load your data."), findsOneWidget);

    failing = false;
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Food'), findsOneWidget);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('category and amount share a line on a narrow phone at text scale $scale', (tester) async {
      useNarrowPhoneWithLargeText(tester);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await pump(tester, txs: [expense(2, day(4), amount: 12345678901234), expense(1, day(4), amount: 500)]);

      expect(tester.takeException(), isNull);
      final long = tester.getRect(find.text('Q 123,456,789,012.34'));
      final short = tester.getRect(find.text('Q 5.00'));
      expect(long.left, greaterThan(100), reason: 'the category keeps some room');
      expect(long.right, closeTo(short.right, 0.1));
      expect(tester.getRect(find.text('Food').last).center.dy, closeTo(short.center.dy, 1));
    });
  }

  for (final (label, filled) in [('filled', true), ('empty', false)]) {
    testWidgets('$label list fits a narrow phone with large text', (tester) async {
      useNarrowPhoneWithLargeText(tester);
      await pump(
        tester,
        category: 'Groceries and household supplies',
        txs: [
          if (filled) ...[
            Transaction(
              id: 2,
              date: day(4),
              amount: 123456789,
              categoryId: 1,
              cardId: 1,
              note: 'Birthday party for the whole family',
              currency: Currency.usd,
              rate: 7850000,
            ),
            expense(1, day(4), amount: 500),
          ],
        ],
      );
      expect(tester.takeException(), isNull);
      if (!filled) return;

      // The amounts stay inside the row and line up at its right edge.
      final long = tester.getRect(find.text(r'$1,234,567.89 · ≈ Q 9,691,357.94'));
      expect(long.left, greaterThanOrEqualTo(0));
      expect(long.right, closeTo(tester.getRect(find.text('Q 5.00')).right, 0.1));
      await tester.drag(find.text('Q 5.00'), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
