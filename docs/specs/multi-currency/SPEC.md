# Spec: Multi-currency via card pockets

Source idea: [`docs/ideas/multi-currency.md`](../../ideas/multi-currency.md).
Base spec: [`docs/SPEC.md`](../../SPEC.md). This spec **replaces assumption A2** (single currency) there; everything else in the base spec still applies unless stated below.

## Objective

zpend is used mainly in Guatemala by its author and a few others. Income is always in quetzales (GTQ), but some spending happens in US dollars (USD) on **dual-currency credit cards**, which keep a separate $ balance and bill it on its own statement line.

We are building:

1. **Card pockets.** A card holds GTQ, USD, or both. Each (card, currency) pair is a *pocket* with its own statement target.
2. **Pocket-based entry.** In the expense form, "Paid with" becomes a row of chips: `Cash` plus one chip per pocket (`Visa Q`, `Visa $`). One tap picks both card and currency.
3. **Per-card exchange rate.** A card with a $ pocket stores the user's bank $→Q rate. A $ expense saves its dollar amount, a snapshot of that rate, and the converted Q amount.
4. **One budget currency.** Budgets, category totals, monthly income vs. spend, insights, and the alerts on those use the Q amount. GTQ is fixed; there is no currency setting.
5. **Native card meters.** Card statement meters and card alerts are per pocket, in that pocket's currency, so the $ meter matches the $ line on the bank statement.

### User stories

- As a user with a dual-currency card, I set the card to "GTQ + USD", give it a Q target, a $ target and my bank's rate (7.85), so that both statement lines are tracked.
- As a user logging a $100 online purchase, I tap `Visa $`, type 100, see "≈ Q 785.00 at 7.85", and save, with no extra decisions compared to a Q expense.
- As a user reviewing my budget, my category spend includes that purchase as Q 785.00.
- As a user checking my card, I see the current statement as two meters: `Q 1,200 / Q 3,000` and `$100 / $200`.
- As a user whose bank rate changed, I edit the card's rate. New $ expenses use it; past expenses keep their saved rate.

### Out of scope (see idea doc "Not Doing")

Settling at the real paid rate, automatic/Banguat rates, base-currency setting, USD income, a cash $ pocket, currencies other than GTQ/USD, overriding the rate on a single expense, FX analytics, parsing bank alerts.

## Domain Model changes

```
Currency      enum { gtq, usd }                                   // stored as 'GTQ' / 'USD'
CreditCard    { id, name, cutoffDay, archived,
                hasGtq, hasUsd,                                  // at least one true
                targetAmount,                                    // Q target, cents (existing column)
                usdTargetAmount,                                 // $ target, cents; 0 when !hasUsd
                usdRate }                                        // Q per $ × 1_000_000; null when !hasUsd
Transaction   { id, date, categoryId, cardId?, note?,
                amount,                                          // cents in [currency] (existing column)
                currency,                                        // GTQ for cash
                rate,                                            // Q per unit × 1_000_000; 1_000_000 for GTQ
                baseAmount }                                     // getter: toBase(amount, rate); persisted to base_amount
Pocket        (cardId, currency)                                 // derived via CreditCard.currencies, not stored
```

Rules:

- **R1** Cash/debit expenses (`cardId == null`) are always GTQ.
- **R2** A $ expense takes `rate` from its card's `usdRate` when it is created.
- **R3** Editing an expense keeps its `rate` unless the pocket changes. If the pocket changes, `rate` is re-read from the new pocket's card (or set to 1_000_000 for a GTQ pocket). `baseAmount` is always recomputed from `amount` and `rate`.
- **R4** Changing a card's `usdRate` never modifies existing transactions.
- **R5** A card cannot turn off a currency that has expenses on it (the toggle is disabled with a hint "Has $ expenses — archive the card instead"). At least one currency must stay on.
- **R6** `usdRate` must be > 0 when `hasUsd`. The input accepts up to 4 decimals (e.g. `7.8512`).
- **R7** Rounding: `baseAmount = (amount * rate + 500_000) ~/ 1_000_000` (round half up on positive cents).

### Derived values (changes to base spec)

