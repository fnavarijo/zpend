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

  test('cards store currencies, \$ target and rate', () async {
    final repo = CardRepository(db);
    final gtqOnly = await repo.create(name: 'BI', cutoffDay: 10, targetAmount: 100000);
    final dual = await repo.create(
        name: 'Visa', cutoffDay: 15, targetAmount: 300000, hasUsd: true, usdTargetAmount: 20000, usdRate: 7850000);
    final usdOnly = await repo.create(
        name: 'Amex', cutoffDay: 1, targetAmount: 0, hasGtq: false, hasUsd: true, usdTargetAmount: 50000, usdRate: 7800000);

    final byId = {for (final c in await repo.getAll()) c.id: c};
    expect(byId[gtqOnly]!.currencies, [Currency.gtq]);
    expect(byId[gtqOnly]!.usdRate, isNull);
    expect(byId[dual]!.currencies, [Currency.gtq, Currency.usd]);
    expect(byId[dual]!.usdTargetAmount, 20000);
    expect(byId[dual]!.usdRate, 7850000);
    expect(byId[usdOnly]!.currencies, [Currency.usd]);

    await repo.update(byId[dual]!.copyWith(usdRate: 7900000, usdTargetAmount: 25000));
    final updated = (await repo.getAll()).firstWhere((c) => c.id == dual);
    expect(updated.usdRate, 7900000);
    expect(updated.usdTargetAmount, 25000);
    expect(updated.currencies, [Currency.gtq, Currency.usd]);
  });

  test('hasExpenses checks card and currency', () async {
    final cat = await CategoryRepository(db).create('Food');
    final card = await CardRepository(db)
        .create(name: 'Visa', cutoffDay: 15, targetAmount: 0, hasUsd: true, usdTargetAmount: 0, usdRate: 7850000);
    final other = await CardRepository(db).create(name: 'BI', cutoffDay: 15, targetAmount: 0);
    final repo = TransactionRepository(db);
    expect(await repo.hasExpenses(card, Currency.usd), isFalse);

    await repo.add(date: DateTime(2026, 9, 1), amount: 100, categoryId: cat, cardId: card);
    await repo.add(
        date: DateTime(2026, 9, 1), amount: 100, categoryId: cat, cardId: other, currency: Currency.usd, rate: 7850000);
    expect(await repo.hasExpenses(card, Currency.gtq), isTrue);
    expect(await repo.hasExpenses(card, Currency.usd), isFalse);

    await repo.add(
        date: DateTime(2026, 9, 2), amount: 100, categoryId: cat, cardId: card, currency: Currency.usd, rate: 7850000);
    expect(await repo.hasExpenses(card, Currency.usd), isTrue);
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

  test('transactions store currency, rate and baseAmount', () async {
    final cat = await CategoryRepository(db).create('Food');
    final repo = TransactionRepository(db);
    final usd = await repo.add(
        date: DateTime(2026, 9, 1), amount: 10000, categoryId: cat, currency: Currency.usd, rate: 7850000);
    final gtq = await repo.add(date: DateTime(2026, 9, 2), amount: 4000, categoryId: cat);

    final byId = {for (final t in await repo.getAll()) t.id: t};
    expect(byId[usd]!.currency, Currency.usd);
    expect(byId[usd]!.rate, 7850000);
    expect(byId[usd]!.baseAmount, 78500);
    expect(byId[gtq]!.currency, Currency.gtq);
    expect(byId[gtq]!.rate, rateScale);

    // The stored column matches the domain value, also after an update.
    await repo.update(Transaction(
        id: usd, date: DateTime(2026, 9, 1), amount: 20000, categoryId: cat, currency: Currency.usd, rate: 7850000));
    final rows = {for (final r in await db.select(db.transactions).get()) r.id: r};
    expect(rows[usd]!.baseAmount, 157000);
    expect(rows[gtq]!.baseAmount, 4000);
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
