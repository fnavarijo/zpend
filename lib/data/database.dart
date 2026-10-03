import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'database.steps.dart';

part 'database.g.dart';

@DataClassName('CategoryRow')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

@DataClassName('AssignmentRow')
class Assignments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  TextColumn get month => text().withLength(min: 7, max: 7)();
  IntColumn get amount => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {categoryId, month},
      ];
}

@DataClassName('IncomeEntryRow')
class IncomeEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get amount => integer()();
  TextColumn get note => text().nullable()();
}

@DataClassName('CreditCardRow')
class CreditCards extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  IntColumn get cutoffDay => integer()();
  IntColumn get targetAmount => integer()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  BoolColumn get hasGtq => boolean().withDefault(const Constant(true))();
  BoolColumn get hasUsd => boolean().withDefault(const Constant(false))();
  IntColumn get usdTargetAmount => integer().withDefault(const Constant(0))();

  /// Q per $ × 1,000,000; null when the card has no $ pocket.
  IntColumn get usdRate => integer().nullable()();
}

@DataClassName('TransactionRow')
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get amount => integer()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  IntColumn get cardId => integer().nullable().references(CreditCards, #id)();
  TextColumn get note => text().nullable()();
  TextColumn get currency => text().withDefault(const Constant('GTQ'))();

  /// Q per unit × 1,000,000 at the time of entry.
  IntColumn get rate => integer().withDefault(const Constant(1000000))();

  /// Amount in Q cents.
  IntColumn get baseAmount => integer().withDefault(const Constant(0))();
}

@DataClassName('AlertEventRow')
class AlertEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get scope => integer()();
  IntColumn get scopeId => integer()();
  TextColumn get periodKey => text()();
  IntColumn get threshold => integer()();
  DateTimeColumn get firedAt => dateTime()();
  BoolColumn get seen => boolean().withDefault(const Constant(false))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {scope, scopeId, periodKey, threshold},
      ];
}

@DriftDatabase(tables: [Categories, Assignments, IncomeEntries, CreditCards, Transactions, AlertEvents])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: stepByStep(
          from1To2: (m, schema) async {
            // Multi-currency: card pockets and per-transaction currency/rate.
            await m.addColumn(schema.creditCards, schema.creditCards.hasGtq);
            await m.addColumn(schema.creditCards, schema.creditCards.hasUsd);
            await m.addColumn(schema.creditCards, schema.creditCards.usdTargetAmount);
            await m.addColumn(schema.creditCards, schema.creditCards.usdRate);
            await m.addColumn(schema.transactions, schema.transactions.currency);
            await m.addColumn(schema.transactions, schema.transactions.rate);
            await m.addColumn(schema.transactions, schema.transactions.baseAmount);
            // Every existing expense is GTQ, so its Q amount is its amount.
            await customStatement('UPDATE transactions SET base_amount = amount');
          },
        ),
      );

  static QueryExecutor _openConnection() => driftDatabase(name: 'zpend');
}
