# Implementation Plan: Multi-currency via card pockets

Spec: [`SPEC.md`](SPEC.md) · Tasks: [`todo.md`](todo.md)

## Overview

Add GTQ/USD "pockets" to credit cards, let the expense form pick a pocket in one tap, store every expense with its original currency, a rate snapshot and a Q `baseAmount`, keep the budget in GTQ, and track card statements and card alerts per pocket in native currency. Includes the app's first schema migration (v1 → v2).

## Dependency graph

```
core/currency.dart (Currency, toBase, parseRate, formatRate) + Money.format(currency)
    │
    ├── DB schema v2 + migration ───────────────────────────────┐
    │       │                                                   │
    │       ├── Transaction model/repo + budget math on baseAmount
    │       │
    │       └── CreditCard model/repo (pockets, rate, $ target) │
    │               │                                           │
    │               ├── Card form (currencies, rate, R5)        │
    │               ├── Per-pocket statement math → card list + dashboard
    │               └── AlertScope.cardUsd → alert service      │
    │                                                           │
    └───────────── Expense form pockets (needs all of the above) ┘
                        │
                        └── Expense list rows ($ · ≈ Q)
```

## Architecture Decisions

- **Pocket is derived, not stored.** `CreditCard.currencies` returns the enabled currencies (GTQ first); a pocket is `(card, currency)`. No join table, no extra queries.
- **Rates are `int` micro-units (×1,000,000).** Keeps the domain integer-only like money. Decimal strings exist only in `parseRate`/`formatRate` at the UI edge.
- **`baseAmount` is computed in one place.** `Transaction.baseAmount` is a getter over `toBase(amount, rate)`; the repository persists it to `base_amount`, so no screen can write an inconsistent row.
- **`AlertScope.cardUsd` appended to the enum** instead of encoding currency into `periodKey`. Stored ints stay valid; dedupe logic in `evaluateThresholds` needs no change.
- **Migration via drift's `make-migrations` workflow** (`drift_dev`, already a dev dependency): dump the v1 schema *before* touching tables, then generate step-by-step migration helpers and a schema test. Fallback if the tooling fights us: a hand-written v1 fixture via raw SQL in `NativeDatabase.memory(setup:)`.
- **`Money.format(cents, [Currency currency = Currency.gtq])`** with fixed symbols. The default keeps every existing call site compiling during the transition; card-scoped call sites pass the pocket currency as their tasks land (Tasks 6, 7), and Task 9 audits the rest. The `AmountField` prefix moved from Task 8 to Task 5.
- **Order prevents mixed-currency totals.** USD expenses can only be created in Task 8, *after* card meters (Task 6) and card alerts (Task 7) are pocket-aware. No intermediate build ever sums $ and Q together.

## Task List

### Phase 1: Foundation
- [x] Task 1: Currency core helpers and currency-aware `Money.format`
- [x] Task 2: Schema v2 with migration and migration test

### Checkpoint A: Foundation
- [x] `flutter analyze` clean, `flutter test` green
- [x] Existing app runs on emulator with old data; nothing looks different except `Q` symbol

### Phase 2: Data model slices
- [x] Task 3: Transactions carry currency, rate, baseAmount; budget math uses baseAmount
- [x] Task 4: Cards carry pockets, rate, $ target (model + repo)
- [x] Task 5: Card form: currencies, $ target, rate, R5 blocking

### Checkpoint B: Configurable cards
- [x] Tests green; a card can be set to `Q + $` with rate and targets on the emulator
- [x] Review with human

### Phase 3: Pocket-aware tracking, then entry
- [x] Task 6: Per-pocket statement math, card list meters, dashboard rows
- [x] Task 7: `cardUsd` alerts
- [ ] Task 8: Expense form pocket chips, `$` prefix, `≈ Q` helper, USD save
- [x] Task 9: Expense list rows and currency formatting sweep

### Checkpoint C: Complete
- [ ] Task 10: Success-criteria walkthrough (SPEC §Success Criteria 1–10) on Android emulator
- [ ] Ready for review

## Parallelization

Mostly sequential (shared schema and models). After Task 4: Tasks 5, 6 and 7 are independent and can run in parallel. Task 8 waits for all three.

## Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| First migration loses or corrupts existing user data | High | Task 2 first; v1 schema dumped before any table edit; migration test asserts every row survives with correct defaults; manual check on an emulator with v1 data before Checkpoint A |
| `make-migrations` setup friction (build.yaml, schema dir) | Med | Time-box; fall back to raw-SQL v1 fixture test |
| Pocket chips overflow with several dual cards | Med | `Wrap` layout; widget test with 3 dual cards; spec fallback (card chip + Q/$ toggle) if it looks bad |
| A call site keeps using `amount` where `baseAmount` is meant | Med | Task 3 grep audit of `.amount` on `Transaction`; domain tests with mixed-currency fixtures |
| `intl` symbol differences across locales | Low | Fixed symbols in `Currency`, not `NumberFormat.simpleCurrency` |
| Integer overflow in `amount * rate` | Low | Dart ints are 64-bit; $10M × 7.85e6 ≈ 7.9e15 < 9.2e18; covered by a large-amount test |

## Open Questions

- None blocking.
