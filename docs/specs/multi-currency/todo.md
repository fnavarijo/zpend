# Tasks: Multi-currency via card pockets

Spec: [`SPEC.md`](SPEC.md) · Plan: [`plan.md`](plan.md)

Every task also clears the standing bar: `flutter analyze` clean, `flutter test` green, no hand edits to `*.g.dart`, codegen re-run when tables change (`dart run build_runner build --delete-conflicting-outputs`).

---

## Task 1: Currency core helpers and currency-aware `Money.format`

**Description:** Add `lib/core/currency.dart` with `enum Currency { gtq, usd }` (code `'GTQ'`/`'USD'`, symbol `Q`/`$`, `fromCode`), `toBase(amount, rate)`, `parseRate(String) → int?` and `formatRate(int) → String`. Change `Money.format` to take an optional `Currency` (default GTQ) and render with the fixed symbol.

**Acceptance criteria:**
- [x] `toBase(10000, 7850000) == 78500`; half-up rounding; `toBase(x, 1000000) == x`
- [x] `parseRate('7.85') == 7850000`, `parseRate('7.8512') == 7851200`; `null` for empty, `0`, negative, non-numeric, >4 decimals
- [x] `Money.format(123456) == 'Q 1,234.56'`, `Money.format(10000, Currency.usd) == '\$100.00'` (matches the SPEC's display examples: `Q` followed by a space, `$` attached)

**Verification:**
- [x] `flutter test test/core/currency_test.dart`
- [x] Full `flutter test` green (existing callers still compile)

**Dependencies:** None
**Files:** `lib/core/currency.dart` (new), `lib/core/money.dart`, `test/core/currency_test.dart` (new)
**Scope:** S

---

## Task 2: Schema v2 with migration and migration test

**Description:** Before editing tables, dump the v1 schema with drift's `make-migrations` workflow. Then add the new columns from SPEC §Migration, bump `schemaVersion` to 2, add a `MigrationStrategy` that adds columns and runs `UPDATE transactions SET base_amount = amount`, and add a migration test. Domain models are not touched in this task.

**Acceptance criteria:**
- [x] v1 schema snapshot committed under `drift_schemas/` (or equivalent) before any table edit
- [x] Migration test: a v1 DB with a card, transactions, assignment, income and alert migrates to v2 with all rows intact, cards `has_gtq=1, has_usd=0, usd_target_amount=0, usd_rate=NULL`, transactions `currency='GTQ', rate=1000000, base_amount=amount`
- [x] Fresh install (`onCreate`) produces the same v2 schema

**Verification:**
- [x] `flutter test test/data/`
- [x] Manual: install v1 build on emulator, add data, install this build, data still shows (done on a physical Android phone)

**Dependencies:** None (can run alongside Task 1)
**Files:** `lib/data/database.dart`, `lib/data/database.g.dart` + `lib/data/database.steps.dart` (generated), `drift_schemas/*` (generated), `build.yaml`, `test/drift/zpend/migration_test.dart` (generated, filled with data)

**Notes:** Until Task 3, `TransactionRepository` writes `baseAmount = amount` so new rows stay consistent. Migration test verified to fail when the backfill is removed.
**Scope:** M

---

### Checkpoint A: Foundation
- [x] `flutter analyze` clean, `flutter test` green
- [x] App runs on emulator with pre-existing data; only visible change is the `Q` symbol

---

## Task 3: Transactions carry currency, rate, baseAmount; budget math uses baseAmount

**Description:** Add `currency`, `rate`, `baseAmount` to the `Transaction` model and mapper. `TransactionRepository.add/update` take `currency` and `rate` (defaults GTQ / 1_000_000) and compute `baseAmount` with `toBase`. Switch `monthSpent`, `categorySpent`, `spendByCategory` to `baseAmount`. Audit every `.amount` read on `Transaction` across `lib/`.

**Acceptance criteria:**
- [x] Repo round-trip preserves all three fields; `baseAmount` is always `toBase(amount, rate)` (never passed in by callers)
- [x] Budget math tests with a mixed GTQ/USD fixture sum `baseAmount`
- [x] Grep audit done: no remaining budget/insight/month code reads `Transaction.amount`

**Verification:**
- [x] `flutter test test/domain/budget_math_test.dart test/data/repositories_test.dart`
- [x] Full `flutter test` green

**Notes:** `baseAmount` is a getter (`toBase(amount, rate)`) on `Transaction`, so callers cannot pass an inconsistent value; the repository persists it to the `base_amount` column. Only remaining `Transaction.amount` read in budget code is `cardStatementSpent` (Task 6).

**Dependencies:** 1, 2
**Files:** `lib/domain/models/transaction.dart`, `lib/data/repositories/mappers.dart`, `lib/data/repositories/transaction_repository.dart`, `lib/domain/budget_math.dart`, tests
**Scope:** M

---

## Task 4: Cards carry pockets, rate, $ target (model + repo)

**Description:** Add `hasGtq`, `hasUsd`, `usdTargetAmount`, `usdRate` to `CreditCard` (with asserts: at least one currency; `usdRate > 0` when `hasUsd`) and a `pockets` getter. Update mapper and `CardRepository.create/update`. Add `TransactionRepository.hasExpenses(cardId, currency)` for R5.

**Acceptance criteria:**
- [x] Repo round-trip of all new card fields
- [x] `currencies` (the pockets) returns GTQ only / USD only / both in that order
- [x] `hasExpenses(cardId, Currency.usd)` true only when a USD transaction exists for that card

**Verification:**
- [x] `flutter test test/data/repositories_test.dart`

**Notes:** Pockets are exposed as `CreditCard.currencies` (a card's pocket is `(card, currency)`). Added `CreditCard.copyWith`.

**Dependencies:** 2, 3
**Files:** `lib/domain/models/credit_card.dart`, `lib/data/repositories/mappers.dart`, `lib/data/repositories/card_repository.dart`, `lib/data/repositories/transaction_repository.dart`, `test/data/repositories_test.dart`
**Scope:** M

---

## Task 5: Card form: currencies, $ target, rate, R5 blocking

**Description:** In `showCardForm`, add a multi-select `SegmentedButton` (`Q`, `$`; both selected = dual), show Q target when Q is on and $ target + "Bank rate (Q per $)" when $ is on, validate rate with `parseRate`, and disable turning off a currency that `hasExpenses` (hint: "Has $ expenses — archive the card instead").

**Acceptance criteria:**
- [x] Creating a `Q + $` card with targets and rate `7.85` persists `usdRate=7850000`
- [x] Invalid rates (empty, 0, `abc`, `7.12345`) show a validation error
- [x] With a USD expense on the card, the `Q`-only option is disabled (and vice versa for GTQ)

**Verification:**
- [x] Widget test in `test/features/cards_test.dart` (new)
- [x] Manual: create a dual card (done on a physical Android phone)

**Notes:** Pulled the `AmountField` currency prefix forward from Task 8 (the Q target field would otherwise show `$`). R5 is enforced by disabling the locked segment, which stays selected.

**Dependencies:** 4
**Files:** `lib/features/cards/cards_screen.dart`, `lib/features/shared/amount_field.dart`, `test/features/cards_test.dart` (new, was `card_form_test.dart`)
**Scope:** S

---

### Checkpoint B: Configurable cards
- [x] Tests green; dual card configurable on emulator
- [x] Review with human before Phase 3

---

## Task 6: Per-pocket statement math, card list meters, dashboard rows

**Description:** `cardStatementSpent` gains `required Currency currency` and sums `amount` for that pocket only. Card list shows one meter per pocket (current statement) and one total per pocket (previous). Dashboard card section shows one row per pocket. Meters and totals format with the pocket's currency.

**Acceptance criteria:**
- [x] Domain test: a USD expense counts only in the USD pocket, by its `amount`
- [x] Dual card renders two meters labeled `Q` and `$` with their own targets
- [x] GTQ-only cards look exactly as before

**Verification:**
- [x] `flutter test test/domain/budget_math_test.dart test/features/cards_test.dart`

**Notes:** Added `CreditCard.targetFor(currency)`. `test/features/card_form_test.dart` renamed to `cards_test.dart` (now covers form and list). Alert service passes `Currency.gtq` until Task 7.

**Dependencies:** 4
**Files:** `lib/domain/budget_math.dart`, `lib/features/cards/cards_screen.dart`, `lib/features/dashboard/dashboard_screen.dart`, `lib/features/shared/meter.dart` (currency param), `test/domain/budget_math_test.dart`
**Scope:** M

---

## Task 7: `cardUsd` alerts

**Description:** Append `cardUsd` to `AlertScope`. In `AlertService.evaluateAfterTransaction`, evaluate the card scope matching the transaction's currency: `card` + `targetAmount` for GTQ, `cardUsd` + `usdTargetAmount` for USD, with consumed from `cardStatementSpent(currency:)`. Alert text uses the pocket currency. Category/month alerts use `baseAmount` (already via Task 3).

**Acceptance criteria:**
- [x] `AlertScope.cardUsd.index == 3` (existing indexes unchanged)
- [x] Crossing 75 %/100 % of a $ target fires exactly one `cardUsd` alert each per statement; Q-pocket alerts on the same card unaffected
- [x] Alert body reads like `$150.00 of $200.00 this statement`

**Verification:**
- [x] `flutter test test/features/alert_service_test.dart` (scope index test lives here too)

**Notes:** $ alert titles read `Amex $ at 80% of target`; the alerts list shows `Amex $ reached 75%`.

**Dependencies:** 4, 6 (uses `cardStatementSpent(currency:)`)
**Files:** `lib/domain/models/alert_event.dart`, `lib/features/alerts/alert_service.dart`, `lib/features/alerts/alerts_screen.dart` (if scope-specific UI), `test/features/alert_service_test.dart`
**Scope:** S

---

## Task 8: Expense form pocket chips, `$` prefix, `≈ Q` helper, USD save

**Description:** Replace the "Paid with" dropdown with a `Wrap` of `ChoiceChip`s: `Cash`, then per non-archived card one chip per pocket (single-currency card → name only; dual → `Visa Q`, `Visa $`). Amount field prefix follows the pocket. For a $ pocket, show `≈ Q 785.00 at 7.85` when the amount parses. Save passes currency and rate (card's `usdRate` for new; R3 on edit).

**Acceptance criteria:**
- [x] Selecting `Visa $`, entering `100` with rate 7.85 saves `amount=10000, currency=USD, rate=7850000, baseAmount=78500` (SPEC SC3)
- [x] Editing an old USD expense's amount keeps its saved rate; switching it to a GTQ pocket sets rate 1_000_000
- [x] 3 dual cards + cash render without overflow

**Verification:**
- [x] Widget tests in `test/features/app_test.dart` or `test/features/transaction_form_test.dart` (new)
- [x] Manual: log a $ expense on a physical Android phone, check budget and card meter

**Notes:** The overflow test caught the sheet overflowing by 56px with 7 chips; the form now scrolls. `AmountField` currency prefix was already done in Task 5.

**Dependencies:** 3, 5, 6, 7
**Files:** `lib/features/transactions/transaction_form.dart`, `test/features/transaction_form_test.dart` (new)
**Scope:** M

---

## Task 9: Expense list rows and currency formatting sweep

**Description:** Expense rows show `Q 120.00` for GTQ and `$100.00 · ≈ Q 785.00` for USD. Sweep remaining `Money.format` call sites so card-scoped values use the pocket currency and budget-scoped values use GTQ. `≈` only on individual $ rows.

**Acceptance criteria:**
- [x] USD row trailing text matches `$100.00 · ≈ Q 785.00`
- [x] No aggregate total shows `≈`
- [x] Grep shows no `Money.format` on a card-pocket value without a currency argument

**Verification:**
- [x] `flutter test test/features/`

**Notes:** Sweep result: budget-scoped call sites (budget screen, dashboard totals, category/month alerts) correctly use the GTQ default; card-scoped ones (meters, previous-statement totals, card alerts) pass the pocket currency. Only the expense row needed a change.

**Dependencies:** 8
**Files:** `lib/features/transactions/transactions_screen.dart`, plus any call sites found in the sweep
**Scope:** S

---

## Task 10: Success-criteria walkthrough

**Description:** Run SPEC §Success Criteria 1–10 end-to-end on a physical Android phone, starting from an install that has v1 data.

**Acceptance criteria:**
- [x] Each of SC1–SC10 checked off with a note of how it was verified
  - SC1: migration data-integrity test + on-device upgrade (Checkpoint A)
  - SC2: `cards_test.dart` + on-device card setup (Q + $, target 200, rate 7.85)
  - SC3, SC4: `transaction_form_test.dart` + on-device $100 entry, ≈ Q 785.00 preview, keyboard open
  - SC5: `budget_math_test.dart`, `alert_service_test.dart` + category spent +Q 785 on device
  - SC6: `cards_test.dart` + on-device meters ($100 of $200 · 50 %, Q meter unchanged)
  - SC7: `alert_service_test.dart` + single `Visa $` alert on device
  - SC8: `transaction_form_test.dart` + on-device rate change to 8.00
  - SC9: `cards_test.dart` + greyed-out $ on device
  - SC10: `flutter analyze` clean, `flutter test` 85 passing
- [x] Any gap filed as a follow-up task here (none found)

**Verification:**
- [x] `flutter analyze`, `flutter test`, manual walkthrough

**Dependencies:** 1–9
**Scope:** XS

---

### Checkpoint C: Complete
- [x] All SPEC success criteria met
- [x] Ready for review
