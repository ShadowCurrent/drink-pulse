---
phase: quick-261205-9xb
plan: 01
subsystem: domain / risk classification
tags: [risk-level, limit-tolerance, calculation-rule, owner-decision]
requires: []
provides:
  - RiskLevel.limitTolerance (0.0005)
  - RiskLevel.isOverLimit(pct:) (single definition of the upper threshold)
  - LimitGaugeRow.isOverLimit(consumed:limit:)
affects: [261205-9xc (reuses RiskLevel.isOverLimit(pct:), edits LimitGaugeRow.swift and docs/domain.md)]
key-files:
  created:
    - drinkpulseTests/Domain/RiskLevelLimitToleranceTests.swift
    - drinkpulseUITests/Features/Dashboard/TodayLimitToleranceUITests.swift
  modified:
    - drinkpulse/Domain/RiskLevel.swift
    - drinkpulse/DesignSystem/LimitGaugeRow.swift
    - drinkpulse/Features/Shell/LogFeedback.swift
    - drinkpulse/UITestSeed.swift
    - drinkpulse/UITestSeed+Fixtures.swift
    - drinkpulseTests/Domain/RiskLevelTests.swift
    - drinkpulseTests/Features/Dashboard/DashboardViewModelTests+PctAndRisk.swift
    - drinkpulseTests/DesignSystem/LimitGaugeRowTests.swift
    - drinkpulseTests/Features/Shell/LogFeedbackTests.swift
    - docs/domain.md
    - AGENTS.md
    - docs/DEVLOG.md
decisions:
  - "Epsilon 0.0005, relative, upper threshold only; 0.5 threshold unchanged (owner, 2026-12-05)"
  - "Compromises WHO M weekly +1 ml and CA M weekly +1 ml pinned caution; CA 2 x 43 ml spirit pinned exceeded (owner-approved)"
status: complete
plan_head_before: 37c038e6
plan_head_after: 88b2dd53
commits: 4
actuals:
  tasks: 3
  commits: 4
---

# Phase quick-261205-9xb Plan 01: Limit tolerance Summary

One shared upper-limit rule, `RiskLevel.isOverLimit(pct:)` with a relative tolerance of 0.0005, now drives `RiskLevel.from(pct:)`, the `LimitGaugeRow` over-limit line and the `LogFeedback` warning haptic; one nominal US/CA drink at a one-drink limit reads "Close to Limit" while real overages stay "Over Limit".

Owner approval (2026-12-05, "Start"): 34-case table as written, epsilon 0.0005, both +1 ml compromises, CA 43 ml exception; owner also replayed their own export (11,284 states, no surprise). Recorded in the DEVLOG.

## Commits

- c86df9c3 test: 34-case table (RED: 15 of 34 level cases failed, rows 1-13, 29, 31)
- ae6cc28f feat: RiskLevel rule, boundary tests, view-model end-to-end tests, docs/domain.md corrected
- 41d8c35b feat: LimitGaugeRow and LogFeedback routed through the rule (3 new haptic tests failed first)
- 88b2dd53 test: real-screen UI test + seed datasets, AGENTS.md correction, DEVLOG entry

## Verification

- iPhone 18 Pro simulator (destination switched from the physical iPhone before any run).
- `RiskLevelTests` + `RiskLevelLimitToleranceTests` + `DashboardViewModelTests`: 194 passed, 0 failed (xcresult device: iPhone 18 Pro).
- `LimitGaugeRowTests` + `LogFeedbackTests`: 24 passed, 0 failed.
- `TodayLimitToleranceUITests`: 2 passed (its xcresult bundle was missing on disk afterwards; active destination confirmed iPhone 18 Pro just before the run).
- Coverage `Domain/RiskLevel.swift`: 100% (8/8), from the xcresult.
- BuildProject (buildForTesting): zero warnings. No Swift file over 300 lines. Raw over-limit comparison sweep outside RiskLevel.swift: 0.
- All `<automated>` grep gates pass (isOverLimit 2 in RiskLevel.swift, limitTolerance 2, old `pct <= 1` 0, `pct < 0.5` 1, stale exact-value claims 0 in domain.md and AGENTS.md, `usatlimit` 1, DEVLOG heading 1).
- RunAllTests never started. Nothing pushed.

## Deviations from Plan

None - plan executed exactly as written. (RiskLevel.isOverLimit test over table rows was added in the GREEN commit rather than the RED commit, because it references the not-yet-existing symbol and would have turned the behavioural RED into a build failure.)

## Notes for the orchestrator

- UI test classes whose logic this item changed (run them with the end-of-batch suite if the owner wants broader UI coverage): `TodayLimitToleranceUITests` (new, passed), `TodayStatusUITests` (hero status, weekly alert).
- Unit classes touched: RiskLevelTests, RiskLevelLimitToleranceTests, DashboardViewModelTests, LimitGaugeRowTests, LogFeedbackTests. The orchestrator's end-of-batch full `drinkpulseTests` unit run covers all of them.
- Pre-existing, left alone: docs/domain.md Risk level section still names colours and `RiskLevel+Color.swift` (code uses `RiskLevel+Tone.swift` / `tone`); reported in the DEVLOG open items.
- Sibling 9xc: keep `RiskLevel.isOverLimit(pct:)` name and signature; `LimitGaugeRow.swift` percent text and `docs/domain.md` display rule untouched by this item.

## Full-suite proposal (owner decides)

Recommended: this changes a shared Domain rule with 6 affected test classes (RiskLevelTests, RiskLevelLimitToleranceTests, DashboardViewModelTests, LimitGaugeRowTests, LogFeedbackTests, TodayLimitToleranceUITests). Choices: full suite, unit-only `drinkpulseTests`, or skip. Status: proposed, owner decision pending (the orchestrator plans one unit-suite run at batch end).

## Known Stubs

None.

## Self-Check: PASSED

Files and commits verified present (c86df9c3, ae6cc28f, 41d8c35b, 88b2dd53 on main).
