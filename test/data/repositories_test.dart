import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zpend/data/database.dart';
import 'package:zpend/data/repositories/alert_repository.dart';
import 'package:zpend/data/repositories/assignment_repository.dart';
import 'package:zpend/data/repositories/card_repository.dart';
import 'package:zpend/data/repositories/category_repository.dart';
import 'package:zpend/data/repositories/income_repository.dart';
import 'package:zpend/data/repositories/transaction_repository.dart';
import 'package:zpend/domain/alert_engine.dart';
import 'package:zpend/domain/models/models.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('categories create, rename, archive, watch', () async {
    final repo = CategoryRepository(db);
    final id = await repo.create('Food');
    await repo.create('Rent');
    expect((await repo.watchAll().first).map((c) => c.name), ['Food', 'Rent']);
    await repo.rename(id, 'Groceries');
    await repo.setArchived(id, true);
    expect((await repo.watchAll().first).map((c) => c.name), ['Rent']);
    expect((await repo.watchAll(includeArchived: true).first).map((c) => c.name), ['Groceries', 'Rent']);
  });

  test('assignments upsert on (category, month)', () async {
    final cat = await CategoryRepository(db).create('Food');
    final repo = AssignmentRepository(db);
    await repo.assign(categoryId: cat, month: '2026-09', amount: 100);
    await repo.assign(categoryId: cat, month: '2026-09', amount: 250);
    final all = await repo.watchMonth('2026-09').first;
    expect(all.single.amount, 250);
  });

  test('income add and delete', () async {
    final repo = IncomeRepository(db);
    final id = await repo.add(date: DateTime(2026, 9, 1), amount: 1000, note: 'salary');
    expect((await repo.watchAll().first).single.note, 'salary');
    await repo.delete(id);
    expect(await repo.watchAll().first, isEmpty);
  });

  test('cards create and update', () async {
    final repo = CardRepository(db);
    final id = await repo.create(name: 'Visa', cutoffDay: 15, targetAmount: 50000);
    await repo.update(CreditCard(id: id, name: 'Visa Gold', cutoffDay: 20, targetAmount: 60000));
    final card = (await repo.watchAll().first).single;
    expect(card.name, 'Visa Gold');
    expect(card.cutoffDay, 20);
  });

  test('transactions crud ordered by date desc', () async {
    final cat = await CategoryRepository(db).create('Food');
    final repo = TransactionRepository(db);
    await repo.add(date: DateTime(2026, 9, 1), amount: 100, categoryId: cat);
    final id = await repo.add(date: DateTime(2026, 9, 5), amount: 200, categoryId: cat);
    expect((await repo.watchAll().first).first.amount, 200);
    await repo.update(Transaction(id: id, date: DateTime(2026, 9, 5), amount: 300, categoryId: cat));
    expect((await repo.watchAll().first).first.amount, 300);
    await repo.delete(id);
    expect((await repo.getAll()).length, 1);
  });

  test('alerts dedupe on unique key and count unseen', () async {
    final repo = AlertRepository(db);
    const a = PendingAlert(
        scope: AlertScope.month, scopeId: 0, periodKey: '2026-09', threshold: 75, consumed: 80, limit: 100);
    await repo.record(a, DateTime(2026, 9, 10));
    await repo.record(a, DateTime(2026, 9, 11));
    expect((await repo.getAll()).length, 1);
    expect(await repo.watchUnseenCount().first, 1);
    await repo.markAllSeen();
    expect(await repo.watchUnseenCount().first, 0);
  });
}
