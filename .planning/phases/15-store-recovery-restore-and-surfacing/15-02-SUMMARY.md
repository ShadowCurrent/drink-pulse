---
phase: 15-store-recovery-restore-and-surfacing
plan: 02
subsystem: ui
tags: [swiftui, user-profile, guidelines, alcohol-units, settings, accessibility]

requires:
  - phase: 14-store-recovery-hardening-safety-net
    provides: A store that can open with drinks and without a profile after a recovery
provides:
  - AlcoholDisplay, the one rule for unit, density and label, with grams at 0.789 when no profile exists
  - Optional limits, percentages and risk in the Today and Insights view models
  - ProfilePromptCard, ProfilePromptSection and ProfileSetupSheet for Today, Insights and Settings
  - One Settings form for both states, no endless spinner
  - No code path that creates a default profile (UserProfileStore only removes duplicates)
  - UI test launch argument -dp_uitest_no_profile (Debug only)
affects: [15-03, 15-05]

actuals:
  tokens: 34187
  tasks: 4
  commits: 10

plan_head_before: 330b86d010f373d89a5d2a52df6c007c52623056
plan_head_after: d5801310b63f0635150947feddebc9499d3b407f

tech-stack:
  added: []
  patterns:
    - "Absent limit = nil, never 0 and never a default guideline"
    - "Build AlcoholDisplay from UserProfile?; no `?? .standardDrinks` or `?? .who` in a feature"

key-files:
  created:
    - drinkpulse/Domain/AlcoholDisplay.swift
    - drinkpulse/Features/ProfileSetup/ProfileSetupViewModel.swift
    - drinkpulse/Features/ProfileSetup/ProfileSetupSheet.swift
    - drinkpulse/Features/ProfileSetup/ProfilePromptCard.swift
    - drinkpulse/Features/ProfileSetup/Components/ProfileSetupChoices.swift
    - drinkpulse/Features/Settings/Components/ProfilePromptSection.swift
    - drinkpulse/Features/Onboarding/Components/SexChoice.swift
    - drinkpulse/UITestSeed+NoProfile.swift
    - drinkpulseTests/Domain/AlcoholDisplayTests.swift
    - drinkpulseTests/Features/ProfileSetup/ProfileSetupViewModelTests.swift
    - drinkpulseTests/Features/Dashboard/DashboardViewModelTests+NoProfile.swift
    - drinkpulseTests/Features/Insights/InsightsViewModelTests+NoProfile.swift
    - drinkpulseUITests/Features/ProfileSetup/NoProfileUITests.swift
  modified:
    - drinkpulse/Features/Dashboard/DashboardViewModel.swift
    - drinkpulse/Features/Dashboard/Components/ThisWeekCard.swift
    - drinkpulse/Features/Insights/InsightsViewModel.swift
    - drinkpulse/Features/Settings/SettingsView.swift
    - drinkpulse/Domain/Persistence/UserProfileStore.swift
    - docs/domain.md
    - docs/architecture.md

key-decisions:
  - "Without a profile a limit is nil, not 0, so no view can compare an amount with an assumed limit"
  - "UserProfileStore.fetchOrCreate is removed: no production code called it, and its default profile would be an assumed limit"
  - "Without a profile the spend figure uses the catalog default currency (USD), no longer EUR"
  - "The MetricTile textClipped audit finding is a strict expected failure until the owner decides, not a new exemption"

requirements-completed: [REC-12]

coverage:
  - id: D1
    description: "Without a profile Today shows grams, no limit, and the prompt; the sheet brings the limits"
    requirement: "REC-13"
    verification:
      - kind: automated_ui
        ref: "NoProfileUITests/test_noProfile_todayShowsPrompt_andSheetBringsLimits"
        status: pass
      - kind: unit
        ref: "DashboardViewModelTests+NoProfile, AlcoholDisplayTests, ProfileSetupViewModelTests, LogFeedbackTests"
        status: pass
    human_judgment: false
  - id: D2
    description: "Insights, History, calendar, Add Drink and Edit Drink use grams and no limits without a profile"
    requirement: "REC-13"
    verification:
      - kind: automated_ui
        ref: "NoProfileUITests: insightsShowsPrompt, historyAndAddDrinkShowGrams, calendarAndEditDrinkShowGrams"
        status: pass
      - kind: unit
        ref: "InsightsViewModelTests+NoProfile, RowUnitContextTests"
        status: pass
    human_judgment: false
  - id: D3
    description: "Settings opens its form without a profile and offers the profile sheet"
    requirement: "REC-12"
    verification:
      - kind: automated_ui
        ref: "NoProfileUITests: settingsShowsTheForm_andSetsUpTheProfile, settingsKeepsTheDataActions"
        status: pass
    human_judgment: false
  - id: D4
    description: "Look of Today, Insights and Settings without a profile, and the gram values checked by hand"
    verification: []
    human_judgment: true
    rationale: "The plan asks the owner to look at the three screens and to check the calculation values by hand"

