# zpend

Offline-first, zero-based expense tracker with credit-card statement awareness.
See `docs/SPEC.md` for the full specification and `tasks/` for the plan.

## Run

```
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after editing lib/data/database.dart
flutter run
```

## Verify

```
flutter analyze
flutter test
```

## Layout

- `lib/core` money and month value types
- `lib/domain` pure logic: statement periods, budget math, alert thresholds
- `lib/data` drift database and repositories
- `lib/features` dashboard, expenses, budget, cards, alerts
