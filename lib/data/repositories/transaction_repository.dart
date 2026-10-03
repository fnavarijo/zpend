import 'package:drift/drift.dart';

import '../../core/currency.dart';
import '../../domain/models/models.dart';
import '../database.dart';
import 'mappers.dart';

class TransactionRepository {
  TransactionRepository(this._db);
  final AppDatabase _db;

  Stream<List<Transaction>> watchAll() => (_db.select(_db.transactions)
        ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)]))
      .watch()
      .map((rows) => rows.map((r) => r.toDomain()).toList());

  Future<List<Transaction>> getAll() =>
      _db.select(_db.transactions).get().then((rows) => rows.map((r) => r.toDomain()).toList());

  Future<int> add({
    required DateTime date,
    required int amount,
    required int categoryId,
    int? cardId,
    String? note,
    Currency currency = Currency.gtq,
    int rate = rateScale,
  }) =>
      _db.into(_db.transactions).insert(TransactionsCompanion.insert(
            date: date,
            amount: amount,
            categoryId: categoryId,
            cardId: Value(cardId),
            note: Value(note),
            currency: Value(currency.code),
            rate: Value(rate),
            baseAmount: Value(toBase(amount, rate)),
          ));

  Future<void> update(Transaction t) => (_db.update(_db.transactions)..where((r) => r.id.equals(t.id))).write(
        TransactionsCompanion(
          date: Value(t.date),
          amount: Value(t.amount),
          currency: Value(t.currency.code),
          rate: Value(t.rate),
          baseAmount: Value(t.baseAmount),
          categoryId: Value(t.categoryId),
          cardId: Value(t.cardId),
          note: Value(t.note),
        ),
      );

  /// Whether any expense was paid from the [currency] pocket of [cardId].
  Future<bool> hasExpenses(int cardId, Currency currency) async {
    final q = _db.select(_db.transactions)
      ..where((t) => t.cardId.equals(cardId) & t.currency.equals(currency.code))
      ..limit(1);
    return (await q.get()).isNotEmpty;
  }

  Future<void> delete(int id) => (_db.delete(_db.transactions)..where((t) => t.id.equals(id))).go();
}
