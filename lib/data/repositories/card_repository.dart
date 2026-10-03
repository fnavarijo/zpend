import 'package:drift/drift.dart';

import '../../domain/models/models.dart';
import '../database.dart';
import 'mappers.dart';

class CardRepository {
  CardRepository(this._db);
  final AppDatabase _db;

  Stream<List<CreditCard>> watchAll({bool includeArchived = false}) {
    final q = _db.select(_db.creditCards)..orderBy([(c) => OrderingTerm.asc(c.name)]);
    if (!includeArchived) q.where((c) => c.archived.equals(false));
    return q.watch().map((rows) => rows.map((r) => r.toDomain()).toList());
  }

  /// Every card, archived ones included.
  Future<List<CreditCard>> getAll() =>
      _db.select(_db.creditCards).get().then((rows) => rows.map((r) => r.toDomain()).toList());

  Future<int> create({
    required String name,
    required int cutoffDay,
    required int targetAmount,
    bool hasGtq = true,
    bool hasUsd = false,
    int usdTargetAmount = 0,
    int? usdRate,
  }) =>
      _db.into(_db.creditCards).insert(
            CreditCardsCompanion.insert(
              name: name,
              cutoffDay: cutoffDay,
              targetAmount: targetAmount,
              hasGtq: Value(hasGtq),
              hasUsd: Value(hasUsd),
              usdTargetAmount: Value(usdTargetAmount),
              usdRate: Value(usdRate),
            ),
          );

  Future<void> update(CreditCard card) => (_db.update(_db.creditCards)..where((c) => c.id.equals(card.id))).write(
        CreditCardsCompanion(
          name: Value(card.name),
          cutoffDay: Value(card.cutoffDay),
          targetAmount: Value(card.targetAmount),
          archived: Value(card.archived),
          hasGtq: Value(card.hasGtq),
          hasUsd: Value(card.hasUsd),
          usdTargetAmount: Value(card.usdTargetAmount),
          usdRate: Value(card.usdRate),
        ),
      );
}
