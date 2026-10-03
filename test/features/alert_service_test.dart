import 'package:drift/native.dart';
import 'package:zpend/core/currency.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/data/database.dart';
import 'package:zpend/data/repositories/alert_repository.dart';
import 'package:zpend/data/repositories/assignment_repository.dart';
import 'package:zpend/data/repositories/card_repository.dart';
import 'package:zpend/data/repositories/category_repository.dart';
import 'package:zpend/data/repositories/income_repository.dart';
import 'package:zpend/data/repositories/transaction_repository.dart';
import 'package:zpend/domain/models/models.dart';
import 'package:zpend/features/alerts/alert_notifier.dart';
import 'package:zpend/features/alerts/alert_service.dart';

class RecordingNotifier implements AlertNotifier {
  final titles = <String>[];
  @override
  Future<void> show({required int id, required String title, required String body}) async => titles.add(title);
}

void main() {
  late AppDatabase db;
  late RecordingNotifier notifier;
  late AlertService service;
  late TransactionRepository txRepo;
  late int food;
  late int visa;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    notifier = RecordingNotifier();
    txRepo = TransactionRepository(db);
    service = AlertService(
      transactions: txRepo,
      assignments: AssignmentRepository(db),
      income: IncomeRepository(db),
      cards: CardRepository(db),
      categories: CategoryRepository(db),
      alerts: AlertRepository(db),
      notifier: notifier,
    );
    food = await CategoryRepository(db).create('Food');
    visa = await CardRepository(db).create(name: 'Visa', cutoffDay: 15, targetAmount: 10000);
    await AssignmentRepository(db).assign(categoryId: food, month: '2026-09', amount: 20000);
    await IncomeRepository(db).add(date: DateTime(2026, 9, 1), amount: 100000);
  });
  tearDown(() => db.close());

  Future<Transaction> add(int amount, DateTime date, {int? cardId, Currency currency = Currency.gtq, int rate = rateScale}) async {
    final id = await txRepo.add(
        date: date, amount: amount, categoryId: food, cardId: cardId, currency: currency, rate: rate);
    return Transaction(
        id: id, date: date, amount: amount, categoryId: food, cardId: cardId, currency: currency, rate: rate);
  }

  test('cardUsd is appended so stored scope indexes stay valid', () {
    expect(AlertScope.values.map((s) => s.index), [0, 1, 2, 3]);
    expect(AlertScope.cardUsd.index, 3);
  });

  group('dual-currency card', () {
    late int dual;
    setUp(() async {
      dual = await CardRepository(db).create(
          name: 'Amex', cutoffDay: 15, targetAmount: 10000, hasUsd: true, usdTargetAmount: 20000, usdRate: 7850000);
    });

    Future<Transaction> addUsd(int cents, DateTime date) =>
        add(cents, date, cardId: dual, currency: Currency.usd, rate: 7850000);

    List<RaisedAlert> cardAlerts(List<RaisedAlert> raised) =>
        raised.where((a) => a.pending.scope == AlertScope.card || a.pending.scope == AlertScope.cardUsd).toList();

    test('\$ pocket crosses 75 then 100 in dollars, each once', () async {
      var raised = cardAlerts(await service.evaluateAfterTransaction(await addUsd(16000, DateTime(2026, 9, 20))));
      expect(raised.single.pending.scope, AlertScope.cardUsd);
      expect(raised.single.pending.threshold, 75);
      expect(raised.single.title, r'Amex $ at 80% of target');
      expect(raised.single.body, r'$160.00 of $200.00 this statement');

      raised = cardAlerts(await service.evaluateAfterTransaction(await addUsd(1000, DateTime(2026, 9, 21))));
      expect(raised, isEmpty);

      raised = cardAlerts(await service.evaluateAfterTransaction(await addUsd(4000, DateTime(2026, 9, 22))));
      expect(raised.single.pending.scope, AlertScope.cardUsd);
      expect(raised.single.pending.threshold, 100);
    });

    test('Q and \$ pockets alert independently', () async {
      // $160 is Q 1,256 but must not count toward the Q 100 target.
      var raised = cardAlerts(await service.evaluateAfterTransaction(await addUsd(16000, DateTime(2026, 9, 20))));
      expect(raised.map((a) => a.pending.scope), [AlertScope.cardUsd]);

      raised = cardAlerts(await service.evaluateAfterTransaction(await add(8000, DateTime(2026, 9, 21), cardId: dual)));
      expect(raised.map((a) => a.pending.scope), [AlertScope.card]);
      expect(raised.single.pending.threshold, 75);
      expect(raised.single.body, 'Q 80.00 of Q 100.00 this statement');
    });

    test('\$ expenses count toward category budget at their Q amount', () async {
      // Food budget is Q 200; $20 at 7.85 = Q 157 → 78%.
      final raised = await service.evaluateAfterTransaction(await addUsd(2000, DateTime(2026, 9, 20)));
      final category = raised.where((a) => a.pending.scope == AlertScope.category).single;
      expect(category.pending.consumed, 15700);
      expect(category.pending.threshold, 75);
    });
  });

  test('card target crosses 75 then 100, each once', () async {
    var raised = await service.evaluateAfterTransaction(await add(8000, DateTime(2026, 9, 20), cardId: visa));
    expect(raised.map((a) => a.pending.scope), [AlertScope.card]);
    expect(raised.single.pending.threshold, 75);

    raised = await service.evaluateAfterTransaction(await add(500, DateTime(2026, 9, 21), cardId: visa));
    expect(raised, isEmpty);

    raised = await service.evaluateAfterTransaction(await add(2000, DateTime(2026, 9, 22), cardId: visa));
    expect(raised.single.pending.threshold, 100);
    expect(notifier.titles, ['Visa at 80% of target', 'Visa at 105% of target']);
  });

  test('purchase after cutoff counts toward the next statement', () async {
    await service.evaluateAfterTransaction(await add(8000, DateTime(2026, 9, 10), cardId: visa));
    final raised = await service.evaluateAfterTransaction(await add(8000, DateTime(2026, 9, 16), cardId: visa));
    // Both are 80% of their own statement; second one fires 75 for a new period.
    final card = raised.where((a) => a.pending.scope == AlertScope.card).single;
    expect(card.pending.periodKey, '2026-09-16');
    expect(card.pending.threshold, 75);
  });

  test('month income alert fires across cash and card', () async {
    await service.evaluateAfterTransaction(await add(19000, DateTime(2026, 9, 2)));
    await CategoryRepository(db).create('Other');
    final raised = await service.evaluateAfterTransaction(await add(60000, DateTime(2026, 9, 3), cardId: visa));
    final scopes = raised.map((a) => a.pending.scope).toList();
    expect(scopes, containsAll([AlertScope.category, AlertScope.card, AlertScope.month]));
    expect(raised.where((a) => a.pending.scope == AlertScope.month).single.pending.threshold, 75);
  });
}
