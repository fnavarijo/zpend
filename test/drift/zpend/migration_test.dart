// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:zpend/data/database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // Existing installs must keep every row; new columns get GTQ-only defaults
  // and base_amount is backfilled from amount (SPEC §Migration).
  test('migration from v1 to v2 preserves data and backfills defaults', () async {
    const date = 1788220800; // 2026-09-01, drift stores DateTime as unix seconds

    final oldCategoriesData = <v1.CategoriesData>[
      const v1.CategoriesData(id: 1, name: 'Food', archived: 0),
      const v1.CategoriesData(id: 2, name: 'Old', archived: 1),
    ];
    final expectedNewCategoriesData = <v2.CategoriesData>[
      const v2.CategoriesData(id: 1, name: 'Food', archived: 0),
      const v2.CategoriesData(id: 2, name: 'Old', archived: 1),
    ];

    final oldAssignmentsData = <v1.AssignmentsData>[
      const v1.AssignmentsData(id: 1, categoryId: 1, month: '2026-09', amount: 300000),
    ];
    final expectedNewAssignmentsData = <v2.AssignmentsData>[
      const v2.AssignmentsData(id: 1, categoryId: 1, month: '2026-09', amount: 300000),
    ];

    final oldIncomeEntriesData = <v1.IncomeEntriesData>[
      const v1.IncomeEntriesData(id: 1, date: date, amount: 1000000, note: 'Salary'),
    ];
    final expectedNewIncomeEntriesData = <v2.IncomeEntriesData>[
      const v2.IncomeEntriesData(id: 1, date: date, amount: 1000000, note: 'Salary'),
    ];

    final oldCreditCardsData = <v1.CreditCardsData>[
      const v1.CreditCardsData(id: 1, name: 'Visa', cutoffDay: 15, targetAmount: 300000, archived: 0),
      const v1.CreditCardsData(id: 2, name: 'Old card', cutoffDay: 1, targetAmount: 0, archived: 1),
    ];
    final expectedNewCreditCardsData = <v2.CreditCardsData>[
      const v2.CreditCardsData(
          id: 1, name: 'Visa', cutoffDay: 15, targetAmount: 300000, archived: 0,
          hasGtq: 1, hasUsd: 0, usdTargetAmount: 0, usdRate: null),
      const v2.CreditCardsData(
          id: 2, name: 'Old card', cutoffDay: 1, targetAmount: 0, archived: 1,
          hasGtq: 1, hasUsd: 0, usdTargetAmount: 0, usdRate: null),
    ];

    final oldTransactionsData = <v1.TransactionsData>[
      const v1.TransactionsData(id: 1, date: date, amount: 12550, categoryId: 1, cardId: 1, note: 'Lunch'),
      const v1.TransactionsData(id: 2, date: date, amount: 4000, categoryId: 1),
    ];
    final expectedNewTransactionsData = <v2.TransactionsData>[
      const v2.TransactionsData(
          id: 1, date: date, amount: 12550, categoryId: 1, cardId: 1, note: 'Lunch',
          currency: 'GTQ', rate: 1000000, baseAmount: 12550),
      const v2.TransactionsData(
          id: 2, date: date, amount: 4000, categoryId: 1,
          currency: 'GTQ', rate: 1000000, baseAmount: 4000),
    ];

    final oldAlertEventsData = <v1.AlertEventsData>[
      const v1.AlertEventsData(
          id: 1, scope: 1, scopeId: 1, periodKey: '2026-08-16', threshold: 75, firedAt: date, seen: 0),
    ];
    final expectedNewAlertEventsData = <v2.AlertEventsData>[
      const v2.AlertEventsData(
          id: 1, scope: 1, scopeId: 1, periodKey: '2026-08-16', threshold: 75, firedAt: date, seen: 0),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.categories, oldCategoriesData);
        batch.insertAll(oldDb.assignments, oldAssignmentsData);
        batch.insertAll(oldDb.incomeEntries, oldIncomeEntriesData);
        batch.insertAll(oldDb.creditCards, oldCreditCardsData);
        batch.insertAll(oldDb.transactions, oldTransactionsData);
        batch.insertAll(oldDb.alertEvents, oldAlertEventsData);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.categories).get(), expectedNewCategoriesData);
        expect(await newDb.select(newDb.assignments).get(), expectedNewAssignmentsData);
        expect(await newDb.select(newDb.incomeEntries).get(), expectedNewIncomeEntriesData);
        expect(await newDb.select(newDb.creditCards).get(), expectedNewCreditCardsData);
        expect(await newDb.select(newDb.transactions).get(), expectedNewTransactionsData);
        expect(await newDb.select(newDb.alertEvents).get(), expectedNewAlertEventsData);
      },
    );
  });
}
