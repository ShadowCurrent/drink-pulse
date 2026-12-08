---
phase: 13-ui-test-stabilization
plan: 05
subsystem: ui-tests
status: complete
tags: [xcuitest, locale, launch-arguments, uit-03]
requires: ["13-04"]
provides:
  - "Dashboard UI tests (10 files) launch through XCUIApplication.dpMake() ((en) / en_US)"
  - "13-TRIAGE.md helper-migration rows for DashboardUITests and DashboardPercentRuleUITests"
affects: ["13-06", "13-07", "13-08", "13-09"]
tech-stack:
  added: []
  patterns:
    - "Scripted one-token sed migration over an explicit file list (no folder glob), reviewed with git diff --stat"
key-files:
  created: []
  modified:
    - drinkpulseUITests/Features/Dashboard/DashboardAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/Dashboard/DashboardAlcoholFreeUITests.swift
    - drinkpulseUITests/Features/Dashboard/DashboardDynamicTypeUITests.swift
    - drinkpulseUITests/Features/Dashboard/DashboardOverLimitAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/Dashboard/DashboardPercentRuleUITests.swift
    - drinkpulseUITests/Features/Dashboard/DashboardTilePairHeightUITests.swift
    - drinkpulseUITests/Features/Dashboard/DashboardUITests.swift
    - drinkpulseUITests/Features/Dashboard/ReduceMotionDashboardUITests.swift
    - drinkpulseUITests/Features/Dashboard/TodayLimitToleranceUITests.swift
    - drinkpulseUITests/Features/Dashboard/TodayStatusUITests.swift
    - .planning/phases/13-ui-test-stabilization/13-TRIAGE.md
decisions:
  - "No en_US side-effect fix was needed in DashboardUITests or DashboardPercentRuleUITests: week rules (WHO daily limit, UK daily average), hero grams, tile counts and rounded percent text all held under en_US"
  - "UIT-03 stays Pending in REQUIREMENTS.md: plans 13-06 to 13-10 and 13-15 still carry it (same rule as 13-03 and 13-04)"
metrics:
  duration: "3 min"
  completed: 2026-12-08
actuals:
  tokens: 2060
  tasks: 2
  commits: 2
plan_head_before: 7718fefcf64484a072e13e5c5d115638b25dfeeb
plan_head_after: bd116434fdef612cc633724fb400bafecf0c4bfc
requirements-completed: []
coverage:
  - deliverable: "Dashboard launch sites migrated to dpMake()"
    human_judgment: false
    verification:
      - kind: command
        ref: "bare-initializer count over the 10 files == 0; dpMake() count == 10; git diff --stat 10 files, 10 insertions, 10 deletions"
        status: pass
      - kind: command
        ref: "MCP BuildProject buildForTesting + GetBuildLog severity warning (0 entries)"
        status: pass
  - deliverable: "Two Dashboard classes green under en_US"
    human_judgment: false
    verification:
      - kind: command
        ref: "13-runs-gate.sh --class --allow-known 13-TRIAGE.md latest 13-05-DashboardUITests-class-r*.json"
        status: pass
      - kind: command
        ref: "13-runs-gate.sh --class --allow-known 13-TRIAGE.md latest 13-05-DashboardPercentRuleUITests-class-r*.json"
        status: pass
---

# Phase 13 Plan 05: Dashboard helper migration Summary

All 10 launch sites in the Dashboard UI test folder now build the app with `XCUIApplication.dpMake()`, so they run pinned to `(en)` / `en_US`. A one-token `sed` substitution over the explicit file list made the change: one changed line per file, no other edit. `DashboardUITests` (8 tests) and `DashboardPercentRuleUITests` (2 tests) ran green on iPhone 18 Pro under en_US with no test change.

## Tasks

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 (tracer) | Migrate the Dashboard folder; DashboardUITests under en_US | 809b2f14 | 10 test files (10 lines) |
| 2 | DashboardPercentRuleUITests run; ledger rows | bd116434 | 13-TRIAGE.md |

Tracer gate (end-of-phase, automated verify only): the verify passed, so expansion continued without a checkpoint.

## Checks

- No file in the 10 assigns `launchArguments =` or sets `-AppleLanguages` / `-AppleLocale` itself (grep before the edit found none).
- `ReduceMotionDashboardUITests` keeps its two conditional `XCTSkipIf` calls; only its launch line changed.
- MCP `BuildProject` (`buildForTesting: true`) recompiled the UI test target (log shows `Compiling DashboardUITests.swift`); `GetBuildLog` at severity warning returned 0 entries.
- Each run was preceded by `XcodeListRunDestinations` (active: iPhone 18 Pro, iOS 27.2). Both saved summaries name iPhone 18 Pro.
- Evidence hygiene: no non-series `13-05-*.json` file in the top summaries folder.
- AGENTS.md file-size check: no Swift file over 300 lines.
- `git status --porcelain -- drinkpulseUITests .planning/phases/13-ui-test-stabilization` is empty after Task 2.

## Run evidence (iPhone 18 Pro, build/p13/summaries/)

| Class | Result | File |
|-------|--------|------|
| DashboardUITests | 8 passed | 13-05-DashboardUITests-class-r1.json |
| DashboardPercentRuleUITests | 2 passed | 13-05-DashboardPercentRuleUITests-class-r1.json |

The MCP temp bundle of the DashboardUITests run had no `Info.plist` when read, so its summary was read from the same-named finalized bundle under DerivedData `Logs/Test` (the 13-01 fallback). The PercentRule run's temp bundle was finalized and read directly.

The other 8 migrated files (accessibility audits, alcohol-free, Dynamic Type, tile pair height, Reduce Motion, limit tolerance, Today status) were not run in this plan; the plan runs only the two classes above. They compiled with zero warnings.

## Deviations from Plan

None - plan executed exactly as written. `DashboardPercentRuleUITests.swift`, listed under Task 2, needed no change because the class passed.

## TDD Gate Compliance

Not applicable: `type: execute` plan, no `tdd="true"` task. The change is a test-target-only refactor whose proof is the class runs above.

## Known Stubs

None.

## Full-suite proposal (AGENTS.md)

Not recommended for this plan: 10 test-only files with a one-line change each, no product or Domain code, and both classes the plan names ran green. The owner decides; record it at the phase checkpoint. A scoped run of the eight migrated Dashboard classes not run here is a cheaper option if wanted.

## Self-Check: PASSED

All 11 modified files exist; commits 809b2f14 and bd116434 are ancestors of HEAD; both summary files exist in build/p13/summaries/.
