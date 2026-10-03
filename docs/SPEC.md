# Spec: zpend — zero-based expense tracker with credit-card awareness

## Objective

A personal, offline-first mobile app (Flutter) that helps a single user:

1. **Track expenses** quickly, each one tied to a category and a payment method.
2. **Budget zero-based (YNAB philosophy):** every unit of monthly income is assigned to a category until "To be assigned" reaches zero.
3. **Understand where money goes:** spend by category and by card for any month.
4. **Stay inside credit-card targets:** each card has a desired spend per statement period. The statement period is defined by a mid-month cutoff day, not the calendar month.
5. **Never spend more than earned:** across all cards and cash, calendar-month spend must not exceed calendar-month income, regardless of card cutoffs.
6. **Get alerted** at 75 % and 100 % of every limit above (category budget, card target, monthly income).

The user is responsible for entering the correct purchase date on every transaction. The app never infers dates.

### Assumptions (stated, proceed unless corrected)

| # | Assumption |
|---|---|
| A1 | Single user, single device, no login, no sync. All data is local SQLite. |
| A2 | ~~Single currency.~~ **Superseded by [Multi-currency via card pockets](specs/multi-currency/SPEC.md):** budget currency is GTQ; cards may also hold a USD pocket, and USD expenses are converted at a per-card rate. Amounts are still stored as integer minor units (cents). |
| A3 | Card cutoff day is an integer 1–28 (so it exists in every month). Statement period = (cutoff day + 1 of month M) .. (cutoff day of month M+1), inclusive. |
| A4 | A transaction with no card is a cash/debit expense. It counts toward category and monthly totals but not toward any card. |
| A5 | Income is entered manually per event (e.g. two salary deposits). Month income = sum of income entries dated inside that calendar month. |
| A6 | Category budgets are assigned per calendar month. Unassigned money is shown as "To be assigned"; a negative value means over-assigned. |
| A7 | Alerts are computed on-device when a transaction is saved. Each (scope, period, threshold) alert fires once. Delivery: in-app banner immediately, plus a local OS notification. |
| A8 | Mobile targets first (Android, iOS). Web build is kept compiling but not a priority. |
| A9 | No git repository exists. Initialising one is left to the user. |

## Tech Stack

- Flutter 3.47, Dart 3.13 (`environment.sdk: ^3.13.0`)
- **State:** `flutter_riverpod` 3.x
- **Persistence:** `drift` + `drift_flutter` (SQLite, type-safe, reactive streams), `drift_dev` + `build_runner` (dev)
- **Notifications:** `flutter_local_notifications`
- **Formatting:** `intl` for currency/date
- **Ids:** autoincrement integers from SQLite

## Commands

```
Get deps:     flutter pub get
Codegen:      dart run build_runner build --delete-conflicting-outputs
Analyze:      flutter analyze
Test:         flutter test
Run:          flutter run
```

## Project Structure

```
lib/
  main.dart                    → bootstrap (ProviderScope, DB, notifications)
  app.dart                     → MaterialApp, theme, routes
  core/
    money.dart                 → Money value type + formatting
    month.dart                 → YearMonth value type
  domain/                      → pure Dart, no Flutter/DB imports
    models/                    → Category, Card, Transaction, IncomeEntry, Assignment, Alert
    statement_period.dart      → cutoff-day → date range logic
    budget_math.dart           → to-be-assigned, category spent/available
    alert_engine.dart          → threshold evaluation (75 %, 100 %)
  data/
    database.dart              → drift tables + AppDatabase
    repositories/              → one repo per aggregate, exposes Streams
  features/
    dashboard/                 → month overview, insights
    transactions/              → list + add/edit form
    budget/                    → income, categories, assignments
    cards/                     → card CRUD, statement view
    alerts/                    → alert list, banner
  providers.dart               → Riverpod wiring
test/
  domain/                      → unit tests for pure logic (mirror of lib/domain)
  data/                        → repo tests against in-memory drift
  features/                    → widget tests
docs/SPEC.md                   → this file
tasks/plan.md, tasks/todo.md   → plan + task list
```

## Domain Model

