---
phase: quick-261205-fjz
plan: 01
status: complete
commits: 2
plan_head_before: d6b4fc29
plan_head_after: 65f62803
completed: 2026-12-05
requirements: []
key-files:
  modified:
    - drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme
    - docs/DEVLOG.md
    - .planning/AUDIT-BACKLOG-2026-11-30.md
    - .claude/context/current-focus.md
    - .claude/context/open-questions.md
  moved:
    - .planning/todos/pending/2026-11-19-enable-parallel-testing-for-ui-tests.md -> .planning/todos/completed/
---

# Quick 261205-fjz (audit M10): parallel UI tests config Summary

`parallelizable = "YES"` for `drinkpulseUITests` in the shared scheme; unit target stays serial; no test plan, no Swift or project-file change. Owner measurement (the orchestrator's full parallel UI run) is pending.

## Owner decision (read first)

Worker cap: owner decision 2026-12-05: Xcode default clone count; keep parallel if the owner-approved full UI run passes, revert otherwise. No cap exists anywhere. The scheme and a test plan cannot hold a worker cap (Apple docs list none; `man xcodebuild` has the cap only as CLI flags). No Xcode user default was written, no test plan added. Revert rule: owner criterion is only "nothing breaks": every test that passes serially also passes in parallel, and clones boot (audit L3 known flaky classes not counted as new). The 1.3x speed criterion was dropped. Revert = git revert of commit 9b7a8e28.

## Commits

- 9b7a8e28 `chore(tests): enable parallel UI tests in the drinkpulse scheme, owner measurement pending [quick 261205-fjz]` (scheme + DEVLOG entry "2026-12-05 11:34 — audit M10")
- 65f62803 `docs: audit M10 config done, parallel UI full run pending, todo closed [quick 261205-fjz]` (todo moved to completed with Resolution, AUDIT-BACKLOG M10 row and bullet, current-focus, open-questions)

Nothing pushed. No attribution lines.

## Sources

- Xcode MCP DocumentationSearch (2 queries): `Testing/Parallelization` (Swift Testing in-process only), `Xcode/organizing-tests-to-improve-feedback` (test plan options: no parallel flag, no worker count), `Xcode/running-tests-and-interpreting-results`. No page covers XCTest simulator clones or the scheme `parallelizable` attribute.
- `man xcodebuild`, Xcode 27.2 (27B52): `-parallel-testing-enabled`, `-parallel-testing-worker-count`, `-maximum-parallel-testing-workers`, `-parallelize-tests-among-destinations`; `-maximum-concurrent-test-simulator-destinations` only limits simulator destinations, not clones.
- Local observation (not documentation): user defaults `IDEMaxParallelTestingSimulators` / `IDEMaxParallelTestingWorkersMac` exist; both unset here, not written.

## Build and test results

- `BuildProject` (iPhone 18 Pro simulator, iOS 27.2, already the active destination): succeeded; `GetBuildLog` warning severity: 0 entries. No clean action in Xcode MCP (M2 precedent).
- `RunSomeTests` one class `TodayLimitToleranceUITests`: 2 passed, 0 failed. xcresult: `~/Library/Developer/Xcode/DerivedData/drinkpulse-gfnlqrdtxgswbyguxchmqpggiaoy/Logs/Test/Test-drinkpulse-2026.12.05_11-31-22-+0100.xcresult` (the tool's temp copy path did not exist when read). Summary device name: "iPhone 18 Pro".
- Clone evidence: the run console log says "Downloading profiles from Clone 1 of iPhone 18 Pro", and `xcrun simctl --set ~/Library/Developer/XCTestDevices list devices` lists "Clone 1 of iPhone 18 Pro" (Booted, created at 11:33 during this run). So `RunSomeTests` honours the scheme setting. The booted clone is left in place (the orchestrator's full run will reuse or recreate clones).
- Xcode MCP reloaded the edited scheme (`XcodeListSchemes` still lists `drinkpulse`; the run used the new setting) and did not rewrite it (diff unchanged after build and test).
- RunAllTests never started; no baseline or full-suite measurement; no `defaults write`.

## Deviations from plan

1. **Diff shape:** plan gate expected `git diff --numstat` of `1:0`. The plan's own edit (split `skipped = "NO">` into two lines) gives `2:1`: one attribute added, one line modified by moving the closing bracket. Gate intent (one attribute, unit testable still NO) holds; XPath check: UI YES, unit NO, xmllint OK.
2. **Worker cap options A/B/C replaced** by the coordinator's owner decision (see above) in DEVLOG, todo Resolution, open-questions and this SUMMARY. The old options were never committed.
3. **Revert rule changed** to owner criterion (no speed threshold), and the measurement proposal now names the orchestrator's single full parallel UI run instead of a baseline plus 2-3 runs.
4. **STATE.md not edited** (orchestrator override). The Task 3 verify grep for the todo name in STATE.md therefore still counts 1; expected.

## STATE.md edits for orchestrator

Remove this Pending Todos bullet (line 159 at execution time):

`- [2026-11-19] [testing] Enable parallel testing for UI tests — [todo file](.planning/todos/pending/2026-11-19-enable-parallel-testing-for-ui-tests.md) — Needs Enable XCTest parallel testing (simulator clones) for `drinkpulseUITests` only.`

## Full-suite proposal

Recommended: the owner-approved full parallel UI run (`xcodebuild test ... -only-testing:drinkpulseUITests -resultBundlePath <path>`, scheme setting only, no worker flag), because the change affects how every UI test runs (all 59 UI files). If any previously serial-green test fails, compare against the serial result before reverting; after the run decide keep or revert and note it in the DEVLOG. Optionally also a unit-only or full suite for M4 (owner decides). No full suite was started by the agent.

## Living docs

README.md has no parallelism text (grep count 0); AGENTS.md neither; both unchanged. architecture.md, domain.md, PROJECT.md not affected (tooling only). No Swift file or `project.pbxproj` changed. File-size check not applicable (no Swift change).

## Known Stubs

None.

## Self-Check: PASSED

Commits 9b7a8e28 and 65f62803 exist on main; todo exists only under completed/; scheme gate (UI YES, unit NO) verified.

## Outcome after the full parallel UI run (orchestrator, 2026-12-05)

Full parallel UI run (all 72 classes, Xcode MCP RunSomeTests, iPhone 18 Pro clones): 250 tests, 220 passed, 12 failed, 18 skipped. Each failure re-run alone: `DeleteAllDataUITests` and `ReminderSettingsUITests.test_reminderToggle_revealsAndHidesTimeRow` pass alone, so they fail only in parallel. By the owner rule the scheme line was removed again in 6b371c63 (scheme hunk only; DEVLOG kept). Serial failures are logged in `.claude/context/open-questions.md`. STATE.md pending-todo bullet removed by the orchestrator.
