---
phase: 13-ui-test-stabilization
plan: 11
subsystem: ui-tests
status: complete
tags: [xcuitest, triage, d-06, d-08, d-15, uit-02]
requires: ["13-10"]
provides:
  - "AddDrinkTypeList step 1 launches with -dp_uitest_dataset empty; 5/5 isolated + class 5/5"
  - "UITestSeed.resetTransientDefaults() (DEBUG, behind isActive) also clears dp_color_scheme, dp_reminder_hour, dp_reminder_minute, dp_pending_add_drink; no key excluded"
  - "Export dismiss test waits up to 20 s for the picker bar by identifier and asserts the swipe dismisses it; 5/5"
  - "App fix: Edit Drink wheels get a new identity per category (.id(category)); the Beer to Wine crash is gone; 5/5 + HistoryInteractionUITests class 18/18"
  - "HistoryUnitDisplay and DL-T07 rows: not reproduced, 5/5 isolated each"
affects: ["13-12", "13-15"]
key-files:
  modified:
    - drinkpulseUITests/Features/AddDrink/AddDrinkTypeListUITests.swift
    - drinkpulse/UITestSeed.swift
    - drinkpulseUITests/Features/Settings/ExportUITests.swift
    - drinkpulse/Features/History/EditEventView.swift
    - .planning/phases/13-ui-test-stabilization/13-TRIAGE.md
decisions:
  - "Executed inline in one session (token budget), no executor"
  - "AddDrinkTypeList step 1 stays a deterministic test defect although the post-helper run passed: the default seed still inserts a beer, so the green run was a false pass; fixed anyway with the empty dataset"
  - "Export dismiss classed as a test defect (system picker variant), not timing: the panel was on screen as a folder browser without DOCPicker.filenameTextField"
  - "History category change: branch c (app defect), fixed in EditEventView.swift instead of EditEventView+Actions.swift; the crash is in the form's wheel pickers, not in the save"
  - "History custom name: branch a (not reproduced), no code change"
metrics:
  completed: 2026-12-09
  tasks: 3
---

# 13-11 Summary

**Task 1 (AddDrinkTypeList step 1).** The post-helper run passed. The class stays "deterministic defect (test)",
not "locale-dependent": the default seed still inserts one beer, so history exists and the test's precondition
is false. The green run is a false pass (lead: the swipes that look for the `mixed` section can scroll the Recent
header out of the hierarchy). Fix: `launch(extraArguments:)` and `-dp_uitest_dataset empty` for this test only.
The other four methods keep the seeded beer. Result: 5/5 isolated, class run 5/5 Passed. Commit `892baa6f`.

**Task 2.** Defaults reset (D-06): `resetTransientDefaults()` now also removes `AppStorageKeys.colorScheme`,
`reminderHour`, `reminderMinute` and `pendingAddDrink`. The new lines are in the DEBUG body after
`guard isActive`; the Release stub is unchanged. No key is excluded, so there is no `defaults-reset excluded:`
line. Reason: no test that launches the app more than once reads these keys. The only UI-test use,
`-dp_color_scheme system`, is a launch argument in the argument domain, and `removeObject(forKey:)` does not
touch that domain. Proof: `SettingsUITests` 9/9 and `ReminderSettingsUITests` 2/2. No unit suite covers
`UITestSeed`. `UITestSeed.swift` is 298 lines.

The Export dismiss post-helper run failed at line 51. The failure hierarchy showed the panel on screen as a
folder browser (`Browse View (Picker)`, bar `FullDocumentManagerViewControllerNavigationBar`, last button
`DOCPicker.actionButton`), with no filename field. This is the same variant 13-10 saw under pl_PL. It is not
timing. Fix: wait up to 20 s for the bar by identifier, keep `swipeDown(velocity: .fast)`, and assert that the
bar disappears. Result: 5/5.

HistoryUnitDisplay and DL-T07 passed post-helper (not reproduced). There is no code change. Each has 5/5
isolated runs. Commit `b4b5afed`.

**Task 3 (History edit, D-08).** `test_editCategoryChange_persists()` crashed post-helper with the baseline
signature: `EXC_BREAKPOINT` in SwiftUI `DataSource.rows(in:)` < `CustomWheelPickerDataSource.rows(in:)` <
`UIPickerView` layout, inside a List update.