duration: 47min
completed: 2026-12-22
status: complete
---

# Phase 15 Plan 02: No Profile Summary

**Drinks without a profile now show as grams of pure alcohol (0.789) with no limit, percentage or risk anywhere, and Today, Insights and
Settings offer one short sheet that sets up the profile.**

## Performance

- **Duration:** 47 min
- **Started:** 2026-12-22T19:30:07Z
- **Completed:** 2026-12-22T20:18:05Z
- **Tasks:** 4 of 4
- **Files changed:** 56 (1426 insertions, 372 deletions), without the bookkeeping commit
- **Estimate and actual:** 95 000 tokens estimated, 34 187 in the realized diff (characters / 4)

## Task Commits

1. **Task 1: Today and the profile sheet:** `9d463520` (test), `97f51f0d` (feat)
2. **Task 2: Insights, History, drink forms:** `10551950` (test), `cd943a0f` (feat)
3. **Task 3: Settings and UserProfileStore:** `228999ff` (test), `2cbbe611` (feat)
4. **Task 4: Accessibility, docs, gate:** `6d8c369c` (fix), `9651a393` (test), `f398fd5e` (docs), `d5801310` (test)

## Red-Phase Evidence

Assessed by hand from the xcresult files, because the GSD evidence classifier does not support Xcode output (decision of 12-01).

| Task | Run | Examples of the failure lines |
|------|-----|-------------------------------|
| 1 | 137 tests, 24 failed, all assertions | `AlcoholDisplayTests.swift:12` `display.unit` was `.standardDrinks`; `DashboardViewModelTests+NoProfile.swift:30` `todayPct` was `10.0`; `:32` risk was `.exceeded`; `LogFeedbackTests.swift:61` was `.warning`; `NoProfileUITests.swift:42` "Today shows the profile prompt" |
| 2 | 121 tests, 14 failed, all assertions | `InsightsViewModelTests+NoProfile.swift:19` limit was `20.0`; `:32` `.exceeded`; `InsightsViewModelTests+GuidelineRowLabels.swift:52` "WHO"; `RowUnitContextTests.swift:18`; `NoProfileUITests.swift:83` "2.0 std" |
| 3 | 5 UI tests, 2 failed | `NoProfileUITests.swift:103` "Settings shows the profile row"; `:120` |

`yourDrinksText_isInGrams` first failed for the wrong reason (no habits in the fixture). It was changed and seen red again at line 56
("about 31 g" instead of "about 30.7 g"). Tests that passed before the change are characterizations, for example unchanged calories.

## Verification Results

| Check | Result |
|-------|--------|
| Task 1 verify line, and the tracer gate on `97f51f0d` | Exit 0 both times: 109 unit tests, 1 UI test |
| Task 2 verify line | Exit 0: 129 unit tests, 3 UI tests |
| Task 3 verify lines | Exit 0: 8 unit tests and 5 UI tests; `OnboardingAuthorityUITests` exit 0, file unchanged |
| **Task 4 gate line** | **Exit 1.** `BUILD SUCCEEDED`, but the line "appintentsmetadataprocessor ... warning: Metadata extraction skipped" matches `warning:`. It comes from the toolchain and is recorded in older plans. No compiler warning in app code, no Swift file over 300 lines |
| Final unit run | 265 of 265 passed, plus 18 of 18 (`SearchMatchRowRenderingTests`, `EventRowStringsTests`, `RowUnitContextTests`) |
| Final `NoProfileUITests` | 9 tests: 7 passed, 2 expected failures, 0 failed |
| `OnboardingFlowUITests` (reuses `SexChoice`) | 7 of 7 passed |
| `SettingsUITests` (reworked form) | 9 of 9 passed |

Measured line coverage of the final unit run: `AlcoholDisplay` 100 %, `ProfileSetupViewModel` 100 %, `DashboardViewModel` 99.4 %,
`InsightsViewModel` 96.5 %, `InsightsViewModel+Formatting` 97.5 %, `+Announcement` 100 %, `UserProfileStore` 100 %, `LogFeedback` 100 %.
`RowUnitContext` shows 61.5 % in that run because its second initializer is used by `EventRowStringsTests`, which ran separately.

Acceptance greps: `dailyGrams: 20, weeklyGrams: 100` = 0; `return 20` = 0; `?? .standardDrinks`, `?? .who` and `?? .male` in `Features/` = 0;
`ProgressView` in `SettingsView` = 0; `fetchOrCreate` in the app = 0; `fetch-or-create` in `architecture.md` and `domain.md` = 0.

