import 'package:drift/drift.dart';

import '../../domain/alert_engine.dart';
import '../../domain/models/models.dart';
import '../database.dart';
import 'mappers.dart';

class AlertRepository {
  AlertRepository(this._db);
  final AppDatabase _db;

  Stream<List<AlertEvent>> watchAll() => (_db.select(_db.alertEvents)
        ..orderBy([(a) => OrderingTerm.desc(a.firedAt)]))
      .watch()
      .map((rows) => rows.map((r) => r.toDomain()).toList());

  Future<List<AlertEvent>> getAll() =>
      _db.select(_db.alertEvents).get().then((rows) => rows.map((r) => r.toDomain()).toList());

  Stream<int> watchUnseenCount() {
    final count = _db.alertEvents.id.count();
    final q = _db.selectOnly(_db.alertEvents)
      ..addColumns([count])
      ..where(_db.alertEvents.seen.equals(false));
    return q.watchSingle().map((row) => row.read(count) ?? 0);
  }

  Future<void> record(PendingAlert a, DateTime firedAt) => _db.into(_db.alertEvents).insert(
        AlertEventsCompanion.insert(
          scope: a.scope.index,
          scopeId: a.scopeId,
          periodKey: a.periodKey,
          threshold: a.threshold,
          firedAt: firedAt,
        ),
        mode: InsertMode.insertOrIgnore,
      );

  Future<void> markAllSeen() => _db.update(_db.alertEvents).write(const AlertEventsCompanion(seen: Value(true)));
}
