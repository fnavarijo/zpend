# Prompt: redesign the zpend UI

You are a senior Flutter engineer with strong product-design judgment. Redesign the interface of **zpend**, an offline-first, zero-based expense tracker for one user in Guatemala. The logic is finished and tested. Your job is how the app looks, reads and feels, not what it does.

## Read first

1. `docs/SPEC.md`, then `docs/specs/multi-currency/SPEC.md`, which supersedes parts of it.
2. `lib/app.dart`, `lib/providers.dart` and everything in `lib/features/`.
3. `test/features/`, which defines the UI behaviour you must preserve.
4. [Issue #1](https://github.com/fnavarijo/zpend/issues/1), the spec, which decides how the UI code is organised: layers, shared components, forms, loading states and phases. If it and this prompt disagree on structure, the spec wins.

If this prompt and the code disagree about current behaviour, trust the code and say so in your report.

## Outcome

The user opens the app and can tell within a couple of seconds:

- **Am I OK this month?** Spent vs. earned, and what is left.
- **Which limit is in trouble?** Any category, card or month at 75 % or 100 %.
- **Is every quetzal assigned?** The "To be assigned" amount.

Logging an expense is the most frequent action. It must stay under 5 taps from the dashboard.

## Component libraries

Build on **Material 3 from `material_ui`**, the official package that replaces `package:flutter/material.dart`. Use its components before writing custom ones.

These are the only approved new dependencies. The versions resolve on this project's Flutter 3.47.0 / Dart 3.13.0.

| Package | Use it for | Do not use it for |
|---|---|---|
| `material_ui: ^1.14.0` | All base components and theming | – |
| `fl_chart: ^1.3.2` | Category-share donut on the Dashboard | Replacing `Meter` |
| `flutter_slidable: ^5.2.0` | Revealed Delete action on expense rows | Other lists |

Anything else needs approval first, including upgrading Flutter. Already considered and rejected:

- **`forui`**: the current release needs Flutter 3.50 or later, and adopting it means rewriting every screen.
- **`shadcn_ui`**: adds about 23 packages and also means a full rewrite.
- **`google_fonts`**: not needed. If you want a custom font, propose one bundled through `fonts:` in `pubspec.yaml`, so the app stays fully offline.
- **`skeletonizer`**: data comes from local SQLite almost instantly, and an endless shimmer can make `pumpAndSettle()` time out in tests.

`material_ui` has opt-in Material 3 Expressive support for **some** components, including the common buttons, icon buttons, the FAB, `LoadingIndicator` and `Typography.material2025`. Check the package changelog before relying on it for anything else. `NavigationBar` is not known to have it.

## What exists today

Keep all of this working.

| Surface | Content and actions |
|---|---|
| **Shell** (`app.dart`) | 4 tabs: Dashboard, Expenses, Budget, Cards. Alerts button with unseen count. FAB adds an expense, or a card on the Cards tab. |
| **Dashboard** | Month picker. "Spent vs. earned" meter. Earned, Spent, Left, Unassigned. One meter per card pocket for the current statement. Spend by category, descending, with share and budget meter. |
| **Expenses** | Month picker. Rows with category, date, payment method, note and amount. Tap to edit, swipe to delete. |
| **Expense sheet** | Amount, category, "Paid with" chips (Cash plus one per card pocket), purchase date, optional note. `$` pockets show a live `≈ Q` preview. |
| **Budget** | Month picker. "To be assigned" card with zero, positive and negative states. Income list with add and delete. Categories with assigned, spent and available. Tap to assign. |
| **Cards** | Per card: name, closing day, current statement meter per pocket, previous statement totals. Tap to edit. Empty state with a button. |
| **Card form** | Name, Q/$ selector, target per pocket, bank rate, closing day 1–28, archive switch when editing. A currency with expenses is locked, with a hint. |
| **Alerts** | History of 75 % and 100 % crossings. Opening it marks all as seen. New alerts also show as snackbars after saving an expense. |

Two things that are easy to get wrong:

- **Pocket**: one currency of one card. A dual card has two pockets with separate targets that are never added together.
- **Statement period**: runs between card closing days, not calendar months. Card meters always show the statement containing *today*, whatever month is selected. Make that visible in the design.

## Rules

- Change only `lib/app.dart`, `lib/features/**` widgets, the new `lib/theme/` and `lib/ui/` folders, tests, and `pubspec.yaml`/`pubspec.lock` for the approved packages. The one exception is the Phase 0 import change, which also touches `lib/main.dart`.
- Do not change `lib/core`, `lib/domain`, `lib/data`, `lib/providers.dart`, `alert_service.dart`, the notifiers or the database schema. If a design needs that, stop and ask.
- Money is `int` cents. Format only with `Money.format(cents, currency)`.
- Budgets and totals are in GTQ. `≈` appears only for an individual `$` expense, never on a total.
- Use the existing functions in `budget_math.dart`. Do not recompute totals in widgets.
- Preserve the rate rules in `_rateFor`: editing keeps the saved rate unless the pocket changes.
- Take colours, text styles, spacing and radii from the theme. No hardcoded colours in feature widgets.

### Test contract

Keep these, because tests depend on them:

- **Keys:** `amount`, `category`, `name`, `currencies`, `gtqTarget`, `usdTarget`, `usdRate`
- **Tooltips:** `Add expense`, `Add card`
- **Widget types:** `NavigationBar`, `ChoiceChip` for pockets, `SegmentedButton<Currency>` for card currencies. The amount is the first `TextFormField` in the expense sheet.
- **Text:**
  - `Spent vs. earned`, `To be assigned`, `Add a credit card`, `Add expense`, `Save`
  - Meters: `Q 1,200.00 of Q 3,000.00 · 40%`, `$100.00 of $200.00 · 50%`
  - Expense rows: `Q 120.00`, `$100.00 · ≈ Q 785.00`
  - `$` preview: `≈ Q 785.00 at 7.85`. No `≈` anywhere in the sheet when a Q pocket is selected.
  - Amount prefix: `$ ` with its trailing space, as its own text, once. Keep this when you restyle the amount as the hero.
  - Currency segments in the card form: `Q` and `$`, each once
  - Alert snackbar after saving: contains `Spending at 80%`
  - `Enter a rate like 7.85`
  - `Has $ expenses — archive the card instead`

`transaction_form_test.dart` opens the sheet inside a plain `MaterialApp` without the app theme. Read your `ThemeExtension` with a fallback, never with `!`.

Likely collisions:

- Pockets must be the only `ChoiceChip`s in the expense sheet, because a test counts them. Use another widget for anything like quick dates.
- Keep the FABs icon-only. An extended FAB labelled "Add expense" would duplicate the sheet's button text.
- Tests tap `Save` and `Add expense` without scrolling, on an 800×600 surface. Open sheets with `isScrollControlled: true` and pin the action button outside the scrollable area.

Many finders expect exactly one match, so repeating a tab name, category name or meter label on the same screen can break them. Never delete or loosen a test to make it pass. If a deliberate design change requires a test edit, keep the same behaviour covered and list the edit in your report.

## Design direction

Calm, precise and numbers-first. It should feel like a well-kept ledger, not a bank advert.

- **Hierarchy:** one dominant number per screen. Dashboard: what is left. Budget: "To be assigned". Everything else is quieter.
- **Numbers:** tabular figures, right-aligned in lists. Amounts never wrap or get cut off.
- **Colour:** keep the teal seed unless you can justify a better one. Reserve strong colour for status: normal, warning from 75 %, over from 100 %. Define these as a `ThemeExtension` with light and dark values. Never signal status by colour alone; add an icon or text.
- **Grouping:** prefer spacing and section headers to putting everything in cards. Group expenses by day.
- **Donut:** at most 5 categories plus "Other". Keep the ranked list beside or below it, because the list carries the exact values. Hide the chart when there is no spend.
- **Forms:** make the amount the hero of the expense sheet. Use bottom sheets for the income, assign and card forms too, so every form behaves the same. Keep the primary button reachable above the keyboard.
- **States:** design empty, loading and error states for each screen. Today most screens use `.value ?? const []`, so loading and errors both look like "no data". An empty state says what to do next and offers the action.
- **Motion:** short and functional. Respect the system's reduced-motion setting.
- **Copy:** plain, sentence case, in English.

### Fix along the way

- The assign dialog in `budget_screen.dart` shows a `$` prefix on a GTQ amount. It must be `Q`.
- "Every dollar has a job" and "Give these dollars a job below" should refer to quetzales.
- `Meter` and `AlertsScreen` hardcode `Colors.orange`. Use the new warning colour.
- The month picker arrows and the icon-only add and delete buttons on Budget have no tooltips, so screen readers cannot name them.

### Report, do not build

These are gaps in functionality. Mention them at the end; do not implement them unless asked.

- An archived card cannot be reached again to unarchive it.
- Categories can be renamed and archived in `CategoryRepository`, but there is no UI for it.
- Deletes have no undo.

## Accessibility and layout

- Contrast of at least 4.5:1 for text, and 3:1 for large text, icons and meter fills, in light and dark.
- Touch targets of at least 48×48 dp.
- Nothing overflows at 360 dp wide with text scale 2.0. Check the four Dashboard stats and long card names such as "Mastercard Black $".
- Meters and the donut have meaningful semantic labels.

## Plan

Work on a feature branch. Every commit needs `flutter analyze` clean, `flutter test` green and a one-line message. In phases 2 to 5, commit the structural move first and the restyle second. The baseline before you start is 0 analyzer issues and 85 passing tests.

**Phase 0: move to `material_ui`, with no intended visual changes.** Some component defaults differ slightly in the new package, such as the dimming behind dialogs. Leave those alone.

1. Run `flutter pub add material_ui`.
2. Run `dart fix --apply --code=migrate_design_widgets`. It covers both `lib/` and `test/`. If it reports nothing to fix, replace the import with find and replace instead.
3. Confirm no file in `lib/` or `test/` still imports `package:flutter/material.dart`.

Do this before adding any other package. The old and new libraries define *different classes with the same names*. If they are mixed, themes silently fall back to defaults and test finders such as `find.byType(NavigationBar)` match nothing. You should not need `MaterialUiCompatibilityBridge`.

**Phase 1: theme and shared widgets.** Create `lib/theme/` with the colour scheme, status colours, text styles and spacing. Move `Meter`, `MonthPicker` and `AmountField` to `lib/ui/` and restyle them. Build the other shared components in the phase that first needs them, as listed in the spec.

**Phase 2: shell and Dashboard.** Add `fl_chart` here.

**Phase 3: Expenses list and expense sheet.** Add `flutter_slidable` here.

**Phase 4: Budget and its forms.**

**Phase 5: Cards, card form and Alerts.**

**Phase 6: review pass.** Check every screen in light and dark, at 360 dp and text scale 2.0, with empty and realistic data. Include a dual-currency card, a limit between 75 % and 100 %, one over 100 %, and a negative "To be assigned".

Before Phase 1, show the user a short design proposal: palette, type scale, and a text wireframe of the Dashboard and the expense sheet. Wait for approval. After that, continue through the phases without stopping unless a rule above says to ask.

Add widget tests for new behaviour: meter status at 74, 75 and 100 %, donut grouping into "Other", error states, and the `Q` prefix when assigning.

## Environment

- Run the app on the Android emulator named `pixel`. There is no iOS simulator on this machine.
- If your shell is sandboxed, `flutter` commands need to run outside the sandbox.
- Repo skills in `.agents/skills/` may help, especially `flutter-build-responsive-layout` and `flutter-fix-layout-issues`.

## Done when

- Every feature in "What exists today" still works, and all four fixes are in.
- `flutter analyze` is clean and all tests pass, with no test removed or weakened.
- You looked at each screen running on the emulator, in light and dark.
- Your final report has screenshots, the dependencies added, any test edits with reasons, anything you could not verify, and the functional gaps you noticed.
