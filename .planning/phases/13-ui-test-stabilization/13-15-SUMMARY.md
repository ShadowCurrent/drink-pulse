---
phase: 13-ui-test-stabilization
plan: 15
subsystem: testing
status: complete
tags: [xcuitest, d1, closeout, uit-01, uit-02, uit-03]
requires: ["13-14"]
provides:
  - "D1 sheet harness un-gated after 5/5 explicit-id runs per method"
  - "Closeout sweep: 14 classes green on their newest run"
  - "Existing conditional skips recorded; no skip added since ca0b1830"
affects: ["14"]
key-files:
  modified:
    - drinkpulseUITests/Features/Shell/SheetDismissTabSwitchUITests.swift
    - .planning/phases/13-ui-test-stabilization/13-TRIAGE.md
    - docs/architecture.md
    - .claude/context/open-questions.md
    - .claude/context/current-focus.md
metrics:
  completed: 2026-12-10
---

# 13-15 Summary — D1 decided, closeout sweep, phase docs

Executed inline in one session (owner request, token budget), not through the GSD executor.

| Item | Result |
|------|--------|
| D1 `test_sheetCancelThenTabSwitch_cycle_staysNavigable_recordsFrameDeltas()` | 5/5 Passed, explicit id only, no crash |
| D1 `test_sheetCancelThenTabSwitch_emptyStore_recordsFrameDeltas()` | 5/5 Passed, explicit id only, no crash |
| Guard | Removed: both calls, the private helper, the guard doc text (commit 17844adb); build without warnings |
| Closeout sweep | 14/14 classes green on their newest run (`13-runs-gate.sh --class latest`) |
| No-skip check | 0 added `XCTSkip` lines since ca0b1830; 0 `SkippedTests` nodes in the shared scheme |
| Conditional skips | 5 sites recorded in 13-TRIAGE.md, all environment-conditional |
| File size | No Swift file over 300 lines |
| Todos | 4 moved to `.planning/todos/completed/` with a resolution line |

## Red sweep runs

The sweep stopped twice for the owner:

- `SettingsAccessibilityAuditUITests` standard failed in class runs r1 and r2 on `dynamicType` `Strength Step`.
  The owner chose one open re-run (r2, same failure), then to finish the sweep first.
- `HistorySearchAccessibilityAuditUITests` standard (not the known AX5 method) failed in r1 on `dynamicType` for the
  no-results title and description. Recording: `build/p13/attach/13-15-HistorySearch-all/` (local).
- Owner: restart the simulator (no erase) and run both classes once more. History search r2 passed 2/2. Settings r3
  lost its runner connection on the first test (`Lost connection to testmanagerd`, no audit verdict). With the owner's
  approval, Settings r4 passed 3/3.

The code of both screens did not change since their green 13-14 runs earlier that day. Cause not proven; recorded in
open-questions ("Audit `dynamicType` false positives after long simulator sessions"). The known History search AX5
method passed in both runs of this sweep.

## Deviations

- The plan text lists six conditional skip sites; with the D1 guard removed there are five (the D1 row is kept as
  "removed").
- The destination was set with `XcodeSwitchRunDestination` before every run, instead of `XcodeListRunDestinations`
  (the switch returns the active destination, so a wrong one would show). Content size was read with
  `xcrun simctl ui booted content_size` after every run (`large` each time).
- The simulator restart used `xcrun simctl shutdown` and `boot` (named MCP gap: no Xcode MCP tool restarts a simulator).
- Several result bundles were read from the DerivedData `Logs/Test` copy, because the MCP temporary bundle had no
  `Info.plist` yet (13-01 protocol item for an unfinished bundle); the bundle name and timestamp match the run.
- Settings and History search have more than one sweep run; the gate reads the newest. All red runs stay in
  `build/p13/summaries/` and in 13-TRIAGE.md.
- The plan expected the Dashboard-flash open-question to stay open; it does, with an update. The four audit items in
  open-questions were updated or removed (History edit tests, plan 0049 flaky tests replaced by a new entry, plan 0047
  calendar item, plan 0046 element-less contrast).

## Apple sources (Xcode MCP `DocumentationSearch`)

- XCTest "Methods for Skipping Tests", `XCTSkipUnless(_:_:file:line:)`, `XCTSkipIf(_:_:file:line:)`, `XCTSkip`: a
  skip marks the test as skipped, not passed; used for the no-skip check and the conditional-skip table.
- No new API was used. The test target builds for iOS 27.0.

## Full suite (Task 3)

Proposed to the owner with the recommendation "full suite" (the launch-helper migration touched every UI test file;
the D1 harness now runs in the normal suite). Owner decision 2026-12-10: run the full suite in a new session that the
owner starts. Not started by the agent. Result: pending, to be appended here by that session.

**Result (2026-12-10 23:20 to 2026-12-11 01:03, owner-approved session):** one `RunAllTests` run through Xcode MCP on
the iPhone 18 Pro simulator (iOS 27.2), restarted before the run (no erase), content size `large`. Result `Passed`:
1573 tests by MCP count (1369 in the xcresult summary, which folds parameterized arguments), 1557 passed (1353),
0 failed, 16 skipped, 0 expected failures. The 16 skips are the `AccessibilityAuditUITests` methods, which run only with
`DP_RUN_A11Y_AUDIT=1` (D11-26). Duration 6146 s. No re-run. The `dynamicType` false positives did not occur.
Evidence: `build/p13/summaries/evidence/13-15-fullsuite.json` (local).

## Living docs audit

README.md, `.planning/PROJECT.md` and `docs/domain.md`: no change needed (test-only plan, no feature, scope or domain
change). Updated: `docs/architecture.md`, `.claude/context/current-focus.md`, `.claude/context/open-questions.md`,
`.planning/ROADMAP.md` (15/15), `.planning/STATE.md`, `docs/DEVLOG.md`, `13-14-SUMMARY.md` (full-suite decision).
