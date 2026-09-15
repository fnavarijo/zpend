import 'package:drift/drift.dart';

import '../../domain/models/models.dart';
import '../database.dart';
import 'mappers.dart';

class AssignmentRepository {
  AssignmentRepository(this._db);
  final AppDatabase _db;

  Stream<List<Assignment>> watchAll() =>
      _db.select(_db.assignments).watch().map((rows) => rows.map((r) => r.toDomain()).toList());

  Future<List<Assignment>> getAll() =>
      _db.select(_db.assignments).get().then((rows) => rows.map((r) => r.toDomain()).toList());

  Stream<List<Assignment>> watchMonth(String month) =>
      (_db.select(_db.assignments)..where((a) => a.month.equals(month)))
          .watch()
          .map((rows) => rows.map((r) => r.toDomain()).toList());

  /// Upserts the amount assigned to [categoryId] for [month].
  Future<void> assign({required int categoryId, required String month, required int amount}) =>
      _db.into(_db.assignments).insert(
            AssignmentsCompanion.insert(categoryId: categoryId, month: month, amount: amount),
            onConflict: DoUpdate(
              (_) => AssignmentsCompanion(amount: Value(amount)),
              target: [_db.assignments.categoryId, _db.assignments.month],
            ),
          );
}
