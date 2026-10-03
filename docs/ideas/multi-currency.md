# Multi-currency via card pockets

## Problem Statement
How might we let a Guatemalan user log quetzal and dollar spending as fast as today,
see dual-currency card statements in their real currencies, and keep the zero-based
budget in quetzales, without exchange-rate bookkeeping?

## Recommended Direction
Currency is a property of the payment method, not a separate field on the expense.
A dual-currency card appears in the expense form as two "pockets", `Visa Q` and `Visa $`,
alongside `Cash`. One tap picks both card and currency, so entry stays as fast as today.

Each card that has a $ pocket stores a $→Q rate that the user sets: their bank's selling
rate, not the Banguat reference rate, because the bank's rate is what they actually pay.
A $ expense saves the dollar amount, a snapshot of the card's rate and the converted Q amount.
Budgets, category totals, monthly income vs. spend, and alerts on those use the Q amount,
shown with `≈`. Card meters and card alerts use each pocket's own currency, so the $ meter
matches the $ line on the bank statement.

The budget currency is fixed to GTQ (all income is GTQ). There is no global currency
setting: the "configuration" is choosing each card's currencies, rate and targets.
Everything works offline, in line with spec assumption A1.

## Key Assumptions to Validate
- [ ] **Estimate error is small.** For 2 statements, compare (app's $ total × card rate)
      against the Q actually paid. If the error is consistently above ~2%, revisit
      settlement (direction A from the ideation).
- [ ] **Q and $ statements share one cutoff day** on dual-currency cards. Check your
      bank statement and ask the other users.
- [ ] **Users keep the card rate roughly current.** Watch whether it gets edited. If it
      goes stale, add a "rate last updated N days ago" hint on the card.
- [ ] **Pocket chips fit.** 3 dual-currency cards + cash = 7 chips. Try it in the form.
      Fallback: pick the card, then a Q/$ toggle that appears only for dual-currency cards.

## MVP Scope
**In**
- Card setting: currencies = GTQ, USD, or GTQ + USD; a $ rate (required if USD is
  enabled); one target per pocket.
- Expense form: payment chips = Cash + one per card pocket; the amount field uses the
  pocket's symbol; a $ pocket shows "≈ Q 785.00 at 7.85".
- Transaction stores `currency`, `amount` (original minor units), `rate` (snapshot,
  integer ×10⁶), `baseAmount` (Q minor units). Changing a card's rate affects only
  future expenses.
- Budget math, dashboard, monthly-income rule and category alerts use `baseAmount`.
- Card meters and card alerts per pocket, in native currency (currency added to the
  alert key).
- Lists show `$100.00 · ≈ Q 785.00`.
- `Money.format` takes a currency code; GTQ displays as `Q`.
- Drift migration: existing rows → `GTQ`, rate 1, `baseAmount = amount`; existing cards → GTQ only.
- SPEC.md: replace assumption A2 (single currency) with this model.

**Out:** everything below.

## Not Doing (and Why)
- **Settlement / truing up to the real paid rate.** Expected error is under ~1–2%;
  validate before building.
- **Automatic Banguat rate.** It's the wrong rate (banks charge more) and it adds network
  calls to an offline-first app.
- **Base-currency setting.** All income is GTQ; a setting would only add an onboarding step.
- **USD income and a cash $ pocket.** Not needed by current users.
- **Currencies other than GTQ/USD.** No current need; the model extends easily later.
- **Per-expense rate override.** Edit the card rate instead; this keeps the form at one decision.
- **FX-cost analytics, a "dollar envelope", parsing SMS/email bank alerts.** Interesting,
  but none of them is a success criterion right now.

## Open Questions
- Can a card drop its USD pocket once it has $ expenses? (Proposed: no, archive instead.)
- Should the `≈` marker appear on budget and dashboard totals that include $ expenses,
  or only on individual expenses?
- If settlement is ever revived: users said they always pay the full $ balance, so
  "Q paid ÷ $ owed" is a valid way to get the effective rate.