Root cause: Beer to Wine swaps the wheel pickers' option lists. `volumeOptions` follows `category` at once.
`abvValues` and `originalVolumeMl` follow one update later in `onChange(of: category)`. The existing
`UIPickerView` is diffed against lists of a different length, and SwiftUI asks for a row that no longer exists.

Fix: `.id(category)` on `DrinkServingSection` in `EditEventView.swift`, so a type change builds fresh wheels.
The edit save is unchanged: `touch()`, `HealthWriteHooks.update`, the written fields and the schema. The
regression test is the UI test itself, because the crash cannot be reached without SwiftUI. It failed 4 of 4
isolated before the fix (3 at baseline, 1 post-helper) and passes 5/5 after it. `test_editCustomNameAndNotes_persist()`
passed post-helper (branch a, no change) and then 5/5. `HistoryInteractionUITests` class: 18/18. Commit
`94f28838`.

**DEVLOG-worthy:** a user-facing crash was found and fixed. Changing a logged drink's type from Beer to Wine in
Edit Drink could crash the app on a fresh launch. Save data was never at risk, because the crash happened
before save.

## Deviations

1. Task 3 app fix is in `EditEventView.swift`, not in the planned `EditEventView+Actions.swift`. The defect is in
   the form's wheel pickers, not in the save. `EditEventSaveTests.swift` was not created: the crash cannot be
   reached without SwiftUI, so the existing failing UI test is the regression (the plan allows this).
2. Export dismiss was classed as a test defect (system picker variant), not timing. The 20 s wait targets the
   picker bar, not `DOCPicker.filenameTextField` (the field is absent in the folder-browser variant). A new
   assertion checks that the swipe dismisses the panel.
3. AddDrinkTypeList step 1 was not reclassified `locale-dependent` although its post-helper run passed. The
   cause (default seed = history) is independent of locale, and the pass was a false pass.
4. Summaries came from the MCP bundle when it was finalized, and from the DerivedData `Logs/Test` copy
   otherwise (same fallback as 13-01 to 13-10). MCP DeviceInteraction was not needed.

## Apple sources (Xcode MCP DocumentationSearch)

- `UserDefaults.removeObject(forKey:)` (Foundation): it removes the key only from the target domain, and does
  not affect other domains. Launch-argument values (`UserDefaults.argumentDomain`) therefore still apply.
- `XCUIElement.waitForExistence(timeout:)` / `waitForNonExistence(timeout:)` (XCUIAutomation): bounded
  condition waits. No sleep and no retry were added.
- `View.id(_:)` (SwiftUI): "When the proxy value specified by the `id` parameter changes, the identity of the
  view — for example, its state — is reset." This is available on all supported iOS versions, including
  iOS 27.

## Verification

- Gates (`13-runs-gate.sh`): step 1 5/5, AddDrinkTypeList class latest, Export dismiss 5/5, Settings and
  ReminderSettings class latest, HistoryUnitDisplay 5/5, DL-T07 5/5, both edit tests 5/5 (2 series), and the
  HistoryInteraction class latest all PASS.
- Every candidate key is reset, and the four existing resets remain. `UITestSeed.swift` is ≤ 300 lines. There is
  one bounded sleep in ExportUITests (the existing poll) and no sleep in HistoryInteractionUITests. No
  `XCTSkip` was added. The MCP build has 0 warnings. The file-size check prints nothing. The tree is clean
  after the commits, which are local only and not pushed.
- Not run: SheetDismissTabSwitchUITests (D1) and the DP_RUN_A11Y_AUDIT tests. 
- Follow-up (2026-12-10, owner asked to close the gaps): the other Edit Drink UI classes were run against the
  `.id(category)` change, one class per run. EditVolumeIntegrityUITests 1/1 and EditDrinkPushUITests 6/6
  (summaries `13-11-EditVolumeIntegrityUITests-class-r1.json` and `13-11-EditDrinkPushUITests-class-r1.json`;
  both class gates PASS). A DEVLOG entry for the crash fix was added.
