---
phase: 13-ui-test-stabilization
plan: 04
subsystem: ui-tests
status: complete
tags: [xcuitest, locale, launch-arguments, uit-03]
requires: ["13-03"]
provides:
  - "Onboarding (5 files) and Insights (6 files) UI tests launch through XCUIApplication.dpMake() ((en) / en_US)"
  - "13-TRIAGE.md helper-migration rows for OnboardingFlowUITests, OnboardingWeeklySummaryUITests, OnboardingHealthStepUITests"
affects: ["13-05", "13-06", "13-07", "13-08", "13-09"]
tech-stack:
  added: []
  patterns:
    - "Scripted one-token sed migration over an explicit file list (no folder glob), reviewed with git diff --stat"
key-files:
  created: []
  modified:
    - drinkpulseUITests/Features/Onboarding/OnboardingAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/Onboarding/OnboardingDynamicTypeUITests.swift
    - drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift
    - drinkpulseUITests/Features/Onboarding/OnboardingHealthStepUITests.swift
    - drinkpulseUITests/Features/Onboarding/OnboardingWeeklySummaryUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsAlcoholFreePlaceholderUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsDynamicTypeUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsNavigationUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsScrubUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsTrendUITests.swift
    - drinkpulseUITests/Features/Insights/InsightsUITests.swift
    - .planning/phases/13-ui-test-stabilization/13-TRIAGE.md
decisions:
  - "No en_US side-effect fix was needed in the three onboarding classes: none of them asserts a unit, clock or week-start value (grep for unit, oz, ml, kg, lb, AM/PM, weekday names found nothing)"
  - "UIT-03 stays Pending in REQUIREMENTS.md: plans 13-05 to 13-10 and 13-15 still carry it (same rule as 13-03)"
metrics:
  duration: "4 min"
  completed: 2026-12-08
actuals:
  tokens: 2350
  tasks: 2
  commits: 2
plan_head_before: 8e701d7cdcaa6b3960fec426e8f27d1e0c11503f
plan_head_after: 633c6b23fa1a657d52c8b5b178ef052545c33e0a
requirements-completed: []
coverage:
  - deliverable: "Onboarding and Insights launch sites migrated to dpMake()"
    human_judgment: false
    verification:
      - kind: command
        ref: "bare-initializer count over the 11 files == 0; dpMake() count == 12"
        status: pass
      - kind: command
        ref: "MCP BuildProject buildForTesting + GetBuildLog severity warning (0 entries)"
        status: pass
  - deliverable: "Three onboarding classes green under en_US"
    human_judgment: false
    verification:
      - kind: command
        ref: "13-runs-gate.sh --class latest 13-04-OnboardingFlowUITests-class-r*.json"
        status: pass
      - kind: command
        ref: "13-runs-gate.sh --class --allow-known 13-TRIAGE.md latest 13-04-{OnboardingWeeklySummaryUITests,OnboardingHealthStepUITests}-class-r*.json"
        status: pass
---

# Phase 13 Plan 04: Onboarding and Insights helper migration Summary

All 12 remaining launch sites in 5 Onboarding and 6 Insights UI test files now build the app with `XCUIApplication.dpMake()`, so they run pinned to `(en)` / `en_US`. A one-token `sed` substitution did the change: exactly one changed line per site, no other edit. The three onboarding classes (flow, weekly summary, Health step) ran green on iPhone 18 Pro under en_US with no test change: none of them asserts a unit, clock or week-start value.

## Tasks

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 (tracer) | Migrate the group; OnboardingFlowUITests under en_US | a603e3d9 | 11 test files (12 lines) |
| 2 | Weekly summary and Health step class runs; ledger rows | 633c6b23 | 13-TRIAGE.md |

Tracer gate (end-of-phase, automated verify only): verify re-run passed, so expansion continued without a checkpoint.

## Checks

- No test file assigns `launchArguments =` (which would drop the locale pair) or sets `-AppleLanguages` / `-AppleLocale` itself.
- MCP `BuildProject` (`buildForTesting: true`) compiled the changed UI test files; `GetBuildLog` at severity warning returned 0 entries.
- Each run was preceded by `XcodeListRunDestinations` (active: iPhone 18 Pro, iOS 27.2). Summaries were read from the MCP bundle with `xcresulttool` (the temp bundle was finalized every time, so the DerivedData fallback was not needed).
- AGENTS.md file-size check: no Swift file over 300 lines.
- `git status --porcelain -- drinkpulseUITests .planning/phases/13-ui-test-stabilization` is empty after Task 2.

## Run evidence (iPhone 18 Pro, build/p13/summaries/)

| Class | Result | File |
|-------|--------|------|
| OnboardingFlowUITests | 7 passed | 13-04-OnboardingFlowUITests-class-r1.json |
| OnboardingWeeklySummaryUITests | 1 passed | 13-04-OnboardingWeeklySummaryUITests-class-r1.json |
| OnboardingHealthStepUITests | 1 passed | 13-04-OnboardingHealthStepUITests-class-r1.json |

The other 8 migrated files (Onboarding accessibility audit and Dynamic Type, six Insights classes) were not run in this plan; the plan runs only the three onboarding classes. They compiled with zero warnings.

## Deviations from Plan

None - plan executed exactly as written. The two Onboarding files listed under Task 2 needed no change because both classes passed.

## TDD Gate Compliance

Not applicable: `type: execute` plan, no `tdd="true"` task. The change is a test-target-only refactor whose proof is the class runs above.

## Known Stubs

None.

## Full-suite proposal (AGENTS.md)

Not recommended for this plan: 11 test-only files with a one-line change each, no product or Domain code, and every class the plan names ran green. The owner decides; record it at the phase checkpoint. A scoped run of the eight migrated classes not run here (Insights x6, Onboarding audit and Dynamic Type) is a cheaper option if wanted.

## Self-Check: PASSED

All 12 modified files exist; commits a603e3d9 and 633c6b23 are ancestors of HEAD; the three summary files exist in build/p13/summaries/.
