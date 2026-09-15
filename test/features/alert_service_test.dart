import 'package:drift/native.dart';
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

  Future<Transaction> add(int amount, DateTime date, {int? cardId}) async {
    final id = await txRepo.add(date: date, amount: amount, categoryId: food, cardId: cardId);
    return Transaction(id: id, date: date, amount: amount, categoryId: food, cardId: cardId);
  }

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
