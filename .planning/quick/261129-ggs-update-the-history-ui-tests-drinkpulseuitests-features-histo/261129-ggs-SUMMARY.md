---
phase: quick-261129-ggs
plan: 01
status: complete
subsystem: History UI tests
tags: [xcuitest, history, accessibility-identifiers, adr-0015]
key-files:
  created:
    - drinkpulseUITests/Features/History/HistoryUITestElements.swift
  modified:
    - drinkpulseUITests/Features/History/HistoryAuditSystemControls.swift
    - drinkpulseUITests/Features/History/HistoryInteractionUITests.swift
    - drinkpulseUITests/Features/History/HistoryInteractionUITests+Helpers.swift
    - drinkpulseUITests/Features/History/HistoryInteractionUITests+DirectionalTransition.swift
    - drinkpulseUITests/Features/History/HistorySearchUITests.swift
    - drinkpulseUITests/Features/History/HistoryAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/History/HistorySearchAccessibilityAuditUITests.swift
    - drinkpulseUITests/Features/History/HistoryDaySectionsUITests.swift
    - drinkpulseUITests/Features/History/ReduceMotionHistoryUITests.swift
    - docs/DEVLOG.md
    - .claude/context/current-focus.md
    - .claude/context/open-questions.md
actuals:
  tasks: 3
  commits: 3
plan_head_before: 407d5f12b5fdb1197d444f69a53b7358ca056a56
plan_head_after: 2379571d8cb1762c5dac3acf08f4d927ad5fe211
completed: 2026-11-29
---

# Quick 261129-ggs: History UI tests for the UIKit header

History UI tests address the header only by identifier, the stale audit exemption is re-keyed, and three new tests guard the immediate List/Calendar swap, the results controller and the result-row push. Branch `feature/history-uikit-header`, 3 local commits, nothing pushed, full suite not run.

## Commits

- a940535 History UI tests: stable identifiers, search field exemption key
- 9177d58 History UI tests: immediate swap, results controller, result push
- 2379571 DEVLOG and context for the History UI test update

## HistoryUnitDisplayUITests triage: outcome C (not reproduced)

`test_unitSwitch_reRendersSubtitle` passed on the first single-method run (1/1) on the iPhone 18 Pro simulator, without any change. The failure seen by 261129-ggr ("US mode: EventRow should show 'fl oz'") did not reproduce, so no walk and no app code read was warranted (plan step 2: passes means treat as the documented full-suite timing flake, no change). Evidence is limited to that one passing run; the earlier failure's cause stays unknown. Recorded in DEVLOG and open-questions. No app or test file was changed for it, and neither verdict A nor B has evidence.

## Test runs (Xcode MCP, iPhone 18 Pro simulator, workspace of drinkpulse.xcodeproj)

| # | Scope | Result |
|---|-------|--------|
| 1 | `HistoryUnitDisplayUITests/test_unitSwitch_reRendersSubtitle` | 1/1 passed |
| 1a | same method, first attempt with an identifier lacking `()` | tool error "not found", nothing ran |
| 2 | the three new methods plus `HistorySearchAccessibilityAuditUITests/test_historySearch_active_standard_hasNoAuditIssues` | 4/4 passed |
| 3 | final: `HistoryInteractionUITests`, `HistorySearchUITests`, `HistoryAccessibilityAuditUITests`, `HistorySearchAccessibilityAuditUITests`, `ReduceMotionHistoryUITests`, `HistoryDaySectionsUITests/test_segmentPicker_isInNavigationBar` | 38/40 passed, 2 failed (both expected) |

Also: two `BuildProject` (buildForTesting) calls, `GetBuildLog` severity warning empty after each. `HistoryUnitDisplayUITests` was not in the final run (Task 1 changed no file). `HistoryHeaderStateTests` not run (no app change). `RunAllTests` never run. No neighbour classes run.

## Predicted versus observed

| Item | Predicted | Observed |
|------|-----------|----------|
| Five audit tests that failed `textClipped` on the search field (3 History idle variants, 2 search variants) | pass after re-keying | pass: `test_history_standard/dark/ax5`, `test_historySearch_active_standard` all green (the ax5 search variant fails only on the other, pre-existing finding) |
| New swap test | pass at 0.3 s | pass in runs 2 and 3, no timeout widening |
| New results-controller test (incl. `history.search.resultsHost`) | pass | pass; `resultsHost` resolves in the XCUI tree, no assertion dropped |
| New result-push test | pass | pass |
| `historyScopeButton` resolves scope buttons | possible adjustment needed | resolved as written (identifier-exclusion predicate on segmented controls), no adjustment |

## Tests that stay red (pre-existing, recorded, not fixed, not exempted)

- `HistoryAccessibilityAuditUITests/test_historyCalendar_standard_hasNoAuditIssues`: `dynamicType` on calendar row texts (2.0, std, Bottle, "1 drink · 2.0 std", "500 ml · 5.0% · 12:00"). Plans 0045 and 0047.
- `HistorySearchAccessibilityAuditUITests/test_historySearch_active_ax5_hasNoAuditIssues`: `contrast` on "Check the spelling or try a new search." Plan 0045 (search AX5 empty state).

## Deviations from plan

None in substance. Task 1 ended at step 2 by the plan's own rule. Procedure note: the first commit briefly carried the harness AI-attribution trailer; AGENTS.md forbids it, so it was amended away before anything else happened (local, unpushed). Apple docs: `DocumentationSearch` for `XCUIElementQuery` subscript and `matching` confirmed the string subscript matches identifier, title, label, value or placeholder, which is why only identifiers are used.

## Checks

- Build for testing: zero warnings. No UI test file over 300 lines (`HistorySearchUITests` 228, `HistoryInteractionUITests+DirectionalTransition` 139).
- Identifier gates from the plan: no `segmentedControls`, `searchFields.firstMatch`, stale-comment or stale-key lines outside the helper.
- Privacy: no logging, network, SDK, probe or app change.
- Living docs: README, PROJECT, architecture, domain unchanged (test-only change). DEVLOG appended, current-focus updated, open-questions gained one entry.
- Not run, for the owner: the owed full suite; neighbour classes (`UIKitTabShellUITests`, `ShellNavigationUITests`, `HealthWriteHooksUITests`, `EditDrinkPushUITests`) per the hard test-scope limit; `HistoryUnitDisplayUITests` in a multi-class context where it first failed.

## Known Stubs

None.

## Self-Check: PASSED

`HistoryUITestElements.swift` exists; commits a940535, 9177d58, 2379571 are ancestors of HEAD (`git rev-list` 407d5f1..HEAD = 3).
