---
created: 2026-11-19T10:44:31.502Z
title: Enable parallel testing for UI tests
area: testing
severity: minor
files:
  - drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme:44-66
  - drinkpulse/UITestSeed.swift:76
  - drinkpulseUITests/
---

## Problem

The full test suite takes ~25 min, and UI tests are most of that time. Every UI
test relaunches the app. That is correct and must stay: each relaunch gives a
fresh in-memory store under `-dp_uitest` (`UITestSeed.swift:76`), applies
per-test launch args, and keeps tests independent of order. But 158 tests run
serially, with ~2–4 s per launch.

Current scheme state: no parallelism anywhere. `drinkpulseTests` has an explicit
`parallelizable = "NO"`. `drinkpulseUITests` has no attribute, so it defaults to
NO. There is no test plan (`shouldAutocreateTestPlan = "YES"`).

Note: the many `timeout: 5` values are `waitForExistence` upper bounds, not
sleeps. Lowering them does not speed up green runs. It only adds flakiness.

## Solution

Enable XCTest parallel testing (simulator clones) for `drinkpulseUITests` only.
Keep unit tests serial: the gain there is small, and the existing NO may be
intentional.

- No test rewrite needed. Tests are already isolated.
- XCTest distributes work across clones per class, not per method. There are
  59 UI test files.
- Machine has 8 cores and 16 GB RAM. Cap at 2–3 clones. Expect ~1.8–2.5x on the
  UI portion.

Steps:
1. Measure a baseline: full UI suite wall time today.
2. Set `parallelizable` for `drinkpulseUITests` only and cap the worker count.
   Candidate flags are `-parallel-testing-worker-count` and
   `-maximum-concurrent-test-simulator-destinations`, or the equivalent test plan
   setting. Verify the flags in the local `man xcodebuild`: Apple
   DocumentationSearch did not return the XCTest parallel-clone page, only the
   Swift Testing in-process parallelization docs. The config must live in the
   project (scheme or test plan), not only as a CLI flag, because Xcode MCP
   `RunAllTests` / `RunSomeTests` use the scheme or test plan.
3. Run the full suite 2–3 times. Compare wall time and flakes.
4. Keep the change only if it stays green. Log it in DEVLOG.

Risks:
- Tight timeouts may flake under load: 8x `timeout: 2`, 5 negative
  `XCTAssertFalse(x.waitForExistence(...))` asserts, and `usleep` polling loops.
  Some timeouts may need raising.
- The longest class bounds wall time. Large classes (for example the
  accessibility audits) may need splitting.
- Hidden order or simulator-state dependencies may surface: notification and
  Health permissions, and the PL system locale.
- Logs and xcresult are split across clones, which makes debugging harder.

Related quick win (independent): 15x `if !x.waitForExistence(timeout: 3/5) { swipeUp() }`
and 5 negative asserts always wait the full timeout on the passing path
(~30–60 s total). Candidates are `ExportUITests.swift:52`,
`GuidelinePickerUITests.swift:89`, `ReminderSettingsUITests.swift:39`,
`EditDeleteConfirmationUITests.swift:139` and `EditVolumeIntegrityUITests.swift:42`.
Shortening a negative assert weakens the regression check, so do it carefully.

## Resolution (2026-12-05, audit M10, quick 261205-fjz, owner decision "config only, owner measures")

Done: `parallelizable = "YES"` for the `drinkpulseUITests` testable in the shared scheme; `drinkpulseTests` stays `NO`; no test plan. One class (`TodayLimitToleranceUITests`) ran on the iPhone 18 Pro simulator through Xcode MCP: 2 passed, and the run used "Clone 1 of iPhone 18 Pro", so `RunSomeTests` honours the scheme setting.

Sources: Apple DocumentationSearch has no page for XCTest simulator clones or the scheme `parallelizable` attribute (only Swift Testing in-process parallelism and the test plan option list, which has no parallel flag or worker count); the setting rests on `man xcodebuild` (Xcode 27.2, 27B52).

Worker cap: not expressible in the scheme or a test plan. Owner decision 2026-12-05: Xcode default clone count; keep parallel if the owner-approved full UI run passes, revert otherwise. No Xcode user default written.

Not done here (steps 1, 3 and 4 of the original list): baseline and full runs. Measurement pending: the orchestrator runs one full parallel UI run with the owner's approval. Revert rule: any test that passes serially but fails in parallel, or clones that fail to boot, means reverting the scheme line; no speed threshold. See DEVLOG "2026-12-05 11:34 — audit M10: parallel UI tests config".

## Outcome (2026-12-05, full parallel UI run, reverted)

The owner-approved full parallel UI run (Xcode MCP `RunSomeTests`, all 72 `drinkpulseUITests` classes, iPhone 18 Pro clones, Xcode default clone count): 250 tests, 220 passed, 12 failed, 18 skipped. Each failing test was re-run alone. Two passed alone but failed in parallel: `DeleteAllDataUITests` (lost connection to the app) and `ReminderSettingsUITests.test_reminderToggle_revealsAndHidesTimeRow`. By the owner rule ("nothing breaks") the `parallelizable = "YES"` scheme line was removed again; `drinkpulseUITests` is serial as before. The other failures also occur serially (see `.claude/context/open-questions.md`, "UI test failures seen in the M10 full UI run"). Retrying parallel needs those two parallel-only failures understood first.
