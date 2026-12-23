---
phase: 15-store-recovery-restore-and-surfacing
plan: 04
subsystem: ui
tags: [swiftui, navigation, recovery, healthkit, dashboard, accessibility]

requires:
  - phase: 15-store-recovery-restore-and-surfacing
    provides: RecoveredDataModel, RecoveredDataView, RecoveredDataRoute, the launch argument -dp_uitest_recovery (15-03); Today without a profile (15-02)
provides:
  - Recovered Data card, the first card on Today while an unhandled copy exists
  - RecoveredDataListView, the list of several copies, which closes itself
  - Apple Health question after a restore (RecoveredHealthState, addToHealth, declineHealth)
  - NavigationCard that pushes a navigation value
  - Launch argument -dp_uitest_recovery_health_failure
affects: [15-05, 15.1]

actuals:
  tokens: 20455
  tasks: 3
  commits: 6

plan_head_before: 1ca56c959079109f5bf9ec2b5c13d4d7eac4c2d0
plan_head_after: bcac8313214682e976cba94b3d6908ac072841dd

tech-stack:
  added: []
  patterns:
    - "A card that can disappear pushes a value; the navigationDestination stands on the scroll view, outside the card"
    - "A list closes itself only when it is on the screen and no detail screen is open"
    - "A question about Apple Health holds uuids only; the write reads the drinks again, one at a time"

key-files:
  created:
    - drinkpulse/Features/Recovery/RecoveredDataCard.swift
    - drinkpulse/Features/Recovery/RecoveredDataListView.swift
    - drinkpulse/Features/Recovery/RecoveredDataModel+Health.swift
    - drinkpulse/Features/Recovery/RecoveredCopyState+Previews.swift
    - drinkpulse/Features/Recovery/Components/RecoveredHealthSection.swift
    - drinkpulseTests/Features/Recovery/RecoveredDataModelTests+Health.swift
    - drinkpulseUITests/Features/Recovery/RecoveryUITestCase.swift
    - drinkpulseUITests/Features/Recovery/RecoveredCardUITests.swift
    - drinkpulseUITests/Features/Recovery/RecoveredCardUITests+Audit.swift
    - drinkpulseUITests/Features/Recovery/RecoveredHealthUITests.swift
  modified:
    - drinkpulse/DesignSystem/NavigationCard.swift
    - drinkpulse/Features/Dashboard/DashboardView.swift
    - drinkpulse/Features/Recovery/RecoveredDataModel.swift
    - drinkpulse/Features/Recovery/RecoveredDataModel+Actions.swift
    - drinkpulse/Features/Recovery/RecoveredDataModel+Files.swift
    - drinkpulse/Features/Recovery/RecoveredDataView.swift
    - drinkpulse/Services/UITestHealthStore.swift
    - drinkpulse/UITestSeed+Recovery.swift
    - docs/architecture.md
    - README.md

key-decisions:
  - "The value-based link keeps the pushed screen when its card disappears, so navigationDestination(item:) was not needed"
  - "The list of copies closes only when no copy screen is open, so a cancelled swipe back keeps the last summary"
  - "A started Health write goes on when the screen closes, and the next screen shows its end; leaving without an answer is a no"
  - "Restored drinks are written to Apple Health one at a time, so a drink deleted during the write is skipped"

requirements-completed: [REC-07, REC-09]

coverage:
  - id: D1
    description: "Card on Today for unhandled copies, which opens the copy or the list and goes away when all are handled"
    requirement: "REC-07"
    verification:
      - kind: automated_ui
        ref: "RecoveredCardUITests (5 flow tests)"
        status: pass
      - kind: unit
        ref: "RecoveredDataTextTests"
        status: pass
    human_judgment: false
  - id: D2
    description: "After a restore, only the added drinks with alcohol go to Apple Health, once each, and only after a tap"
    requirement: "REC-09"
    verification:
      - kind: unit
        ref: "RecoveredDataModelTests+Health (13 tests)"
        status: pass
      - kind: automated_ui
        ref: "RecoveredHealthUITests (4 tests)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The hero stays the focal point of Today with the card, in Light and Dark"
    verification: []
    human_judgment: true
    rationale: "The plan asks the owner to look at Today"

