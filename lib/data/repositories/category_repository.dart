import 'package:drift/drift.dart';

import '../../domain/models/models.dart';
import '../database.dart';
import 'mappers.dart';

class CategoryRepository {
  CategoryRepository(this._db);
  final AppDatabase _db;

  Stream<List<Category>> watchAll({bool includeArchived = false}) {
    final q = _db.select(_db.categories)..orderBy([(c) => OrderingTerm.asc(c.name)]);
    if (!includeArchived) q.where((c) => c.archived.equals(false));
    return q.watch().map((rows) => rows.map((r) => r.toDomain()).toList());
  }

  /// Every category, archived ones included.
  Future<List<Category>> getAll() =>
      _db.select(_db.categories).get().then((rows) => rows.map((r) => r.toDomain()).toList());

  Future<int> create(String name) => _db.into(_db.categories).insert(CategoriesCompanion.insert(name: name));

  Future<void> rename(int id, String name) =>
      (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(CategoriesCompanion(name: Value(name)));

  Future<void> setArchived(int id, bool archived) => (_db.update(_db.categories)..where((c) => c.id.equals(id)))
      .write(CategoriesCompanion(archived: Value(archived)));
}
