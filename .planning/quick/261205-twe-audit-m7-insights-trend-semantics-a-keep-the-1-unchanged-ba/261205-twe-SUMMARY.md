---
phase: quick-261205-twe
plan: 01
subsystem: insights
tags: [insights, trend, audit-m7, swiftui, unit-tests, ui-test]
requires: []
provides:
  - InsightsTrend (band decision for symbol and text)
  - InsightsViewModel+TrendWindows (same-elapsed-days comparison)
affects: [Insights hero card, docs/domain.md]
key-files:
  created:
    - drinkpulse/Features/Insights/InsightsTrend.swift
    - drinkpulse/Features/Insights/InsightsViewModel+TrendWindows.swift
    - drinkpulseTests/Features/Insights/InsightsTrendTests.swift
    - drinkpulseTests/Features/Insights/InsightsViewModelTests+Trend.swift
    - drinkpulseUITests/Features/Insights/InsightsTrendUITests.swift
  modified:
    - drinkpulse/Features/Insights/InsightsViewModel.swift
    - drinkpulse/Features/Insights/Components/InsightsHeroCard.swift
    - drinkpulse/Localizable.xcstrings
decisions:
  - "D-01 band kept at 1%, inclusive, shown as 0% with the equal symbol"
  - "D-02 empty compared previous total reads 'No drinks in previous <period>', plain Text, no symbol"
  - "D-03 running period compares same elapsed days, counted by days not by calendar date"
  - "DPPercent not reused (returns 0 for decreases, limit guard)"
status: complete
completed: 2026-12-05
commits: 3
plan_head_before: 2301c5f977e8450470c485da362363c81cacd24b
plan_head_after: 568bf5391c9c688b76a75610fc517f1bd3831a72
actuals:
  tokens: 30000
  tasks: 3
  commits: 3
---

# Quick 261205-twe: Insights trend semantics (audit M7) Summary

The Insights hero trend line now uses one band decision for icon and number, says "No drinks in previous <period>" when there is nothing to compare, and compares the running period with the same number of elapsed days of the previous one.

## Commits

- c2941b21 tracer: no-previous-drinks trend line end to end (D-02), with the UI test
- 073641e2 trend: 0% inside the band, same elapsed days for the running period (D-01, D-03)
- 568bf539 docs: Insights trend semantics, audit M7 closed (domain, architecture, README, DEVLOG, focus, open-questions, audit backlog, todo moved to completed/)

## Verification (Xcode MCP, iPhone 18 Pro simulator, iOS 27.2)

- `InsightsTrendUITests`: red before the change (no `insights.hero.trend` element), green after (1/1).
- `InsightsTrendTests` + `InsightsViewModelTests`: 114/114; final tree with the UI class: 115/115. New tests appear by name in the results; the three older trend tests pass unchanged.
- Build warnings: 0 (xcresult build results of the test build, `GetBuildLog` at warning severity empty).
- No Swift file over 300 lines; no `print` or `Logger` added; no diff in `drinkpulse/Domain`, `DPPercent.swift`, `UITestSeed*.swift`.
- Apple docs consulted via `DocumentationSearch`: HIG SF Symbols "Design variants", HIG Icons "Best practices" (no new API).

## Deviations from Plan

**1. [Process] Unit tests written after the implementation, not before.** Only the tracer UI test had a recorded red run. The band and window unit tests were written immediately after the code and pass; they were not run against the old code. Coverage of branches and boundaries matches the plan.

**2. [Process] Docs commit amended once.** A failed `git add` (pathspec of the already moved pending todo) left the first docs commit holding only the todo rename; it was amended locally (unpushed) to include all docs files.

Otherwise the plan ran as written. No auth gates.

## Known Stubs

None.

## Threat Flags

None.

## Full-suite proposal (owner decides; none started)

Not recommended now: Insights-only change (about three test classes), no shared Domain code. Natural checkpoint is the owner's M4 run after the batch.

## Open points

- Copy "No drinks in previous week" can read as false while the period is running (only the compared first days are empty); same for "vs previous week (<total>)". Proposal recorded in `.claude/context/open-questions.md`; not implemented.
- `.planning/graphs/` appeared as an untracked directory during the run; not created by this item.

## Self-Check: PASSED

Created files exist, commits c2941b21, 073641e2, 568bf539 are on main, nothing pushed.