| value | was | becomes |
|---|---|---|
| `monthSpent(m)` | Σ amount | Σ **baseAmount** |
| `categorySpent(c, m)` | Σ amount | Σ **baseAmount** |
| `spendByCategory(m)` | Σ amount | Σ **baseAmount** |
| `cardStatementSpent(card, p)` | Σ amount where cardId | Σ **amount** where cardId **and currency = pocket currency** |

### Alert scopes (changes to base spec)

| scope | limit | consumed | periodKey |
|---|---|---|---|
| card (Q pocket) | card.targetAmount | cardStatementSpent(card, GTQ, p) | period start date |
| **cardUsd** (new) | card.usdTargetAmount | cardStatementSpent(card, USD, p) | period start date |

`AlertScope.cardUsd` is **appended** to the enum so the integer indexes already stored stay valid. Category and month alerts are unchanged apart from using `baseAmount`.

## UI changes

**Card form** (`features/cards/cards_screen.dart`)
- "Currencies" control: multi-select `SegmentedButton` with `Q` and `$`; both selected = dual card. At least one stays selected.
- Q target field visible when Q is on; $ target and "Bank rate (Q per $)" fields visible when $ is on.
- Options disabled per R5.

**Card list**
- One meter per pocket for current statement, labeled with currency; previous statement shows one total per pocket.

**Expense form** (`features/transactions/transaction_form.dart`)
- "Paid with" = wrap of ChoiceChips: `Cash`, then for each non-archived card, one chip per enabled pocket. A single-currency card shows its name only (`Visa`); a dual card shows `Visa Q` and `Visa $`.
- Default selection for a new expense: `Cash` (unchanged behaviour).
- Amount field prefix shows the selected pocket's symbol (`Q` / `$`).
- When a $ pocket is selected and the amount parses, a helper line shows `≈ Q 785.00 at 7.85`.

**Lists and dashboard**
- Expense rows: GTQ → `Q 120.00`; USD → `$100.00 · ≈ Q 785.00`.
- `≈` appears **only** on individual $ expenses, not on aggregate totals.
- Dashboard per-card section shows one row per pocket in native currency.

**Formatting**
- `Money.format(cents, currency)` uses fixed symbols `Q` and `$` (not locale-derived, which may render `US$`), with grouping `1,234.56`.

## Tech Stack

Unchanged from base spec: Flutter 3.47, Dart 3.13, `flutter_riverpod` 3.x, `drift` + `drift_flutter`, `intl`, `flutter_local_notifications`. **No new dependencies.**

## Commands

```
Get deps:     flutter pub get
Codegen:      dart run build_runner build --delete-conflicting-outputs
Analyze:      flutter analyze
Test:         flutter test
Run:          flutter run
```

## Project Structure

New and touched files only:

```
lib/
  core/
    currency.dart              → NEW: Currency enum, code/symbol, rate helpers (toBase, parseRate, formatRate)
    money.dart                 → format() takes a Currency
  domain/
    models/credit_card.dart    → hasGtq, hasUsd, usdTargetAmount, usdRate, currencies, targetFor, copyWith
    models/transaction.dart    → currency, rate, baseAmount getter
    models/alert_event.dart    → AlertScope.cardUsd appended
    budget_math.dart           → baseAmount sums; cardStatementSpent(currency:)
  data/
    database.dart              → new columns, schemaVersion 2, MigrationStrategy
    repositories/              → card/transaction repos + mappers carry new fields
  features/
    cards/cards_screen.dart    → currency selector, per-pocket targets/meters
    shared/amount_field.dart   → currency prefix
    shared/meter.dart          → currency param
    transactions/              → pocket chips, symbol, ≈ helper, list rows
    dashboard/                 → per-pocket card rows
    alerts/alert_service.dart  → evaluate per pocket
test/
  core/currency_test.dart      → NEW
  domain/budget_math_test.dart → USD cases (baseAmount sums, per-pocket statements, targetFor)
  drift/zpend/                 → NEW (generated by make-migrations): schema + v1 → v2 data-integrity test
  data/repositories_test.dart  → new fields round-trip, hasExpenses
  features/cards_test.dart     → NEW: card form + per-pocket meters
  features/transaction_form_test.dart → NEW: pocket chips, ≈ preview, rate snapshot rules
  features/alert_service_test.dart    → cardUsd alerts
  features/app_test.dart       → expense list rows
build.yaml                     → drift make-migrations config
drift_schemas/zpend/           → schema snapshots v1, v2
docs/specs/multi-currency/
  SPEC.md                      → this file
  plan.md, todo.md             → plan + task list for this feature
```

