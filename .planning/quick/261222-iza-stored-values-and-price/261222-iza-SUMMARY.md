---
phase: quick-261222-iza
plan: 01
subsystem: Today, Insights, History, drink forms, import
tags: [crash, price, import, tdd]
status: complete
requires: [quick-261222-i7l]
provides:
  - Int(saturating:), PriceLimits, ConsumptionEvent.countedQuantity
completed: 2026-12-22
---

# Quick 261222-iza: stored values and price — Summary

**Done:** all four truths of the plan hold. Rules: `docs/domain.md`, "Import limits". Decisions: `docs/DEVLOG.md`, 2026-12-22 14:00.

**Red:** `Int(...)` crashed the test process for calories, walk and serving labels, and both UI tests failed on Today. Price: 7
failures and "-5" in the field. After the review: 5 failures (NaN grams, quantity overflow, Edit, minus sign).

**Green:** 368 of 368 and, before it, 138 of 138 on the iPhone 18 Pro simulator, no build warnings. `Int+Saturating`,
`PriceLimits`, `WalkEquivalent` and `DrinkPrice` have 100 % line coverage.

**Deviations from the plan:**
- The minus sign goes when the field loses focus, not while typing: both ways of removing it during typing lost digits. A UI test
  that passed once and failed once showed it.
- Added after the review: grams that are not finite are 0, portions are capped in totals, Edit and Log Again drop an unusable price.
- `UITestSeed.seedFixtures` uses a switch for the datasets, to stay under 300 lines.

**Left open:** backup export fails while an infinite volume is stored; a stored ABV precision of 0 (both older, open-questions.md).
Full suite not run (owner decision).

## Self-Check: PASSED
