import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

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
}

@DataClassName('TransactionRow')
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get date => dateTime()();
  IntColumn get amount => integer()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  IntColumn get cardId => integer().nullable().references(CreditCards, #id)();
  TextColumn get note => text().nullable()();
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
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() => driftDatabase(name: 'zpend');
}