## Migration (schemaVersion 1 → 2)

- `credit_cards`: add `has_gtq BOOL NOT NULL DEFAULT 1`, `has_usd BOOL NOT NULL DEFAULT 0`, `usd_target_amount INT NOT NULL DEFAULT 0`, `usd_rate INT NULL`.
- `transactions`: add `currency TEXT NOT NULL DEFAULT 'GTQ'`, `rate INT NOT NULL DEFAULT 1000000`, `base_amount INT NOT NULL DEFAULT 0`, then `UPDATE transactions SET base_amount = amount`.
- No data is deleted; existing alerts remain valid.

## Code Style

Follows base spec. Example of the expected style for the new core helper:

```dart
/// Q cents for [amount] cents of a currency converted at [rate]
/// (Q per unit × 1_000_000), rounded half up.
int toBase(int amount, int rate) => (amount * rate + 500000) ~/ 1000000;
```

- Rates are `int` micro-units everywhere in the domain; parsing/formatting the decimal string happens at the UI edge (`parseRate('7.85') == 7850000`).
- Domain stays pure: `Currency` lives in `core/`, no Flutter or drift imports.

## Testing Strategy

TDD for all pure logic, per base spec.

- **Unit (test/core, test/domain):** `toBase` rounding (incl. half-up and large amounts), `parseRate`/`formatRate` (4 decimals, invalid input), `Money.format` per currency, budget math using `baseAmount`, `cardStatementSpent` filtered by currency, `cardUsd` alerts not colliding with `card` (in `test/features/alert_service_test.dart`).
- **Data (test/data, test/drift):** migration test that opens a v1 database with rows, migrates to v2, and asserts cards are GTQ-only with unchanged targets and transactions have `currency='GTQ'`, `rate=1000000`, `baseAmount=amount`. Repo round-trip of new fields. R4 (rate change doesn't touch old rows).
- **Widget (test/features):** expense form shows pocket chips for a dual card, `$` prefix and `≈ Q` helper, saves a USD transaction with correct `baseAmount`; card form blocks disabling $ when $ expenses exist (R5).
- `flutter analyze` clean and `flutter test` green before any task is marked done.

## Boundaries

- **Always:** keep money and rates as `int`; compute `baseAmount` only through `toBase`; append (never reorder) enum values that are persisted; run analyze + tests before finishing a task.
- **Ask first:** any schema change beyond the migration above; new dependencies; changing how existing GTQ-only users see their data; anything from the Out of scope list.
- **Never:** recompute `baseAmount` of existing transactions when a card rate changes; drop or rewrite existing rows in the migration; edit `*.g.dart` by hand; commit without being asked.

## Success Criteria

1. Upgrading an existing install keeps every card, transaction, assignment, income entry and alert; all budget, card and dashboard numbers are identical before and after (verified by migration test).
2. A card can be set to `Q`, `$` or `Q + $`, with a target per enabled pocket and a rate when `$` is on; invalid rate (empty, 0, non-numeric, >4 decimals) is rejected.
3. In the expense form, a dual card appears as two chips; selecting `Visa $` and entering `100` shows `≈ Q 785.00 at 7.85` (card rate 7.85) and saves `amount=10000, currency=USD, rate=7850000, baseAmount=78500`.
4. Logging a $ expense takes the same number of taps as a Q expense on a card (one chip tap replaces the dropdown selection).
5. Category spent, month spent, insights and "never spend more than earned" include $ expenses at their `baseAmount`.
6. The card view shows separate Q and $ meters for the current statement; a $100 expense moves only the $ meter, by $100.
7. Crossing 75 % / 100 % of a $ target fires exactly one `cardUsd` alert per threshold per statement, independent of Q-pocket alerts on the same card.
8. Changing a card's rate affects only expenses created afterwards; editing an old $ expense's amount keeps its saved rate.
9. A card with $ expenses cannot switch off `$`.
10. `flutter analyze` clean, `flutter test` green.

## Open Questions

- None blocking. Assumptions to validate after release (from the idea doc): estimate error stays under ~2 % vs. the bank bill; Q and $ statements share one cutoff day; chips still fit with several dual cards (fallback: card chip + Q/$ toggle).