duration: 47min
completed: 2026-12-23
status: complete
---

# Phase 15 Plan 04: Recovered Data on Today Summary

**A Recovered Data card on Today opens a copy, or a list of several, and a restore ends with one question about Apple Health that writes nothing before a tap.**

## Performance

- **Duration:** 47 min (2026-12-23T06:00:59Z to 06:47Z), without this close-out
- **Tasks:** 3 of 3
- **Files changed:** 32 (1190 insertions, 86 deletions), without the bookkeeping commits
- **Estimate and actual:** 70 000 tokens estimated, 20 455 in the realized diff (characters / 4)

## Task Commits

1. **Task 1, card and list:** `f72b867b` (test), `e206fe56` (test), `b6bae987` (feat)
2. **Task 2, Apple Health question:** `d3d45b25` (test), `150abee7` (feat)
3. **Task 3, audit and docs:** `bcac8313` (docs, with the audit tests)

## Red-Phase Evidence

Assessed by hand from the xcresult files (decision of 12-01).

| Task | Run | Result |
|------|-----|--------|
| 1 | `t1red`, 19 tests | 4 failed on assertions: the card text and three UI tests ("Today shows the card"). `test_today_noCard_forHandledAndEmptyCopies` passed, it tests that nothing shows. The others are older tests |
| 1, cancelled swipe | `t1swipe_red`, 1 test | Failed: "recovered.added should be on the screen" |
| 2, first try | - | Did not compile (a `try` inside `#expect` in the new test). Not counted as red |
| 2 | `t2red`, 54 tests | 16 failed on assertions: all 13 new unit tests and 3 of 4 UI tests. `test_restore_withoutHealthWriting_asksNothing` passed, it tests that nothing shows. No crash |

- **No separate red run:** the three extra cases that I added to Task 2 (delete before the write, delete during it, leaving during it) failed
  only because nothing was implemented. I did not see them fail against a simpler implementation.
- The audit tests were seen red with findings (`t3audit1`). None of these findings needed a change in the app.

## Verification Results

All runs: iPhone 18 Pro simulator, iOS 27.3. Bundles are in `/private/tmp/claude-501/s/028659703057/scratchpad/xcr/`, a temporary folder.

| Check | Bundle | Result |
|-------|--------|--------|
| Task 1 gate (`RecoveredDataTextTests`, `RecoveredCardUITests`), also the tracer re-run | `t1gate.xcresult` | Exit 0: 15 unit and 5 UI tests passed |
| `YourDrinksUITests` | `t1yourdrinks.xcresult` | Exit 0: 9 of 9 |
| Task 2 gate (`RecoveredDataModelTests`, `RecoveredHealthUITests`) | `t2gate.xcresult` | Exit 0: 50 unit and 4 UI tests passed |
| `RecoveredDataUITests`, because the view and the model changed | `t2dataui.xcresult` | Exit 0: 13 tests, 11 passed, 2 strict expected failures from 15-03 |
| Audit tests, first run | `t3audit1.xcresult` | **Exit 65**: 2 of 3 failed (Light and Dark), AX5 passed. Findings below |
| **Final `RecoveredCardUITests`** with the audits | `t3card.xcresult` | Exit 0: 8 tests, 6 passed, 2 strict expected failures |
| `DashboardUITests` | `t3dash.xcresult` | Exit 0: 8 of 8 |
| **Task 3 gate line** | - | **The `grep warning:` part returns 1.** The only match is the known toolchain line "appintentsmetadataprocessor ... warning: Metadata extraction skipped". The build itself: exit 0. Swift files over 300 lines: 0 |

`RecoveredHealthUITests` and `RecoveredCardUITests` ran together with a unit class, as in the gate lines of the plan, never with another UI class.

**Coverage:** `RecoveredDataModel+Health` 83/83 and `+Actions` 180/180, both 100 %, `RecoveredDataModel` 95.2 %, `+Files` 98.6 % (`t2gate`).
No Domain file changed. Overall project coverage was not measured, because that needs the full suite.

**Acceptance criteria**