```
Category      { id, name, icon?, archived }
Assignment    { id, categoryId, month (YYYY-MM), amount }          // budgeted per month
IncomeEntry   { id, date, amount, note? }
CreditCard    { id, name, cutoffDay (1..28), targetAmount, archived }
Transaction   { id, date, amount, categoryId, cardId?, note? }     // amount > 0 = expense
AlertEvent    { id, scope, scopeId, periodKey, threshold, firedAt } // dedupe log
```

### Derived values

- `monthIncome(m)`            = Σ IncomeEntry.amount where date ∈ m
- `monthSpent(m)`             = Σ Transaction.amount where date ∈ m
- `toBeAssigned(m)`           = monthIncome(m) − Σ Assignment.amount for m
- `categorySpent(c, m)`       = Σ Transaction.amount where categoryId = c and date ∈ m
- `categoryAvailable(c, m)`   = Assignment(c, m) − categorySpent(c, m)
- `statementPeriod(card, d)`  = the [start, end] range containing date d (see A3)
- `cardStatementSpent(card, p)` = Σ Transaction.amount where cardId = card and date ∈ p

### Alert scopes

| scope     | limit                 | consumed                    | periodKey            |
|-----------|-----------------------|-----------------------------|----------------------|
| category  | Assignment(c, m)      | categorySpent(c, m)         | YYYY-MM              |
| card      | card.targetAmount     | cardStatementSpent(card, p) | period start date    |
| month     | monthIncome(m)        | monthSpent(m)               | YYYY-MM              |

Thresholds: 75 and 100 (percent). An alert fires when `consumed / limit ≥ threshold / 100` and no AlertEvent exists for the same (scope, scopeId, periodKey, threshold). A limit of 0 never fires.

## Code Style

```dart
/// Returns the statement period that contains [date] for a card whose
/// statement closes on [cutoffDay] (1..28).
StatementPeriod statementPeriodFor({required int cutoffDay, required DateTime date}) {
  assert(cutoffDay >= 1 && cutoffDay <= 28);
  final day = DateTime(date.year, date.month, date.day);
  final closesThisMonth = DateTime(day.year, day.month, cutoffDay);
  final end = day.isAfter(closesThisMonth)
      ? DateTime(day.year, day.month + 1, cutoffDay)
      : closesThisMonth;
  final start = DateTime(end.year, end.month - 1, cutoffDay + 1);
  return StatementPeriod(start: start, end: end);
}
```

- Immutable models with `final` fields and `copyWith`.
- Domain layer imports nothing from Flutter or drift.
- Money is always `int` cents in the domain; formatting happens in widgets only.
- Files and folders `snake_case`, types `PascalCase`, one public type per file where practical.
- Follow `flutter_lints`; `flutter analyze` must be clean.

## Testing Strategy

- **Unit (test/domain):** statement period boundaries, budget math, alert engine. Written first (TDD). Target: every branch covered.
- **Repository (test/data):** drift in-memory database, verify queries and streams.
- **Widget (test/features):** smoke tests for the main screens and the add-transaction form.
- Run `flutter test` before every task is marked done.

## Boundaries

- **Always:** keep domain pure; run `flutter analyze` and `flutter test` before finishing a task; store money as int cents; use the user-entered date verbatim.
- **Ask first:** adding dependencies beyond the stack listed above; schema changes after the first migration ships; adding cloud sync or auth.
- **Never:** edit generated `*.g.dart` by hand; commit to git without being asked; delete or weaken failing tests to make them pass.

## Success Criteria

1. User can create categories, enter income for a month, and assign amounts until "To be assigned" reads 0.
2. User can add a transaction with date, amount, category, optional card, optional note, in under 5 taps from the dashboard.
3. Dashboard shows for the selected month: income, spent, remaining, per-category spent/available, per-card statement spent vs target.
4. Insights show spend by category for the selected month, sorted descending.
5. Card view shows the current statement period dates and spend within it; a purchase dated after the cutoff lands in the next statement.
6. Adding a transaction that pushes any category, card statement, or month over 75 % or 100 % produces exactly one in-app alert and one local notification per threshold crossing.
7. `flutter analyze` is clean and `flutter test` passes.

## Open Questions

- Currency symbol / locale to default to (falls back to device locale until specified).
- Whether card payments should be recorded (transfer from cash to card) — out of scope for v1; the app tracks spend, not balances.
