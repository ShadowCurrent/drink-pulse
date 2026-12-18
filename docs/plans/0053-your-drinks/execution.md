# 0053 — Execution Log

Append-only. Never edit or delete previous entries.

---

## 2026-12-18 — Plan approved and frozen

### Done
- The owner approved the plan, with the rules for hidden periods, the 1 % band and the All Time average.
- 0 % drinks are left out of every figure. Showing them is a separate later task (todo and prompt written).

## 2026-12-18 — Task 1: Guideline Comparison limit and six rows

### Done
- Red: 14 of 147 results failed (old daily limit x days; three rows). Green: 152 of 152, `GuidelineLimitsTests`,
  `InsightsViewModelTests` and `InsightsUITests`, iPhone 18 Pro simulator.

### Deviations from plan
- `test_comparisonRowMarker_isAbsent_whenGuidelineIsNotCompared` uses the custom guideline now: US is compared.

## 2026-12-18 — Task 2: what you drink and fun facts (Domain)

### Done
- Red: 52 of 54 results failed on empty skeletons (two "no drinks" tests pass on an empty result by nature). Some failed
  through a crash on an empty month list; the tests got `#require` and failed on their expectations in a second run
  (31 of 37).
- Found while implementing: on the first day of a month, All Time left that month out of Types by Month. Test first
  (red: `[11]` instead of `[11, 12]`), then fixed.
- Green: 71 of 71 new results; `DrinkTypeGroupTests`, `AlcoholStrengthTests` and `RecentDrinksTests` still green.

### Deviations from plan
- `DrinkTypesByMonth` takes the window and today; the first log is the start of the window, so it is not a parameter.
- `totalVolume(ml:)` returns a small `TotalVolume` struct instead of a tuple, so it can be compared in tests.

## 2026-12-18 — Task 3: habits and how it's going (Domain)

### Done
- Red: 40 of 41 results failed on empty skeletons (the sum of no types is 0 by nature). Green: 172 of 172 for all new
  Domain classes plus `InsightsTrendTests` and `GuidelineLimitsTests`. No build warnings.
- Found by the coverage check: a drink named "beer" and an unnamed beer with the same serving, count and date came in
  random order. Test first (red), then fixed in the sort key.
- Coverage of all new Domain files: 100 %. Measured with `xcodebuild -enableCodeCoverage YES`, because the test action
  in Xcode MCP collected no coverage data.

### Deviations from plan
- The 1 % band moved from `InsightsTrend` to `ConsumptionChange.isUnchanged(fraction:)`, so the hero and What Changed
  share one rule. It allows 1e-9 for floating-point noise.
- `MonthExtremes` takes the window and today; the first log is the start of the window.
- `Calendar.days(in:)` is `nonisolated` now, so Domain types can call it.
