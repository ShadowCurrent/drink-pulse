---
phase: quick-261130-e6t
plan: 01
subsystem: testing
tags: [test-hygiene, file-size, swift-testing]
status: complete
requires: []
provides:
  - three oversize test files split into responsibility extensions
  - AGENTS.md file-size find command covering both test targets
key-files:
  created:
    - drinkpulseTests/Features/Insights/InsightsViewModelTests+SoberDays.swift
    - drinkpulseTests/Features/Dashboard/DashboardViewModelTests+PeriodWindows.swift
    - drinkpulseTests/Services/HealthServiceTests+ErrorPaths.swift
    - drinkpulseTests/Services/HealthServiceTests+Authorization.swift
  modified:
    - drinkpulseTests/Features/Insights/InsightsViewModelTests+Aggregates.swift
    - drinkpulseTests/Features/Dashboard/DashboardViewModelTests+Metrics.swift
    - drinkpulseTests/Services/HealthServiceTests.swift
    - AGENTS.md
    - docs/DEVLOG.md
    - .planning/todos/completed/2026-11-22-split-test-files-over-300-lines.md
decisions:
  - "Extensions of the existing suite structs, not new @Suite types (keeps test identifiers, avoids duplicated helpers)"
metrics:
  tasks: 3
  files: 10
commits: 3
plan_head_before: e2598e5400c567e1ca32f6a4f43878f0f90b2bc0
plan_head_after: 7d71b32b002167ba64c3812d9884d74b6abd44c2
actuals:
  tokens: 30000
  tasks: 3
  commits: 3
---

# Phase quick-261130-e6t Plan 01: Split three oversize test files Summary

Three test files split by responsibility into `+Name.swift` extensions with bodies moved verbatim; AGENTS.md file-size check now scans `drinkpulse`, `drinkpulseTests` and `drinkpulseUITests`.

Note: `plan_head_before` is the HEAD at execution start (e2598e54). Measured commits: 7032e152, 45327dcb, 7d71b32b.

## Commits

- 7032e152: split Insights Aggregates and Dashboard Metrics tests (Task 1)
- 45327dcb: split HealthServiceTests into error-path and authorization extensions (Task 2)
- 7d71b32b: AGENTS.md find command widened, todo closed, DEVLOG entry (Task 3)

## Re-baselining (HEAD moved since planning)

Plan baseline was 026ebc22. Re-measured at HEAD e2598e54 before cutting:
- `git diff 026ebc22 HEAD` over the three target files: empty. All plan line ranges were valid (MARK lines and closing braces confirmed before cutting).
- Sibling e6r added a NEW file `InsightsViewModelTests+GuidelineRowLabels.swift` (53 lines, 5 tests), not edits to Aggregates. So the Insights suite baseline is **80** tests (was 75). Dashboard 69 and HealthService 23 unchanged.
- The multiset diff was taken against HEAD (identical to 026ebc22 for these files).

## Line counts and per-suite test counts

| File | Before | After |
|------|--------|-------|
| InsightsViewModelTests+Aggregates.swift | 322 | 229 |
| InsightsViewModelTests+SoberDays.swift | new | 101 |
| DashboardViewModelTests+Metrics.swift | 293 | 206 |
| DashboardViewModelTests+PeriodWindows.swift | new | 95 |
| HealthServiceTests.swift | 302 | 228 |
| HealthServiceTests+ErrorPaths.swift | new | 46 |
| HealthServiceTests+Authorization.swift | new | 42 |

Xcode GetTestList counts (grep on TEST_IDENTIFIER): InsightsViewModelTests 80, DashboardViewModelTests 69, HealthServiceTests 23. Same as pre-split baselines.

## Verification evidence

- Sorted non-boilerplate line multiset diff vs HEAD: empty for all three splits (Health with the single `private func makeEvent` to `func makeEvent` mapping). Output: I-OK, M-OK, H-OK.
- BuildProject (buildForTesting true) on iPhone 18 Pro simulator: success; GetBuildLog severity warning: 0 entries.
- RunSomeTests (InsightsViewModelTests, DashboardViewModelTests, HealthServiceTests, scoped): 172 passed, 0 failed (80 + 69 + 23).
- Moved tests seen passed by name: drinkFreeDays_oneDrinkingDay, longestSoberStreak_endsYesterdayWithoutAlcoholToday, thirtyDayGrams_includesEventFromDay29, weeklyGrams_includesPrecedingSunday_whenWeekStartsSunday, write_swallowsSaveError_andLeavesUUIDNil, requestAuthorization_returnsGranted, defaultInit_buildsServiceFromFactoryStore.
- Widened find command (`find drinkpulse drinkpulseTests drinkpulseUITests ... | xargs wc -l | awk '$1 > 300'`) after the change: prints only the `total` line (34790). No file flagged. No other oversize file found.
- `git diff -- AGENTS.md` before commit: exactly one changed line (the find line, 260).
- No full suite, no UI tests (owner rule; nothing user-facing changed).

## Deviations from Plan

### Environment-directed changes

**1. [Orchestrator instruction] STATE.md not edited.** The plan's Task 3C (remove the pending-todo bullet from STATE.md) was skipped because the batch orchestrator owns STATE.md. **Needed STATE.md change:** remove line 172 of `.planning/STATE.md`:
`- [2026-11-22] [testing] Split test files over 300 lines — [todo file](.planning/todos/pending/2026-11-22-split-test-files-over-300-lines.md)`
(the todo now lives in `.planning/todos/completed/`).

**2. [Re-baselining] Insights test count 80 instead of 75** because of sibling e6r's new file (see above). Test code unchanged otherwise.

Otherwise the plan was executed as written. Todo closing note says Insights 80 (not 75) to match reality.

## Living-docs audit

grep for the three file names in README.md, .planning/PROJECT.md, docs/architecture.md, docs/domain.md: no matches, no edit needed. ROADMAP.md and current-focus.md not edited (quick test-hygiene item; ROADMAP and STATE are orchestrator-owned). DEVLOG appended.

## Known Stubs

None.

## Threat Flags

None.

## Self-Check: PASSED

Created files exist (4 new test files, SUMMARY); commits 7032e152, 45327dcb, 7d71b32b are ancestors of HEAD.
