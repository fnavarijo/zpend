# zpend v1 tasks

## Phase 1 — Foundation
- [x] T1 Add dependencies, create folder layout, replace demo main.dart and widget_test.dart
  - Acceptance: app boots to an empty scaffold with bottom nav (Dashboard, Transactions, Budget, Cards)
  - Verify: flutter pub get; flutter analyze; flutter test
  - Files: pubspec.yaml, lib/main.dart, lib/app.dart, test/widget_test.dart

## Phase 2 — Domain (TDD)
- [x] T2 Money + YearMonth value types
  - Acceptance: YearMonth.fromDate, next/prev, contains(date); Money formatting helper
  - Verify: flutter test test/domain
  - Files: lib/core/money.dart, lib/core/month.dart, test/domain/month_test.dart
- [x] T3 Domain models
  - Acceptance: immutable Category, Assignment, IncomeEntry, CreditCard, Transaction, AlertEvent
  - Verify: flutter analyze
  - Files: lib/domain/models/*.dart
- [x] T4 statementPeriodFor
  - Acceptance: cutoff 15: Jan 15 → Dec 16..Jan 15; Jan 16 → Jan 16..Feb 15; Dec 31 → Dec 16..Jan 15
  - Verify: flutter test test/domain/statement_period_test.dart
  - Files: lib/domain/statement_period.dart, test/domain/statement_period_test.dart
- [x] T5 budget_math
  - Acceptance: monthIncome, monthSpent, toBeAssigned, categorySpent/available, cardStatementSpent
  - Verify: flutter test test/domain/budget_math_test.dart
  - Files: lib/domain/budget_math.dart, test/domain/budget_math_test.dart
- [x] T6 alert_engine
  - Acceptance: fires 75/100 once per (scope, id, period, threshold); zero limit never fires; both thresholds in one jump
  - Verify: flutter test test/domain/alert_engine_test.dart
  - Files: lib/domain/alert_engine.dart, test/domain/alert_engine_test.dart

## Phase 3 — Data
- [x] T7 Drift schema + codegen
  - Acceptance: tables for all six models; AppDatabase opens in-memory in tests
  - Verify: dart run build_runner build; flutter test test/data
  - Files: lib/data/database.dart, lib/data/database.g.dart, test/data/database_test.dart
- [x] T8 Repositories
  - Acceptance: CRUD + watch streams for categories, assignments, income, cards, transactions, alert events
  - Verify: flutter test test/data
  - Files: lib/data/repositories/*.dart, test/data/repositories_test.dart

## Phase 4 — Feature slices
- [x] T9 Providers + Budget screen (income entries, categories, monthly assignments, To be assigned)
- [x] T10 Transactions screen (list by month, add/edit form with date, amount, category, card, note)
- [x] T11 Cards screen (CRUD, current statement period + spent vs target)

## Phase 5 — Dashboard
- [x] T12 Dashboard (month picker, income/spent/remaining, category table, card meters) + Insights (spend by category)

## Phase 6 — Alerts
- [x] T13 Alert evaluation on transaction save, AlertEvent persistence, in-app banner
- [x] T14 Local notifications (Android/iOS config, permission request)

## Notes
- T14: Android manifest + desugaring configured; OS notification delivery not yet verified on a device.
- Widget tests need `settle()`/`run()` helpers (test/features/app_test.dart) because drift schedules stream refreshes on the fake clock.