| Criterion | Result |
|-----------|--------|
| `RecoveredDataCard` in `DashboardView.swift` | 1 |
| Previews of Today with one copy, several, an unreadable copy, AX5 and Dark | Rendered without errors and looked at |
| `YourDrinksUITests` in its own run | Passes |
| All tests of the behavior list of Task 2 | Exist and pass |
| `HealthService.swift` not changed by this plan | `git log --grep='(15-04)'` prints nothing |
| The model holds only uuids for the offer | Yes, `RecoveredHealthState` |
| Six contrast ratios | Below |
| `RecoveredDataCard` in `docs/architecture.md` | 2 |
| `RecoveredCardUITests` with the audit, `DashboardUITests` | Pass |

**Must-have truths:** each has a passing test, with these exceptions. "Also after a restart" follows from the design (the card reads the handled
date from disk at launch) and has only the test of a copy that was already handled at launch. "Adding to Apple Health…" is too short-lived for a
UI test: the state is unit tested, and I looked at the row in previews. The two backstop truths rest on the AX5 audit, the AX5 previews (with
12,345 drinks) and nine AX5 screenshots of Today, which reach the last card. No text of the new views was cut. The date line under the title
of Today is cut by the system bar at AX5, also without the card.

### Contrast of the bordered buttons

Label against fill, from the pixels. The plan names rendered previews. The preview images are scaled down, which changes the label pixels a
little, so the values come from full-size simulator screenshots. The fills are the same in both.

| Button | Light | Dark |
|--------|-------|------|
| Set Up Profile | 4.28:1 (`#2F6CC2` on `#E9E9EB`) | 2.95:1 (`#3F86E8` on `#3B3E46`) |
| Try Again | 3.64:1 (`#2F6CC2` on `#D4D8E1`) | 3.95:1 (`#3F86E8` on `#272A33`) |
| Dismiss Recovered Data | 3.64:1 (`#2F6CC2` on `#D4D8E1`) | 3.95:1 (`#3F86E8` on `#272A33`) |

All six are below 4.5:1. The plan asks for a question to the owner about the Light values. The owner has answered it already: this is a todo and not
work of this phase. The values are in `.planning/todos/pending/2026-12-23-raise-accent-colored-button-labels-to-the-4-5-1-contrast-tar.md`.
Nothing was changed.

### Accessibility audit

All audit types ran on Today with the card, on the list and on the summary with the Health question, in Light, Dark and at AX5. The list has no
finding. No finding was a defect of the new views, by the reasons below. Every record is listed here:

| Finding | Treatment |
|---------|-----------|
| Dark, `contrast`: card title "Recovered Data", "Add to Apple Health", "Not Now" | Exempted by label, only in Dark: known accent limitation of 15-UI-SPEC |
| Dark, `contrast` without an element, on the summary | Exempted only in Dark and only on this screen, the same rule as in 15-03. The element is not known, so the cause is an assumption |
| Standard size, Light and Dark, `dynamicType`: the question, its two buttons, the export footer | Strict expected failure, as in 15-03, owner decides. The texts do scale (AX5 preview), and AX5 has no finding. Likely they leave the viewport during the audit |
| `contrast` on "This Week" under the tab bar | Existing rule D11-29 |

### Checks by hand on the simulator

- **Order:** in the element tree of Today the card comes before the hero. It is a button with one label: "Recovered Data, 6 drinks from an
  earlier copy of your data. Review and restore them."
- **AX5:** Today scrolls from the card to the last tile, with nothing hidden for good behind the tab bar.
- **Reduce Motion:** checked on screen recordings. The change from preview to summary took 44 changed frames without the setting and 3 with it.
  Not Now took 27 and 1.
- **No jump:** the hero stands at 186.0 pt both without recovery and with a handled copy, so an absent card leaves no gap.

## Prohibitions

| Prohibition | How it is held |
|-------------|----------------|
| No alert, sheet or screen about recovered data without a tap | A card in the content. UI test: no alert and no sheet at launch |
| No write to Apple Health and no permission sheet without a tap | The offer needs an existing permission. Tests: no request and no write after a restore, after Not Now and after leaving |

## Deviations from Plan

### Changed with the owner

1. Executed by a gsd-executor subagent, not inline, and without a reviewer.
2. The contrast values are recorded in a todo, not asked as a question.

### Auto-fixed Issues

