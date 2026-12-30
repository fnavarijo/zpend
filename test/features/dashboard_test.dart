import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zpend/core/currency.dart';
import 'package:zpend/core/month.dart';
import 'package:zpend/domain/models/models.dart';
import 'package:zpend/features/dashboard/dashboard_screen.dart';
import 'package:zpend/providers.dart';
import 'package:zpend/theme/app_theme.dart';

import '../ui/pump.dart';

void main() {
  final now = DateTime.now();
  final month = YearMonth.fromDate(now).key;
  const names = {1: 'Rent', 2: 'Food', 3: 'Fun', 4: 'Gifts', 5: 'Travel', 6: 'Pets', 7: 'Books'};
  late List<String> taps;
  setUp(() => taps = []);

  Transaction expense(int categoryId, int amount) => Transaction(
      id: categoryId, date: now, amount: amount, categoryId: categoryId, cardId: null, note: null);

  Future<void> pump(
    WidgetTester tester, {
    List<Transaction> txs = const [],
    int earned = 0,
    Map<int, int> assigned = const {},
    List<CreditCard> cards = const [],
    Stream<List<IncomeEntry>> Function()? income,
  }) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        transactionsProvider.overrideWith((_) => Stream.value(txs)),
        incomeProvider.overrideWith(
            (_) => income?.call() ?? Stream.value([if (earned > 0) IncomeEntry(id: 1, date: now, amount: earned)])),
        assignmentsProvider.overrideWith((_) => Stream.value([
              for (final MapEntry(:key, :value) in assigned.entries)
                Assignment(id: key, categoryId: key, month: month, amount: value),
            ])),
        cardsProvider.overrideWith((_) => Stream.value(cards)),
        categoriesProvider.overrideWith(
            (_) => Stream.value([for (final MapEntry(:key, :value) in names.entries) Category(id: key, name: value)])),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: DashboardScreen(onAddCard: () => taps.add('card'), onAddExpense: () => taps.add('expense')),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('leads with what is left and what is unassigned', (tester) async {
    await pump(tester, earned: 1200000, txs: [expense(1, 876000)], assigned: {1: 1155000});
    expect(find.text('Left this month'), findsOneWidget);
    expect(find.text('Q 3,240.00'), findsOneWidget);
    expect(find.text('Q 8,760.00 of Q 12,000.00 · 73%'), findsOneWidget);
    expect(find.text('Q 450.00'), findsOneWidget);
  });

  testWidgets('category rows show a budget meter only from 75%', (tester) async {
    tester.view.physicalSize = const Size(2400, 4800); // Tall enough to build every row.
    addTearDown(tester.view.reset);
    await pump(
      tester,
      earned: 1000000,
      txs: [expense(1, 7400), expense(2, 7500), expense(3, 10500), expense(4, 5000)],
      assigned: {1: 10000, 2: 10000, 3: 10000},
    );
    for (final name in names.values.take(4)) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Q 74.00'), findsOneWidget);
    expect(find.textContaining('of Q 100.00'), findsNWidgets(2));
    expect(find.text('Q 75.00 of Q 100.00 · 75%'), findsOneWidget);
    expect(find.text('Q 105.00 of Q 100.00 · 105%'), findsOneWidget);
  });

  testWidgets('category amounts line up whatever the width of their share', (tester) async {
    await pump(tester, txs: [expense(1, 9200), expense(2, 800)]);
    expect(find.text('92%'), findsOneWidget);
    expect(find.text('8%'), findsOneWidget);
    expect(tester.getRect(find.text('Q 92.00')).right, tester.getRect(find.text('Q 8.00')).right);
    expect(find.bySemanticsLabel(RegExp(r'^Food\s+Q 8\.00\s+8%$')), findsOneWidget);
  });

  testWidgets(r'a $ expense that rounds to zero quetzales does not break the shares', (tester) async {
    await pump(tester, txs: [
      Transaction(
        id: 1,
        date: now,
        amount: 1,
        categoryId: 1,
        cardId: 1,
        note: null,
        currency: Currency.usd,
        rate: 100000,
      ),
    ]);
    expect(find.text('Rent'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(find.byType(PieChart), findsNothing);
  });

  PieChart donut(WidgetTester tester) => tester.widget<PieChart>(find.byType(PieChart));

  for (final (count, otherSpent) in [(4, null), (5, null), (6, 200), (7, 300)]) {
    testWidgets('donut with $count categories ${otherSpent == null ? 'names them all' : 'groups the smallest'}',
        (tester) async {
      tester.view.physicalSize = const Size(2400, 4800); // Tall enough to build every row.
      addTearDown(tester.view.reset);
      await pump(tester, txs: [for (var id = 1; id <= count; id++) expense(id, (8 - id) * 100)]);

      final amounts = [for (final section in donut(tester).data.sections) section.value];
      expect(amounts, [700, 600, 500, 400, if (count > 4) 300, ?otherSpent]);
      expect(find.textContaining('Other · '), otherSpent == null ? findsNothing : findsOneWidget);
      for (final name in names.values.take(count)) {
        expect(find.text(name), findsOneWidget, reason: 'the list keeps every category');
      }
    });
  }

  testWidgets('donut describes every slice to screen readers', (tester) async {
    await pump(tester, txs: [for (var id = 1; id <= 6; id++) expense(id, id == 1 ? 5000 : 1000)]);
    expect(
      find.bySemanticsLabel(
          'Spending by category: Rent 50%, Food 10%, Fun 10%, Gifts 10%, Travel 10%, Other 10%'),
      findsOneWidget,
    );
  });

  testWidgets('donut is hidden without spending', (tester) async {
    await pump(tester, earned: 1000);
    expect(find.byType(PieChart), findsNothing);
  });

  testWidgets('slices carry the number of their row when there is room', (tester) async {
    tester.view.physicalSize = const Size(2400, 4800); // Tall enough to build every row.
    addTearDown(tester.view.reset);
    await pump(tester, txs: [expense(2, 6000), expense(1, 3500), expense(3, 500)]);

    final sections = donut(tester).data.sections;
    expect([for (final s in sections) (s.value, s.title, s.showTitle)],
        [(6000, '1', true), (3500, '2', true), (500, '3', false)]);
    for (final (name, number) in [('Food', '1'), ('Rent', '2'), ('Fun', '3')]) {
      expect(tester.getCenter(find.text(number)).dy, closeTo(tester.getCenter(find.text(name)).dy, 1));
    }
  });

  for (final (platform, reduced) in const [
    ('Android', FakeAccessibilityFeatures(disableAnimations: true)),
    ('iOS', FakeAccessibilityFeatures(reduceMotion: true)),
  ]) {
    testWidgets('donut animates unless motion is reduced on $platform', (tester) async {
      await pump(tester, txs: [expense(1, 5000)]);
      expect(donut(tester).duration, isNot(Duration.zero));

      tester.platformDispatcher.accessibilityFeaturesTestValue = reduced;
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pump(tester, txs: [expense(1, 5000)]);
      expect(donut(tester).duration, Duration.zero);
    });
  }

  testWidgets('changing the month keeps the card statement on today', (tester) async {
    await pump(
      tester,
      earned: 100000,
      txs: [Transaction(id: 1, date: now, amount: 5000, categoryId: 1, cardId: 1, note: null)],
      cards: [const CreditCard(id: 1, name: 'Visa', cutoffDay: 15, targetAmount: 20000)],
    );
    String statement() => tester.widget<Text>(find.textContaining('Statement ')).data!;
    final before = statement();
    expect(find.text('Q 950.00'), findsOneWidget);
    expect(find.text('Q 50.00 of Q 200.00 · 25%'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pump();
    expect(find.text('Q 950.00'), findsNothing);
    expect(statement(), before);
    expect(find.text('Q 50.00 of Q 200.00 · 25%'), findsOneWidget);
  });

  testWidgets('empty sections offer the next step', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Add a card'));
    await tester.tap(find.text('Log an expense'));
    expect(taps, ['card', 'expense']);
  });

  testWidgets('shows no totals until everything has loaded', (tester) async {
    final income = StreamController<List<IncomeEntry>>();
    await pump(tester, txs: [expense(1, 5000)], income: () => income.stream);
    expect(find.text('Left this month'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('a failed load offers a retry that recovers', (tester) async {
    var failing = true;
    await pump(
      tester,
      income: () => failing ? Stream.error(Exception('disk')) : Stream.value(const []),
    );
    expect(find.text("Couldn't load your data."), findsOneWidget);
    expect(find.text('Left this month'), findsNothing);

    failing = false;
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Left this month'), findsOneWidget);
  });

  for (final (label, filled) in [('filled', true), ('empty', false)]) {
    testWidgets('$label dashboard fits a narrow phone with large text', (tester) async {
      useNarrowPhoneWithLargeText(tester);
      await pump(
        tester,
        earned: filled ? 123456700 : 0,
        txs: filled ? [expense(1, 98765400), for (var id = 2; id <= 7; id++) expense(id, 45678900)] : const [],
        assigned: filled ? {1: 100000000, 2: 1000} : const {},
        cards: [
          if (filled)
            const CreditCard(
              id: 1,
              name: 'Mastercard Black Platinum',
              cutoffDay: 15,
              targetAmount: 300000,
              hasUsd: true,
              usdTargetAmount: 20000,
              usdRate: 7850000,
            ),
        ],
      );
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