### Accessibility audit

All audit types, standard, Dark and AX5. The sheet has no finding in any variant. Findings on Today:

| Finding | Standard / Dark / AX5 | Handling |
|---------|------------------------|----------|
| `contrast` on `profile.setUp` | 1 / 1 / 0 | Recorded as a warning. 15-UI-SPEC: measure it, report it, no local tint |
| Element-less `contrast` | 2 / 2 / 1 | Existing opt-in D11-31, known gap D13-02. **New screen for this opt-in: owner to confirm** |
| Element-less `textClipped` | 1 / 1 / 0 | `MetricTile` title "Alcohol-Free ...". Strict `XCTExpectFailure`. **Owner decides** |

The last two also appear with a profile when Today is scrolled down. Without a profile the page is shorter, so the tiles are in view.

**Contrast of "Set Up Profile"**, from rendered pixels, not with Accessibility Inspector: Light 4.45 to 4.51:1, borderline to the target
of 4.5:1; Dark about 3.0:1, the known accent limitation.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Low contrast of the weekday labels on This Week**
- **Found during:** Task 4. **Issue:** the default axis grey measured 3.44:1 on the card.
- **Fix:** `dpSecondaryText`, now 5.97:1. This did not change the audit count, so the audit had not reported it.
- **Commit:** `6d8c369c`

**2. [Rule 2 - Missing test] Calendar and Edit Drink had no UI test without a profile**
- **Found during:** the final check of the must-haves. **Fix:** `test_noProfile_calendarAndEditDrinkShowGrams`. The app needed no change.
  Two earlier versions of the test failed because of its scrolling: a swipe on a wheel changed the volume, then a swipe was too short.
- **Commit:** `d5801310`

### Other differences

- Existing Dashboard and Insights tests needed `try #require(...)` because limits are optional now, also in
  `InsightsViewModelTests+LimitRule.swift`, which the plan does not list. No expected number changed there.
- Files outside the plan's list: `ProfileSetupChoices.swift`, `DrinkDetailInputView+Logic.swift`, `InsightsView+Previews.swift`,
  `deferred-items.md`. In the list but not changed: `OnboardingViewModel.swift`, `InsightsViewModel+Charts.swift`, `InsightsViewModel+YourDrinksText.swift`.
- `OnboardingAuthorityUITests` is in `drinkpulseUITests/Features/Shell/`, not in `Onboarding/`.
- Extra tests: `test_noProfile_settingsKeepsTheDataActions`, and the audit as three methods instead of one.
- `limits_custom_usesTheWeeklyGoalOfTheProfile` keeps an assertion of an old test that had a profile despite its name.

## Apple Sources

Xcode MCP DocumentationSearch, 2026-12-22, for iOS 27: `ButtonRole.confirm`; `ToolbarItemPlacement.confirmationAction`; HIG Sheets;
`presentationDetents(_:)` and `presentationDragIndicator(_:)`; HIG Buttons; HIG Accessibility (contrast); `ModelContext.rollback()`,
`autosaveEnabled` and `save()`; `ScrollPosition.scrollTo(edge:)`; `Form`, `Section` and `sheet(isPresented:onDismiss:content:)`;
"Customizing axes in Swift Charts" (`AxisValueLabel`, `AxisMark`); XCTest "Expected Failures" (`XCTExpectFailure`, `strict`).

## Issues Encountered

- The first build after a new file sometimes reported "Cannot find in scope"; the second build passed.
- `Invalid frame dimension (negative or non-finite)` is logged in the Insights UI test after the profile is saved. `docs/DEVLOG.md` has the
  same message for untouched screens. The cause was not traced (`deferred-items.md`).
- 13 warnings in `HistorySegmentBarFitUITests.swift`, a test file this plan did not touch (`deferred-items.md`).

## Known Stubs

None.

## Not Verified

- Accessibility Inspector, VoiceOver and a physical device.
- Full test suite: not run. **Proposed to the owner and recommended**, because more than three test classes and a shared Domain type changed.
- Deleting the profile while Today or Insights is open: covered only by `OnboardingAuthorityUITests` (the shell stays) and the unit tests.

## Left for the Owner

1. Look at Today, Insights and Settings without a profile.
2. Check by hand: 500 ml at 5 % = 19.7 g; 330 ml at 5 % = 13.0 g; 40 ml at 40 % = 12.6 g.
3. Decide the audit findings and the accent contrast (`.claude/context/open-questions.md`).
4. Choose the full suite, unit tests only, or none.

## Next Phase Readiness

15-03 and 15-05 can use the no-profile state, the prompt and the sheet. REC-13 stays open: both plans still carry it. 15-01 waits for the
owner's container copy.

## Self-Check: PASSED

All 13 created files exist and all 10 commits are ancestors of HEAD.