**3. [Rule 1 - Bug] The list closes by a different rule than in Task 1 step 4.** The plan closes it in `onAppear`. The list appears under the last
summary as soon as a swipe back starts. When the user let go, the summary was lost and an empty list stayed on the screen. Now the list closes
when every copy is handled, the list is on the screen and no copy screen is open. For this `visibleScreens` of the model is observable.
**Commits:** `e206fe56` (test), `b6bae987`

**4. [Rule 2] Drinks are written one at a time.** The screen stays usable during the write, so the user can delete a drink. SwiftData ends the
process when some values of a deleted drink are read, so each drink is checked right before its write. `HealthService` is not changed.
**Commit:** `150abee7`

**5. [Rule 2] The end of a write is not lost when the user leaves.** A started write goes on, and the next screen of the copy shows its end once.
The plan names only leaving before an answer. **Commit:** `150abee7`

### Other differences

- **Task 1 step 5 was not needed:** the value link keeps the screen when its card disappears (tested).
- **More files than planned:** `RecoveryUITestCase` (shared base of the three UI test classes), `RecoveredCardUITests+Audit`,
  `RecoveredCopyState+Previews`, and small changes in `RecoveredActionsSection`, `RecoveredStatusLabel`, `RecoveredDataForm`,
  `RecoveredCopyActions` and `RecoveredDataModel+Files` (Delete waits for the write).
- **No `recovered.list.*` texts:** the list uses the title and the row texts that exist.
- `restore` got the parameters `health` and `isHealthEnabled`, so the tests do not depend on stored settings.
- A drink that the user changes to 0 % before Try Again counts as done, because it can never get a sample.
- After a restore the handled date is written without an animation. The card is under the pushed screen then.
- The audit has three tests (standard, Dark, AX5) and not one.

## Threat Mitigations

- **T-15-16:** the permission is checked before the offer and the write starts only from the tap. Tests for Not Now and leaving.
- **T-15-17:** `HealthService` finds an existing sample by the uuid of the drink. Tests `add_reusesAnExistingSample` and the second try after a failed save.
- **T-15-18:** accepted. The card shows a count, no dates and no names.
- The log line for a failed save holds the error type only. No new surface outside the threat model.

## Apple Sources

Xcode MCP DocumentationSearch, 2026-12-23, for iOS 27: "Understanding the navigation stack"; `navigationDestination(for:destination:)` and
`navigationDestination(item:destination:)`; `NavigationLink init(value:)` (SwiftUI stores a copy of the value); `ModelContext.delete(_:)` (the model goes
at the next save). Apple does not describe what a link does when its card disappears; the UI test decides that. The rule that a deleted drink
has no model context comes from the existing `ConsumptionEvent.isDetached` and its tests, not from Apple documentation.

## Known Stubs

None.

## Not Verified

- VoiceOver itself: gestures, the spoken order, the announcement of the Health result. Only the element tree and the announced text were checked.
- The real Apple Health store. All Health tests use a fake store.
- Anything on a physical iPhone, and a copy with real data (15-05).
- The full suite, and the older audits of Today, Insights and Settings.

## Left for the Owner

1. **Look at Today with the card in Light and Dark** and judge whether the hero is still the focal point. Launch arguments:
   `-dp_uitest YES -dp_onboarding_done YES -dp_uitest_recovery readable` (`several` and `unreadable` for the other texts;
   `-dp_health_write_enabled YES` to see the Health question after a restore).
2. Decide the audit records above together with those of 15-03 (`open-questions.md`).
3. REC-07 and REC-09 are ticked now, because the tests of 15-01 to 15-04 prove them and the requirements list of 15-05 does not hold them. One line in the
   text of 15-05 wants to tick REC-07 to REC-10 only after its Task 5. REC-08, REC-10 and REC-12 were ticked early in the same way.
4. **Full suite: recommended.** Five UI test classes and shared code (`NavigationCard`, Today, the recovery model) are affected. Not run.

## Next Phase Readiness

Wave 3 is complete. 15-05 (wave 4) can start: Delete All Data, onboarding restart, rehearsal and acceptance. It needs the owner.

## Self-Check: PASSED

All created files exist, all six task commits are in the history, and the counts above were read from the xcresult files.
