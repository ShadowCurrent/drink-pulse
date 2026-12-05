---
phase: quick-261205-9xc
plan: 01
subsystem: design system / percent display
tags: [percent-rule, dppercent, owner-decision, audit-s11, display-only]
requires: [261205-9xb]
provides:
  - DPPercent.limitPercent / limitText (guarded by RiskLevel.isOverLimit(pct:))
  - DPPercent.sharePercent / shareText (no guard)
key-files:
  created:
    - drinkpulse/DesignSystem/DPPercent.swift
    - drinkpulseTests/DesignSystem/DPPercentTests.swift
    - drinkpulseUITests/Features/Dashboard/DashboardPercentRuleUITests.swift
  modified:
    - drinkpulse/DesignSystem/LimitGaugeRow.swift
    - drinkpulse/DesignSystem/DPArcProgress.swift
    - drinkpulse/Features/Dashboard/Components/HeroGauge.swift
    - drinkpulse/Features/Dashboard/Components/ThisWeekCard.swift
    - drinkpulse/Features/Dashboard/Components/GuidelineAlertCard.swift
    - drinkpulse/Features/Insights/Components/HealthMetricsCard.swift
    - drinkpulseTests/DesignSystem/LimitGaugeRowTests.swift
    - docs/domain.md
    - docs/architecture.md
    - docs/DEVLOG.md
    - .claude/context/open-questions.md
    - .claude/context/current-focus.md
    - .planning/AUDIT-BACKLOG-2026-11-30.md
    - .planning/todos/completed/2026-11-22-decide-limit-percent-rounding-and-r13-wording.md (moved from pending)
decisions:
  - "Owner approved 2026-12-05 ('Start'): at the limit is symmetric ([1-tol, 1+tol] reads 100); no guard on the 50 % boundary; Alcohol-Free Days share has no guard; R13 wording unchanged"
  - "D-S11-6 at-limit band built from the shared predicate on the fraction and its mirror 2 - fraction; no tolerance literal in DPPercent"
  - "D-S11-7 non-finite or non-positive reads 0; Int(exactly:) with Int.max fallback; plain n% string, not a locale formatter"
status: complete
plan_head_before: 3828f1e3cb38906983a86f13f4a208615bae93d0
plan_head_after: 814d697d6989b5b2fd27ffdc78c554d8ed97dad2
commits: 4
actuals:
  tasks: 3
  commits: 4
---

# Phase quick-261205-9xc Plan 01: One percent helper Summary

`DPPercent` (nearest whole percent, ties to even, guarded by the shared `RiskLevel.isOverLimit(pct:)` rule) now drives every percent-of-limit text: the Today hero arc, gauge rows on Today and Insights (visible and spoken), This Week bar labels, the weekly alert and, without the guard, the Alcohol-Free Days share. The seeded 568 ml pint reads 114 % in the hero and the Today row and 23 % in the 7 Days row.

## Commits

- 92b16886 test: RED tests and compile-only skeleton (DPPercentTests, 4 new LimitGaugeRowTests, DashboardPercentRuleUITests)
- 7e164350 feat: DPPercent implementation, LimitGaugeRow visible and spoken percent
- c8dc0135 feat: hero arc, This Week labels, weekly alert, Alcohol-Free share on DPPercent; arc formatter deleted
- 814d697d docs: domain.md rule, architecture.md, open-questions (percent question and R13 closed), current-focus, S11 done, todo moved to completed, DEVLOG entry

## RED evidence (real failures, not build errors)

- UI: `DashboardPercentRuleUITests` Today row: "got '2.3 of 2.0 std, 113 percent'"; 7 Days row: "got '2.3 of 10.0 std, 22 percent'".
- Unit: `DPPercentTests` + `LimitGaugeRowTests` 29 of 56 failed on assertions (e.g. `limitPercent(0.29) -> 0, expected 29` against the skeleton; spoken value `"2.3 of 2.0 std, 113 percent"`, expected 114). The 3 existing spoken-value tests passed throughout. `gsd_run check tdd-red-evidence` does not parse xcresults; the failure text above is the evidence.

## Verification

- iPhone 18 Pro simulator (was already the active destination; device name read from the newest xcresult under DerivedData Logs/Test, osVersion 27.2).
- GREEN: DPPercentTests + LimitGaugeRowTests 56 passed; with ArcShapeTests + both UI tests 66 passed, 0 failed.
- Hero fallback NOT needed: the combined `today.hero` element exposes the arc percent via its value and the UI test asserts it equals the Today row (114).
- BuildProject (buildForTesting): zero warnings. No Swift file over 300 lines. All `<automated>` grep gates pass (Int(fraction * 100) 0, DPPercent in 6 other files, no tolerance literal, no print/Logger, no leftover percentText, Localizable.xcstrings no diff, Domain diff digest identical to preflight da39a3ee... i.e. empty).
- RunAllTests never started. Nothing pushed.

## Deviations from Plan

None in behaviour. Two small notes:
- The guard first returns 0 for non-finite or non-positive input (before the over/at-limit checks); without it NaN would read 100 and +infinity 101. Caught by the plan's own robustness tests, fixed in the same GREEN commit.
- `nonisolated` is on each static function rather than on the enum, so the plan's literal grep gate (`nonisolated static func` >= 4) holds.

## Flag for the owner (D-S11-6, discretionary)

"At the limit" is read as both sides, exactly [1 - tol, 1 + tol] reads 100 (matches your approval of 2026-12-05). To make the lower edge strict, change only the private `isAtLimit` in `DPPercent.swift`. Known accepted limit: 49.6 % reads 50 % in the safe tier.

## Notes for the orchestrator

- UI classes whose asserted percent or logic this item changes: `DashboardPercentRuleUITests` (new, passed). `DashboardUITests` and `InsightsUITests` only match the word "percent" in gauge-row values and assert no number, so they are not expected to change. No existing UI test asserts a percent string.
- Unit classes touched: DPPercentTests (new), LimitGaugeRowTests; ArcShapeTests re-run unchanged and passes.
- `.planning/STATE.md` Pending Todos bullet still links the old pending todo path (orchestrator owns STATE.md).
- Apple sources: `FloatingPointRoundingRule.toNearestOrEven`, `FloatingPoint.rounded(_:)`, `Int.init?(exactly:)` introduced iOS 8.0 (read from the developer.apple.com JSON `metadata.platforms`); recorded in the DEVLOG entry.

## Full-suite proposal (owner decides)

Recommended: unit-only `drinkpulseTests`. DPPercent is shared DesignSystem code used by five screens, and the same batch changed the Domain rule in 261205-9xb (`RiskLevel`). Choices: full suite, unit-only, or skip. Status: proposed, owner decision pending.

## Known Stubs

None.

## Self-Check: PASSED

DPPercent.swift, DPPercentTests.swift, DashboardPercentRuleUITests.swift present; commits 92b16886, 7e164350, c8dc0135, 814d697d on main; pending todo absent, completed todo present.
