import 'package:drift/drift.dart';

import '../../domain/models/models.dart';
import '../database.dart';
import 'mappers.dart';

class IncomeRepository {
  IncomeRepository(this._db);
  final AppDatabase _db;

  Stream<List<IncomeEntry>> watchAll() => (_db.select(_db.incomeEntries)
        ..orderBy([(i) => OrderingTerm.desc(i.date)]))
      .watch()
      .map((rows) => rows.map((r) => r.toDomain()).toList());

  Future<List<IncomeEntry>> getAll() =>
      _db.select(_db.incomeEntries).get().then((rows) => rows.map((r) => r.toDomain()).toList());

  Future<int> add({required DateTime date, required int amount, String? note}) => _db
      .into(_db.incomeEntries)
      .insert(IncomeEntriesCompanion.insert(date: date, amount: amount, note: Value(note)));

  Future<void> delete(int id) => (_db.delete(_db.incomeEntries)..where((i) => i.id.equals(id))).go();
}
