import 'package:drift/drift.dart';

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
  }) =>
      _db.into(_db.transactions).insert(TransactionsCompanion.insert(
            date: date,
            amount: amount,
            categoryId: categoryId,
            cardId: Value(cardId),
            note: Value(note),
            baseAmount: Value(amount), // GTQ only until currencies reach the domain
          ));

  Future<void> update(Transaction t) => (_db.update(_db.transactions)..where((r) => r.id.equals(t.id))).write(
        TransactionsCompanion(
          date: Value(t.date),
          amount: Value(t.amount),
          baseAmount: Value(t.amount),
          categoryId: Value(t.categoryId),
          cardId: Value(t.cardId),
          note: Value(t.note),
        ),
      );

  Future<void> delete(int id) => (_db.delete(_db.transactions)..where((t) => t.id.equals(id))).go();
}
