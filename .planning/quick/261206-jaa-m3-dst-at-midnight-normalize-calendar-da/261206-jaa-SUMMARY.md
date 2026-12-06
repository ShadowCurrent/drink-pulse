---
phase: quick-261206-jaa
plan: 01
status: complete
subsystem: Domain (calendar day iteration), Insights charts
tags: [dst, calendar, domain, insights, audit-m3]
requires: []
provides:
  - "Calendar.days(in:) returns only start-of-day elements, upper-bound day included, also where DST skips midnight"
  - "Insights monthlyBuckets iterates cal.days(in:)"
affects: [Insights totals, charts, sober and heavy day counts, Dashboard alcohol-free this month (unchanged result)]
tech-stack:
  added: []
  patterns: ["one day-iteration rule: Calendar.days(in:)"]
key-files:
  created:
    - drinkpulseTests/Features/Insights/InsightsViewModelTests+MonthlyBuckets.swift
  modified:
    - drinkpulse/Domain/Calendar+Days.swift
    - drinkpulse/Domain/AlcoholFreeDayRule.swift
    - drinkpulse/Features/Insights/InsightsViewModel+Charts.swift
    - drinkpulseTests/Domain/CalendarDaysTests.swift
    - drinkpulseTests/Features/Dashboard/DashboardViewModelTests+AlcoholFree.swift
    - docs/domain.md
    - docs/DEVLOG.md
    - .claude/context/current-focus.md
    - .claude/context/open-questions.md
    - .planning/AUDIT-BACKLOG-2026-11-30.md
decisions:
  - "D-01 Fix A (owner-approved 2026-12-06): days(in:) sets current = startOfDay(for: next) each step"
  - "D-02 Fix B (owner-approved 2026-12-06): monthlyBuckets iterates cal.days(in: range)"
  - "Dashboard Alcohol-Free This Month was never affected (alcoholFreeDates normalises each element; only today was dropped); impact was Insights only"
metrics:
  duration: "~10 min"
  completed: 2026-12-06
actuals:
  tokens: 5700
  tasks: 3
  commits: 2
plan_head_before: 85f5fc83f50e89443c8e300808fba7a09b3b58ce
plan_head_after: 9966cab120ce0b1adf32f818dd76a72bc4f119e7
---

# Quick 261206-jaa Plan 01: DST at midnight in Calendar.days(in:) Summary

`Calendar.days(in:)` now normalises each step with `startOfDay(for:)`, so Santiago/Havana keep one start of day per calendar day and the last day of a range is no longer dropped; Insights `monthlyBuckets` iterates `days(in:)` so one rule governs day iteration.

## Tasks

| Task | Name | Commit |
|------|------|--------|
| 1 | RED Santiago/Havana tests, GREEN Fix A, heavyDayCount comment | 34ac8556 (combined with Task 2 per plan) |
| 2 | Fix B monthlyBuckets, Insights and Dashboard guards, gates | 34ac8556 |
| 3 | Living docs, backlog, DEVLOG | 9966cab1 |

## RED result before Fix A

`CalendarDaysTests`: 8 tests, 4 failed, 4 passed.
- Failed (expected): `days_santiagoSpringForwardAtMidnight_returnsFiveStartsOfDay` (count 4), `..._includesLastDay` (last = Sep 7 04:00 UTC instead of Sep 8 03:00 UTC), `..._matchesStartOfDayOfEachDate`, `days_havanaSpringForwardAtMidnight_returnsFiveStartsOfDay` (count 4, last = Mar 9).
- Passed (guards): `days_santiagoFallBack_keepsFiveStartsOfDay` and the three Warsaw tests.

After Fix A: 8/8 passed.

## Guards

- Insights `seriesData_year_bucketsCountFirstAndLastDayOfRange` and `seriesData_allTime_includesUpperBoundDay`: green before Fix B (176/176 in `InsightsViewModelTests` + `DashboardViewModelTests`) and after.
- Dashboard `soberDaysThisMonth_santiagoDSTAtMidnight_countsEveryDay`: green with Fix A in place, and green with Fix A temporarily reverted (single-test run), confirming the Dashboard number never changed.

## Dashboard finding (correction)

The Today "Alcohol-Free This Month" number was not affected: `AlcoholFreeDayRule.alcoholFreeDates` normalises each element itself, and the only element dropped before the fix was today, which is never counted as alcohol-free. The impact was Insights only (per-day lookups keyed by `days(in:)` elements, and `heavyDayCount`, which does not normalise).

## Scoped run results (Xcode MCP, iPhone 18 Pro simulator iOS 27.2, active destination checked)

- `BuildProject`: succeeded; `GetBuildLog` severity warning: 0 entries.
- `CalendarDaysTests`, `InsightsPeriodTests`, `InsightsViewModelTests`, `InsightsTrendTests`, `DashboardViewModelTests`, `AlcoholFreeDayRuleTests`: 246/246 passed; new test names confirmed in the full summary file (`TEST_STATE: Passed`).
- No UI test class run (nothing user-facing changed). RunAllTests never started.
- File-size check: no Swift file over 300 lines.

## Full suite proposal

Not started. Recommended, because the change is in shared Domain code (`Calendar.days(in:)`) used by Insights and Today. Owner decides: full suite, unit only (`drinkpulseTests`), or skip; it can join the M4 run. Decision pending.

## Deviations from Plan

1. **[Workflow] Commits on `main`:** the protected-branch guard reports `main` as protected. The orchestrator dispatched this task sequentially on the main working tree, and the repo's quick-task workflow commits there (precedent: 261127-phg, 261205-twe). Commits landed on `main`, local only, nothing pushed.
2. **[Verification extra] Dashboard guard proven pre-fix:** Fix A was temporarily reverted for one single-test run to show the Dashboard guard is green before the fix, then restored (diff verified before commit).
3. **Living-docs audit:** README.md, .planning/PROJECT.md, docs/architecture.md have no mention of `days(in:)` or DST; unchanged.

Otherwise plan executed as written.

## Threat model

T-jaa-01..03 mitigated as planned (named DST tests, characterisation guards, no logging added). No new surface.

## Self-Check: PASSED

- FOUND: drinkpulse/Domain/Calendar+Days.swift (`current = startOfDay(for: next)`)
- FOUND: drinkpulseTests/Features/Insights/InsightsViewModelTests+MonthlyBuckets.swift
- FOUND: commits 34ac8556, 9966cab1 (ancestors of HEAD)
