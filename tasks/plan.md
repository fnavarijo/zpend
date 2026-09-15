# Plan: zpend v1

Source spec: docs/SPEC.md

## Components and dependency order

```
core (Money, YearMonth)
  └─ domain (models, statement_period, budget_math, alert_engine)   ← pure, TDD
       └─ data (drift schema, repositories)
            └─ providers (Riverpod)
                 ├─ features/budget
                 ├─ features/transactions
                 ├─ features/cards
                 ├─ features/dashboard (depends on the three above)
                 └─ features/alerts (+ local notifications)
```

## Phases and checkpoints

1. **Foundation** — deps, folder layout, replace demo app and test. Checkpoint: `flutter analyze` + `flutter test` clean.
2. **Domain** — value types, models, statement period, budget math, alert engine. Checkpoint: unit tests green, no Flutter imports in lib/domain.
3. **Data** — drift tables, codegen, repositories with streams. Checkpoint: in-memory repo tests green.
4. **Budget + Transactions + Cards UI** — vertical slices, each usable on its own. Checkpoint: manual run, widget smoke tests.
5. **Dashboard + Insights** — month picker, overview, spend by category. Checkpoint: widget test renders derived numbers.
6. **Alerts** — evaluate on transaction save, persist AlertEvent, banner + local notification. Checkpoint: success criterion 6.

## Risks

- Drift codegen / build_runner friction on Dart 3.13 → pin versions after `pub get`, run codegen early in phase 3.
- flutter_local_notifications needs platform config (Android manifest, iOS permission) → do it in phase 6, in-app banner is the fallback.
- Riverpod 3 API differences vs 2 → use `Notifier`/`AsyncNotifier` and `ref.watch` on streams only.

## Parallelizable

Phase 4 slices (budget, transactions, cards) are independent once phase 3 lands.
