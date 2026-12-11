# Phase 13 — UI-test triage ledger

Single source of evidence for Phase 13 (UIT-01, UIT-02). Every row is backed by result-bundle summaries
saved under the git-ignored `build/p13/summaries/` folder. Results come from the `.xcresult` bundle
(`xcrun xcresulttool get test-results summary`), never from the MCP counts. The ledger holds test ids,
pass/fail, counts, device name, dates and element keys only (no drink values, notes or timestamps).

## Baseline

| Field | Value |
|-------|-------|
| Run date | 2026-12-08 (Tuesday) |
| Xcode | Xcode 27.2, build 27B52 (`xcodebuild -version`) |
| Simulator | iPhone 18 Pro, iOS 27.2 (UDID read with `xcrun simctl list devices booted`) |
| AppleLocale | `pl_DE` (`xcrun simctl spawn <udid> defaults read -g AppleLocale`) |
| AppleLanguages | `(pl-DE, en-DE, de-DE)` (`xcrun simctl spawn <udid> defaults read -g AppleLanguages`) |
| Runner | Xcode MCP `RunSomeTests`, target `drinkpulseUITests`, one test id per call, active destination checked with `XcodeListRunDestinations` before every run |
| Note | All runs in this ledger before plan 13-03 happen before the English launch helper (D-13): the app and the runner use the Polish system baseline |

## Legend

Classes:

- **deterministic defect** — fails 0 of 3 isolated runs for one cause (in the test or in the product).
- **crash** — 0 of 3 because the app or the test runner crashed.
- **timing** — passes 1 or 2 of 3 isolated runs.
- **order-dependent** — passes 3 of 3 in isolation, fails in a class run (D-06).
- **locale-dependent** — red under the Polish baseline, green under the English launch helper (plan 13-03).
- **not reproduced** — passes 3 of 3 in isolation and in its class run; the row stays, with the evidence.
- **removed** — the test no longer exists; no runs (D-18).
- **pending** — not run yet; the action column says where it is triaged.

Boundary rule: 0/3 passes = deterministic defect (crash if the app or runner crashed); 1-2/3 = timing;
3/3 isolated but red in a class run = order-dependent; red under the Polish baseline and green under the
English helper = locale-dependent.

Thresholds after a fix: deterministic defect 3 of 3; timing and the D1 methods 5 of 5 (D-07, D-17).

Run notation: `P` = passed, `F` = failed (bundle `result`), each with its run date. A failure is
classified only after reading its failure message (`test-details`) and failure attachments
(`export attachments --only-failures`).

## Inventory (D-02)

One run per ungated audit class, one class per MCP call. `AccessibilityAuditUITests` (gated by
`DP_RUN_A11Y_AUDIT`, D11-26) and `SheetDismissTabSwitchUITests` (D1) are not run here.

All runs 2026-12-08 (Tuesday), iPhone 18 Pro, Polish baseline. Issue keys are copied from the bundle
`test-details` (failure messages); a seeded data label is replaced by a description in angle brackets.

| audit class | result | red methods | issue keys | summary file |
|-------------|--------|-------------|------------|--------------|
| AddDrinkAccessibilityAuditUITests | Passed (6 passed, 0 failed) | 0 red | — | `13-01-AddDrinkAccessibilityAuditUITests-class-r1.json` |
| DashboardAccessibilityAuditUITests | Passed (3 passed, 0 failed) | 0 red (`test_home_dark_hasNoAuditIssues()` green) | — | `13-01-DashboardAccessibilityAuditUITests-class-r1.json` |
| DashboardOverLimitAccessibilityAuditUITests | Passed (1 passed, 0 failed) | 0 red (`test_home_dark_overLimit_hasNoAuditIssues()` green) | — | `13-01-DashboardOverLimitAccessibilityAuditUITests-class-r1.json` |
| EditDrinkAccessibilityAuditUITests | Failed (2 passed, 1 failed) | `test_editDrink_ax5_hasNoAuditIssues()` (`test_editDrink_dark_hasNoAuditIssues()` green) | `screen=Edit Drink variant=ax5 type=dynamicType element=Volume`; `screen=Edit Drink variant=ax5 type=textClipped element=Volume` | `13-01-EditDrinkAccessibilityAuditUITests-class-r1.json` |
| HistoryAccessibilityAuditUITests | Failed (6 passed, 1 failed) | `test_historyCalendar_standard_hasNoAuditIssues()` | `screen=HistoryCalendar variant=standard type=dynamicType element=<calendar-mode day-row summary text>`; `… type=dynamicType element=Today`; `… type=dynamicType element=std` (the `UICalendarView` day-cell `dynamicType` issues are exempted and logged as warnings) | `13-01-HistoryAccessibilityAuditUITests-class-r1.json` |
| HistorySearchAccessibilityAuditUITests | Failed (1 passed, 1 failed) | `test_historySearch_active_ax5_hasNoAuditIssues()` | `screen=HistorySearch variant=ax5 type=contrast element=Check the spelling or try a new search.` | `13-01-HistorySearchAccessibilityAuditUITests-class-r1.json` |
| InsightsAccessibilityAuditUITests | Passed (4 passed, 0 failed) | 0 red | — | `13-01-InsightsAccessibilityAuditUITests-class-r1.json` |
| OnboardingAccessibilityAuditUITests | Passed (4 passed, 0 failed) | 0 red | — | `13-01-OnboardingAccessibilityAuditUITests-class-r1.json` |
| SettingsAccessibilityAuditUITests | Failed (0 passed, 3 failed) | `test_settings_standard_hasNoAuditIssues()`, `test_settings_dark_hasNoAuditIssues()`, `test_settings_ax5_hasNoAuditIssues()` | `screen=Settings variant=standard type=contrast element=none#type=nil`; `screen=Settings variant=dark type=contrast element=none#type=nil`; `screen=Settings variant=ax5 type=contrast element=none#type=nil` | `13-01-SettingsAccessibilityAuditUITests-class-r1.json` |
| ProbeAccessibilityAuditUITests | Passed (2 passed, 0 failed) | 0 red | — | `13-01-ProbeAccessibilityAuditUITests-class-r1.json` |

### Confirmed audit rows for plan 13-02

Union of the red methods above and the D-01 named audit methods. A D-01 method that was green in the
inventory stays on the list and still gets three isolated runs.

| audit method | inventory result (2026-12-08) | source |
|--------------|-------------------------------|--------|
| EditDrinkAccessibilityAuditUITests/test_editDrink_dark_hasNoAuditIssues() | green | D-01 (Price contrast) |
| EditDrinkAccessibilityAuditUITests/test_editDrink_ax5_hasNoAuditIssues() | red: Volume `dynamicType` + `textClipped` | D-01 + inventory |
| SettingsAccessibilityAuditUITests/test_settings_standard_hasNoAuditIssues() | red: `contrast` on `none#type=nil` | D-01 + inventory |
| SettingsAccessibilityAuditUITests/test_settings_dark_hasNoAuditIssues() | red: `contrast` on `none#type=nil` | D-01 + inventory |
| SettingsAccessibilityAuditUITests/test_settings_ax5_hasNoAuditIssues() | red: `contrast` on `none#type=nil` | D-01 + inventory |
| HistoryAccessibilityAuditUITests/test_historyCalendar_standard_hasNoAuditIssues() | red: `dynamicType` on calendar-mode day header / row texts | D-01 (todo 2026-11-22) + inventory |
| HistorySearchAccessibilityAuditUITests/test_historySearch_active_ax5_hasNoAuditIssues() | red: `contrast` on the no-results hint | D-01 (todo 2026-11-22) + inventory |
| DashboardAccessibilityAuditUITests/test_home_dark_hasNoAuditIssues() | green | D-01 (Today dark) |
| DashboardOverLimitAccessibilityAuditUITests/test_home_dark_overLimit_hasNoAuditIssues() | green | D-01 (Today dark) |

No audit method outside D-01 turned red in the inventory.

## Triage (D-05)

| test id | run 1 | run 2 | run 3 | class | root cause | action | post-fix | xcresult ref |
|---------|-------|-------|-------|-------|------------|--------|----------|--------------|
| AddDrinkTypeListUITests/test_step1_showsSections_andNoRecent_whenNoHistory() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (test) | Confirmed: every run fails at `AddDrinkTypeListUITests.swift:35`, `XCTAssertFalse failed - Recent must be hidden when there is no history`; the sections assertions before it pass. `launch()` passes no `-dp_uitest_dataset`, so `UITestSeed.seedFixtures` inserts its default event dated now and the Recent section exists. No failure screenshot is attached (export `--only-failures` found no matching attachments) 13-11 post-helper run (2026-12-09 Wed, English helper): Passed, so the class stays deterministic defect (test) and is not reclassified locale-dependent: the default seed still inserts one beer (history exists), which contradicts the test precondition; the green post-helper run is a false pass (lead: the Recent header is the list top and the swipes that search for the mixed section can scroll it out of the hierarchy, so `exists` reads false). | fix in test (13-11): empty dataset for the no-history case (`launch(extraArguments: ["-dp_uitest_dataset", "empty"])`; the other four methods keep the seeded beer) | 5/5 isolated (r1 to r5 Passed, 2026-12-09) + class run Passed (5 of 5 methods) | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-01-AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory-r1.json` to `-r3.json`; 13-11: post-helper `evidence/13-11-AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory-posthelper.json` (Passed); post-fix `13-11-AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory-r1.json` to `-r5.json`; class `13-11-AddDrinkTypeListUITests-class-r1.json` |
| HistoryInteractionUITests/test_editCustomNameAndNotes_persist() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | Passed 3 of 3 isolated and in the class run (7th of 18, after the context-menu tests and `test_editCategoryChange_persists()`). The earlier failure (row not found within 5 s after tapping `drinkForm.confirm`, which has no prior wait) did not appear on this date under the Polish baseline 13-11 post-helper run (2026-12-09 Wed): Passed; not reproduced. Branch a (no code change): the unguarded `drinkForm.confirm` tap stays a lead only; no evidence that the button appears late, so no wait was added. | not reproduced (13-11, branch a): no code change; fresh isolated passes and a class run recorded | 5/5 isolated (r1 to r5 Passed, 2026-12-09) + class run Passed (18 of 18) | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-01-HistoryInteractionUITests.test_editCustomNameAndNotes_persist-r1.json` to `-r3.json`; class run `13-01-HistoryInteractionUITests-class-r1.json`; 13-11: post-helper `evidence/13-11-HistoryInteractionUITests.test_editCustomNameAndNotes_persist-posthelper.json` (Passed); post-fix `13-11-HistoryInteractionUITests.test_editCustomNameAndNotes_persist-r1.json` to `-r5.json`; class `13-11-HistoryInteractionUITests-class-r1.json` |
| HistoryInteractionUITests/test_editCategoryChange_persists() | F: app crash (2026-12-08 Tue) | F: app crash (2026-12-08 Tue) | F: app crash (2026-12-08 Tue) | crash | Confirmed app crash, same signature in all three runs: `EXC_BREAKPOINT` (SIGTRAP) on the main thread in SwiftUI `DataSource.rows(in:)` < `CustomWheelPickerDataSource.rows(in:)` < `CoreCoordinator.pickerView(_:viewForRow:forComponent:reusing:)` < `UIPickerView` layout, inside a SwiftUI list update. Failing step (activity log): tap `addDrink.type.wine` in Change Type, then the wait for the "Edit Drink" bar; the crash happens before `drinkForm.confirm` is reached. Lead, unconfirmed: the wheel picker in `DrinkServingSection.swift` (the only `.pickerStyle(.wheel)` in the app) rebuilds its rows when the category changes Beer to Wine. The test passed in the class run (6th of 18, after the context-menu tests), so the crash depends on launch state (passes after other tests, crashes on a fresh isolated launch): inverse order dependence 13-11 post-helper run (2026-12-09 Wed): Failed, app crash with the same signature (`EXC_BREAKPOINT`, SwiftUI `DataSource.rows(in:)` < `CustomWheelPickerDataSource.rows(in:)` < `UIPickerView` layout inside a List update). Root cause (13-11, confirmed by the fix): the type change swaps the wheel pickers option lists (`volumeOptions` follows `category` at once; `abvValues` and `originalVolumeMl` change one update later in `onChange(of: category)`), and the existing UIPickerView is diffed against lists of a different length, so SwiftUI asks for a row that the new data source no longer has. Branch c (app defect, D-08); class deterministic (crash on every fresh isolated launch). | fix in product (13-11, branch c): `.id(category)` on `DrinkServingSection` in `EditEventView.swift`, so a type change builds fresh wheels (SwiftUI `View.id(_:)`: a changed id resets the view identity). Edit save untouched (`EditEventView+Actions.swift`, `touch()`, `HealthWriteHooks.update`, no schema change). Regression: this UI test itself (crash not reachable without SwiftUI, so no unit test); it failed 4 of 4 isolated before the fix (3 at baseline, 1 post-helper) | 5/5 isolated (r1 to r5 Passed, 2026-12-09) + class run Passed (18 of 18, this test ran 18th) | iPhone 18 Pro, Failed x3 (crash), `build/p13/summaries/13-01-HistoryInteractionUITests.test_editCategoryChange_persists-r1.json` to `-r3.json`; crash reports in the simulator DiagnosticReports (`drinkpulse-2026-12-08-0831*.ips`, `-0832*.ips`, local only); class run `13-01-HistoryInteractionUITests-class-r1.json`; 13-11: post-helper `evidence/13-11-HistoryInteractionUITests.test_editCategoryChange_persists-posthelper.json` (Failed, crash; report `drinkpulse-2026-12-09-211838.ips`, local only); post-fix `13-11-HistoryInteractionUITests.test_editCategoryChange_persists-r1.json` to `-r5.json`; class `13-11-HistoryInteractionUITests-class-r1.json` |
| ExportUITests/test_export_dismissWithoutSaving_showsNoFailureAlert() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | test defect (system picker variant) | Passed 3 of 3 isolated; the save panel (`DOCPicker.filenameTextField`) presented within the 8 s wait every time. The recorded failure was a single full-suite run (panel not presented within 8 s, `ExportUITests.swift:47`); no class run is part of this plan 13-11 post-helper run (2026-12-09 Wed): Failed at `ExportUITests.swift:51`, filename field not found within 8 s. The failure hierarchy shows the panel was presented (`Browse View (Picker)`, bar `FullDocumentManagerViewControllerNavigationBar` with `DOCPicker.actionButton`) as a folder browser with no `DOCPicker.filenameTextField`: the same variant 13-10 saw under pl_PL. Not timing (the panel was on screen), so a longer wait on the field alone would not fix it. | fix in test (13-11): wait up to 20 s for the picker bar by identifier instead of the filename field; keep `swipeDown(velocity: .fast)`; new assertion that the bar disappears after the swipe (proves the dismissal) | 5/5 isolated (r1 to r5 Passed, 2026-12-09) | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-01-ExportUITests.test_export_dismissWithoutSaving_showsNoFailureAlert-r1.json` to `-r3.json`; 13-11: post-helper `evidence/13-11-ExportUITests.test_export_dismissWithoutSaving_showsNoFailureAlert-posthelper.json` (Failed); post-fix `13-11-ExportUITests.test_export_dismissWithoutSaving_showsNoFailureAlert-r1.json` to `-r5.json` |
| HistoryUnitDisplayUITests/test_unitSwitch_reRendersSubtitle() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | Passed 3 of 3 isolated; no failure evidence on this date 13-11 post-helper run (2026-12-09 Wed): Passed; still not reproduced. The extended DEBUG defaults reset (13-11 Task 2) removes the leaked dp_* keys that could carry between tests. | not reproduced: no code change; fresh isolated passes recorded | 5/5 isolated (r1 to r5 Passed, 2026-12-09) | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-01-HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle-r1.json` to `-r3.json`; 13-11: post-helper `evidence/13-11-HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle-posthelper.json` (Passed); `13-11-HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle-r1.json` to `-r5.json` |
| HistoryInteractionUITests/test_segmentSwitch_alternatingDirection_endsInCorrectState() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | DL-T07 watch row. Passed 3 of 3 isolated and in the class run (11th of 18) 13-11 post-helper run (2026-12-09 Wed): Passed; still not reproduced. | not reproduced (watch row): no code change; fresh isolated passes recorded | 5/5 isolated (r1 to r5 Passed, 2026-12-09) + class run Passed (18 of 18, `13-11-HistoryInteractionUITests-class-r1.json`) | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-01-HistoryInteractionUITests.test_segmentSwitch_alternatingDirection_endsInCorrectState-r1.json` to `-r3.json`; class run `13-01-HistoryInteractionUITests-class-r1.json`; 13-11: post-helper `evidence/13-11-HistoryInteractionUITests.test_segmentSwitch_alternatingDirection_endsInCorrectState-posthelper.json` (Passed); `13-11-HistoryInteractionUITests.test_segmentSwitch_alternatingDirection_endsInCorrectState-r1.json` to `-r5.json` |
| InsightsUITests/test_heroCard_holdsHeight_whenSwitchingToAllTimeScope() | — | — | — | removed | removed in 2370b520 (plan 0046) | none (D-18: DL-T01 closed) | — | — |
| SheetDismissTabSwitchUITests/test_sheetCancelThenTabSwitch_cycle_staysNavigable_recordsFrameDeltas() | P (2026-12-10 Thu) | P (2026-12-10 Thu) | P (2026-12-10 Thu) | not reproduced | D1 simulator crash (was gated by `skipUnlessFlashHarnessEnabled()`). 13-15: guard calls removed in the working tree, then five isolated runs by explicit `Class/method()` id (never a class selector), r1 to r5 all Passed, no crash, no failure attachment; the Liquid Glass crash of Phase 09 did not recur on iPhone 18 Pro, iOS 27.2 | unskip (13-15): both guard calls, the private `skipUnlessFlashHarnessEnabled()` helper and the guard doc-comment text removed; build without warnings | 5/5 isolated (r1 to r5 Passed, 2026-12-10) | iPhone 18 Pro, Passed x5, `build/p13/summaries/13-15-SheetDismissTabSwitchUITests.test_sheetCancelThenTabSwitch_cycle_staysNavigable_recordsFrameDeltas-r1.json` to `-r5.json` |
| SheetDismissTabSwitchUITests/test_sheetCancelThenTabSwitch_emptyStore_recordsFrameDeltas() | P (2026-12-10 Thu) | P (2026-12-10 Thu) | P (2026-12-10 Thu) | not reproduced | D1 simulator crash (was gated by `skipUnlessFlashHarnessEnabled()`). 13-15: guard calls removed in the working tree, then five isolated runs by explicit `Class/method()` id (never a class selector), r1 to r5 all Passed, no crash, no failure attachment; the Liquid Glass crash of Phase 09 did not recur on iPhone 18 Pro, iOS 27.2 | unskip (13-15): both guard calls, the private `skipUnlessFlashHarnessEnabled()` helper and the guard doc-comment text removed; build without warnings | 5/5 isolated (r1 to r5 Passed, 2026-12-10) | iPhone 18 Pro, Passed x5, `build/p13/summaries/13-15-SheetDismissTabSwitchUITests.test_sheetCancelThenTabSwitch_emptyStore_recordsFrameDeltas-r1.json` to `-r5.json` |
| EditDrinkAccessibilityAuditUITests/test_editDrink_dark_hasNoAuditIssues() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | No issue in 3 runs (green in the class inventory too). The D-01 "Price contrast in dark" finding did not appear under the Polish baseline on this date. Lead kept, unconfirmed (A3): the Price `TextField` placeholder in `PriceCurrencySection` on `brandRowBackground` | not reproduced (keep the row; if it recurs, read the audit element first, then D-09 checkpoint) | — | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-02-EditDrinkAccessibilityAuditUITests.test_editDrink_dark_hasNoAuditIssues-r1.json` to `-r3.json` |
| EditDrinkAccessibilityAuditUITests/test_editDrink_ax5_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (product) | Same two issues in all three runs (`test-details`, line 51): `screen=Edit Drink variant=ax5 type=dynamicType element=Volume`; `screen=Edit Drink variant=ax5 type=textClipped element=Volume`. D11-29 log: `ignored=0 tabBarFound=false`. No failure screenshot attached (`--only-failures` export: manifest only). Lead: the Volume picker of the shared `DrinkServingSection`, which at AX5 renders as a system Form picker row (`.navigationLink`); Add Drink step 2 AX5 already exempts the same key under D11-28, Edit Drink passes no exemption | exemption candidate (D-10): system-rendered Form picker row, D11-28 family on a second screen; alternative product fix (D-09): change the AX5 layout of `DrinkServingSection`. Owner decides at the D-09 checkpoint; **narrowed exemption D13-05 (13-14)** | still red by owner decision (13-13): app rows shipped, same two keys; exemption D13-05 goes to 13-14 (`evidence/13-13-EditDrinkAccessibilityAuditUITests.ax5-final.json`); 3/3 (13-14, 2026-12-10; `13-14-EditDrinkAccessibilityAuditUITests.test_editDrink_ax5_hasNoAuditIssues-r1.json` to `-r3.json`), 2 exempted reports per run | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-EditDrinkAccessibilityAuditUITests.test_editDrink_ax5_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/EditDrinkAccessibilityAuditUITests.test_editDrink_ax5_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| SettingsAccessibilityAuditUITests/test_settings_standard_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | locale-dependent (V2; owner reclassified 2026-12-11, UAT test 3) | Same single issue in all three runs (line 45): `screen=Settings variant=standard type=contrast element=none#type=nil`. D11-29 log: `ignored=0 tabBarFound=true`. The method passes only `ignoreTabBarOccludedContent` and does not opt into `ignoreTabBarElementlessContrast` (D11-31). No failure screenshot attached. Lead: an element-less contrast somewhere on Settings with the tab bar shown; the owning control is not known yet | product fix (D-09): localize the element first (swap one control at a time, as plan 0048 did for onboarding); exemption candidate (D-10) only if localization shows a system-owned element; **locale-dependent, no exemption (V2)** | Passed post-helper (13-12) and in `13-14-SettingsAccessibilityAuditUITests-class-r1.json` | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-SettingsAccessibilityAuditUITests.test_settings_standard_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/SettingsAccessibilityAuditUITests.test_settings_standard_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| SettingsAccessibilityAuditUITests/test_settings_dark_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | locale-dependent (V2; owner reclassified 2026-12-11, UAT test 3) | Same single issue in all three runs (line 52): `screen=Settings variant=dark type=contrast element=none#type=nil`. D11-29 log: `ignored=0 tabBarFound=true`. No D11-31 opt-in. No failure screenshot attached. Same lead as the standard variant | product fix (D-09): same localization as the standard variant (one defect, V2); **locale-dependent, no exemption (V2)** | Passed post-helper (13-12) and in `13-14-SettingsAccessibilityAuditUITests-class-r1.json` | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-SettingsAccessibilityAuditUITests.test_settings_dark_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/SettingsAccessibilityAuditUITests.test_settings_dark_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| SettingsAccessibilityAuditUITests/test_settings_ax5_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (product) | Same single issue in all three runs (line 61): `screen=Settings variant=ax5 type=contrast element=none#type=nil`. D11-29 log: `ignored=0 tabBarFound=true`. No D11-31 opt-in; no `dynamicType`/`textClipped` issue on the Preferences pickers in this class (the D0043-4 keys are exempted only in `SettingsDynamicTypeUITests`). No failure screenshot attached | product fix (D-09): same localization as the standard variant (one defect, V2); **narrowed exemption D13-01 (13-14)** | 3/3 (13-14, 2026-12-10; `13-14-SettingsAccessibilityAuditUITests.test_settings_ax5_hasNoAuditIssues-r1.json` to `-r3.json`), 1 ignored issue per run | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-SettingsAccessibilityAuditUITests.test_settings_ax5_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/SettingsAccessibilityAuditUITests.test_settings_ax5_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| HistoryAccessibilityAuditUITests/test_historyCalendar_standard_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (product) | Same three issues in all three runs (line 94): `screen=HistoryCalendar variant=standard type=dynamicType element=Today`; `… type=dynamicType element=std`; `… type=dynamicType element=<selected-day summary text: drink count and std total>`. D11-29 and D11-31 logs: `ignored=0 tabBarFound=true`. 32 further `dynamicType` issues per run (the 31 day cells and the month header) are exempted as `UICalendarView day cell` and logged. No failure screenshot attached. Lead: the app-owned texts of the calendar-mode day detail (day header and summary row) use a fixed or non-scaling font | product fix (D-09): app-owned texts; make them scale with Dynamic Type; **test change (13-14, owner): `dynamicType` audited with the rows at the top, no exemption** | partial fix (13-13): day header keys gone, still red on the 4 row texts by owner decision; rest goes to 13-14 (`evidence/13-13-HistoryCalendar.standard-postfix.json`); same failure post-helper (valid for 13-14 class run r1 only, before the test change): exactly the 4 known keys `Bottle`, `2.0`, `std`, `500 ml · 5.0% · 12:00 PM`; **3/3** after the 13-14 test change (2026-12-10; class runs `13-14-HistoryAccessibilityAuditUITests-narrow-r1.json` to `-r3.json`, 7/7 each) | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-HistoryAccessibilityAuditUITests.test_historyCalendar_standard_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/HistoryAccessibilityAuditUITests.test_historyCalendar_standard_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| HistorySearchAccessibilityAuditUITests/test_historySearch_active_ax5_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (product) | Same single issue in all three runs (line 51): `screen=HistorySearch variant=ax5 type=contrast element=Check the spelling or try a new search.` D11-29 and D11-31 logs: `ignored=0 tabBarFound=true`; one `textClipped` on `history.search.field` is exempted as native search field text. No failure screenshot attached. Lead: the description of the app-owned no-results `ContentUnavailableView` in `HistorySearchResultsQueryView` (`history.search.noResults.description`), which already sets `Color.dpSecondaryText`; at AX5 the rendered contrast is still too low (style override or ink on the Frost tint, unconfirmed) | product fix (D-09): app-owned element; **D11-31 opt-in removed (13-14)** | 3/3 isolated (r1 to r3 Passed, 2026-12-10; `13-13-HistorySearchAccessibilityAuditUITests.test_historySearch_active_ax5_hasNoAuditIssues-r1.json` to `-r3.json`); 3/3 again without D11-31 (13-14; `13-14-HistorySearchAccessibilityAuditUITests.test_historySearch_active_ax5_hasNoAuditIssues-r1.json` to `-r3.json`) | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-HistorySearchAccessibilityAuditUITests.test_historySearch_active_ax5_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/HistorySearchAccessibilityAuditUITests.test_historySearch_active_ax5_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| HistorySearchAccessibilityAuditUITests/test_historySearch_active_standard_hasNoAuditIssues() | F (2026-12-10 Thu) | F (2026-12-10 Thu) | F (2026-12-10 Thu) | deterministic defect (product) | **New in 13-14, regression from 13-13** (green in the 13-01 class run): `screen=HistorySearch variant=standard type=contrast element=No Results for “zz”`. `.font(nil)` at regular sizes drops the system title style, see "V4 regression" below | product fix: `.title2.bold()` at every size (two earlier fixes reverted) | fixed (13-14): 3/3, `13-14-HistorySearchAccessibilityAuditUITests-titlefix-r10.json` to `-r12.json`; not a known-failure row | iPhone 18 Pro: `13-14-HistorySearchAccessibilityAuditUITests-class-r1.json`, `evidence/13-14-HistorySearch.standard-repeat.json`, `13-14-HistorySearchAccessibilityAuditUITests-class-r2.json` |
| DashboardAccessibilityAuditUITests/test_home_dark_hasNoAuditIssues() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | No issue in 3 runs. The method does not opt into D11-31, so no element-less contrast was found on Today dark (not over limit) | not reproduced (keep the row) | — | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-02-DashboardAccessibilityAuditUITests.test_home_dark_hasNoAuditIssues-r1.json` to `-r3.json` |
| DashboardOverLimitAccessibilityAuditUITests/test_home_dark_overLimit_hasNoAuditIssues() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | Passed 3 of 3, but only through the D11-31 opt-in: every run logs `Accessibility audit ignored count (D11-31 / DL-O21): screen=Today variant=dark-overLimit ignored=1 tabBarFound=true` and the ignored issue `type=contrast element=none#type=nil` (tab bar shown). Without the opt-in this would be the same element-less contrast family as Settings | D-12 narrowing candidate: localize the element-less contrast on Today over limit; if fixed at the source, remove `ignoreTabBarElementlessContrast` from this method | — | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-02-DashboardOverLimitAccessibilityAuditUITests.test_home_dark_overLimit_hasNoAuditIssues-r1.json` to `-r3.json` |

### Visual defects for plan 13-12

One entry per distinct defect (same type and element key), from the 13-02 rows above. All evidence
2026-12-08, iPhone 18 Pro, Polish baseline.

- **V1** — Edit Drink AX5, `dynamicType` + `textClipped` on `Volume` (system Form picker row of
  `DrinkServingSection`, D11-28 family). Rows: `EditDrinkAccessibilityAuditUITests/test_editDrink_ax5_hasNoAuditIssues()`.
  Candidate: exemption (D-10, extend D11-28 to Edit Drink) or product fix (D-09, AX5 layout). Owner checkpoint.
- **V2** — Settings, `contrast` on `none#type=nil` in standard, dark and AX5 (element-less, tab bar shown,
  no D11-31 opt-in). Rows: `SettingsAccessibilityAuditUITests/test_settings_standard_hasNoAuditIssues()`,
  `…/test_settings_dark_hasNoAuditIssues()`, `…/test_settings_ax5_hasNoAuditIssues()`. Candidate: product
  fix (D-09) after localizing the control; exemption (D-10) only with evidence of a system-owned element.
- **V3** — History calendar standard, `dynamicType` on the app-owned calendar-mode day texts (`Today`,
  `std`, the selected-day summary text). Rows: `HistoryAccessibilityAuditUITests/test_historyCalendar_standard_hasNoAuditIssues()`.
  Candidate: product fix (D-09).
- **V4** — History search AX5, `contrast` on the no-results description (`Check the spelling or try a new
  search.`, app-owned `ContentUnavailableView`). Rows: `HistorySearchAccessibilityAuditUITests/test_historySearch_active_ax5_hasNoAuditIssues()`.
  Candidate: product fix (D-09).
- **V5** — Today dark over limit, element-less `contrast` on `none#type=nil`, ignored under D11-31
  (`ignored=1` in each of 3 runs). Rows: `DashboardOverLimitAccessibilityAuditUITests/test_home_dark_overLimit_hasNoAuditIssues()`.
  Candidate: D-12 narrowing (localize and fix at the source, then remove the opt-in). Awaits owner decision.
- **V6** — Insights, element-less `contrast` under D11-31 (`InsightsAccessibilityAuditUITests` opts in at
  lines 51 and 61). Green in the 13-01 class inventory; not re-run in plan 13-02, so its ignored count is
  not measured here. Candidate: D-12 narrowing. Decision-only item; awaits owner decision.
- **V7** — Settings AX5 picker exemption D0043-4 in `SettingsDynamicTypeUITests` (provisional
  `dynamicType`/`textClipped` exemption on the five Preferences picker labels and `none#type=nil`).
  Not an audit-class failure in this plan. Candidate: owner decision under D-10/D-11 (keep as a D13-xx
  exemption or remove). Decision-only item.
- **V8** (watch, not reproduced) — Edit Drink dark Price contrast (D-01). No issue in 3 runs on
  2026-12-08. Row: `EditDrinkAccessibilityAuditUITests/test_editDrink_dark_hasNoAuditIssues()`. No checkpoint
  needed unless it recurs.


### HistoryInteractionUITests class run (D-06 order check)

Run 2026-12-08 (Tuesday), one MCP call with the class selector, iPhone 18 Pro, result Passed (18 passed,
0 failed; `13-01-HistoryInteractionUITests-class-r1.json`). Execution order from the bundle
(`test-details` start times; alphabetical, which differs from the MCP result list order):

1. test_allDataOutsideInitialWindow_recoversToRows() — Passed
2. test_calendar_selectsTodayInitially_andNeverDeselects() — Passed
3. test_calendar_todayButton_returnsFromEarlierMonth() — Passed
4. test_contextMenuDelete_removesEvent() — Passed
5. test_contextMenuLogAgain_addsEvent() — Passed
6. test_editCategoryChange_persists() — Passed (crashes 3 of 3 in isolation)
7. test_editCustomNameAndNotes_persist() — Passed
8. test_rowHitTarget_meetsMinimumHeight() — Passed
9. test_rowTopEdge_isTappable_opensEditor() — Passed
10. test_scrollToBottom_loadsOlderEntries() — Passed
11. test_segmentSwitch_alternatingDirection_endsInCorrectState() — Passed
12. test_segmentSwitch_rapidRepeatedTaps_endsInCorrectState() — Passed
13. test_segmentSwitch_rapidTapsEndingOnCalendar_showsCalendar() — Passed
14. test_segmentSwitch_swapsContentImmediately() — Passed
15. test_segmentSwitch_togglesListAndCalendar() — Passed
16. test_segmentSwitch_withEmptyState_transitionsCorrectly() — Passed
17. test_segmentSwitch_withManyEvents_endsInCorrectState() — Passed
18. test_tapCalendarDay_revealsDayDetail() — Passed

## Deferred observations

- 2026-12-08: the result bundle at the MCP `xcresultBundlePath` (a temp copy) is sometimes never
  finalized (no `Info.plist`, only `Data` and `Staging`, while the scheme's code coverage is written),
  so `xcresulttool` cannot open it. The bundle with the same name under the project's DerivedData
  `Logs/Test/` folder is finalized; every summary in this plan was read from the temp copy when it was
  finalized and from the DerivedData copy otherwise. Later plans should use the same fallback.
- 2026-12-08: before the fallback was found, the AddDrinkTypeList test was run a fourth time (also
  Failed, same message). Its summary is kept as non-series evidence in
  `build/p13/summaries/evidence/`; the counted runs r1 to r3 are the first three calls.
- 2026-12-08: no failure screenshot was attached to any failing bundle in this plan
  (`export attachments --only-failures` returned only a manifest). Failures were classified from the
  `test-details` failure messages, the `activities` step trail and, for the crash, the simulator crash
  reports.
- 2026-12-08: `test_editCategoryChange_persists()` crashes on a fresh isolated launch but passes after
  five other History tests in the class run. This is order dependence in the inverse direction to D-06
  (the class run hides the defect). The full-run passes recorded in Phase 11 are consistent with this.
- 2026-12-08: the Task 3 read-first file `.planning/phases/11-ios-27-release-verification/11-EVIDENCE.md`
  does not exist at that path (the Phase 11 directory appears to be archived); RESEARCH quotes its
  relevant lines, which were used instead.
- 2026-12-09 (13-10): under `(pl)` / `pl_PL` the History row and header keep dot decimals
  (`Today, 1 drink · 2.0 std`; row `Bottle, 500 ml, 5.0 percent ABV, 2.0 std, logged at 19:27`): the
  app formats these numbers with a dot regardless of locale. App output, not fixed here; see
  `.planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md`.
- 2026-12-09 (13-10): on the second Polish export run the out-of-process document picker opened as
  a folder browser (`Browse View (Picker)`, "Na moim iPhonie") with no `DOCPicker.filenameTextField`
  in the hierarchy; its bar still had `FullDocumentManagerViewControllerNavigationBar` and the last
  button `DOCPicker.actionButton` ("Zachowaj"). The test now waits for the bar by identifier and checks
  the filename field only when shown. The failed series (r1 Passed, r2 Failed) moved to
  `build/p13/summaries/superseded/`; the counted series restarted at r1.
- 2026-12-09 (13-11, D-06): `UITestSeed.resetTransientDefaults()` (DEBUG, behind `guard isActive`)
  now also removes `AppStorageKeys.colorScheme`, `reminderHour`, `reminderMinute` and
  `pendingAddDrink`. No candidate key is excluded: no UI test that launches the app more than once
  (LaunchHandoff, DeveloperMenu, WeeklySummaryTap, OnboardingFlow, OnboardingLocaleDefault,
  UIKitTabShell) reads one of these keys, and the only UI-test use (`-dp_color_scheme system` in
  `AccessibilityAuditSupport`) is a launch argument, which lives in the argument domain that
  `removeObject(forKey:)` does not touch. Proof: class runs `13-11-SettingsUITests-class-r1.json`
  (9 Passed; the appearance test reads the start value and still toggles) and
  `13-11-ReminderSettingsUITests-class-r1.json` (2 Passed). No unit suite covers `UITestSeed`.
- 2026-12-09 (13-11): the Export dismiss post-helper failure was the folder-browser variant of the
  save panel (no `DOCPicker.filenameTextField`), not a slow presentation; the test now waits for the
  picker bar and asserts the swipe dismisses it.

## Helper migration regression (D-13)

Class runs after a test file moves onto `XCUIApplication.dpMake()` (app pinned to `(en)` / `en_US`)
and, for week math, `UITestCalendar.app`. One row per class run, iPhone 18 Pro (iOS 27.2 simulator).
A red run on a baseline Triage row is marked "same failure post-helper" on that row; any other red
run is fixed in the plan that migrated the file. Plans 13-04 to 13-09 append to this table.

| plan | class | result | side effects fixed | summary file |
|------|-------|--------|--------------------|--------------|
| 13-03 | OnboardingLocaleDefaultUITests | Passed (2 passed, 0 failed) | none (en_US gives "US fl oz", de_DE override gives "Millilitres") | `13-03-OnboardingLocaleDefaultUITests-class-r1.json` |
| 13-03 | InsightsAccessibilityAuditUITests | Passed (4 passed, 0 failed) | none | `13-03-InsightsAccessibilityAuditUITests-class-r1.json` |
| 13-03 | InsightsChartAccessibilityUITests | Passed (3 passed, 0 failed) | none | `13-03-InsightsChartAccessibilityUITests-class-r1.json` |
| 13-03 | InsightsStreakUITests | Passed (1 passed, 0 failed) | none | `13-03-InsightsStreakUITests-class-r1.json` |
| 13-03 | InsightsDrinkFreeDaysUITests | Passed (1 passed, 0 failed) | none | `13-03-InsightsDrinkFreeDaysUITests-class-r1.json` |
| 13-04 | OnboardingFlowUITests | Passed (7 passed, 0 failed) | none (no test asserts a unit, clock or week-start value on the en_US onboarding path) | `13-04-OnboardingFlowUITests-class-r1.json` |
| 13-04 | OnboardingWeeklySummaryUITests | Passed (1 passed, 0 failed) | none | `13-04-OnboardingWeeklySummaryUITests-class-r1.json` |
| 13-04 | OnboardingHealthStepUITests | Passed (1 passed, 0 failed) | none | `13-04-OnboardingHealthStepUITests-class-r1.json` |
| 13-05 | DashboardUITests | Passed (8 passed, 0 failed) | none (WHO and UK week rules, hero grams and tile counts hold under en_US; summary read from the DerivedData `Logs/Test` copy, the MCP temp bundle was not finalized) | `13-05-DashboardUITests-class-r1.json` |
| 13-05 | DashboardPercentRuleUITests | Passed (2 passed, 0 failed) | none (rounded percent text on the Today and 7-day gauge rows matches under en_US) | `13-05-DashboardPercentRuleUITests-class-r1.json` |
| 13-06 | AddDrinkFlowUITests | Passed (9 passed, 0 failed) | none (save, quantity, custom name and tab-return flows hold under en_US with the seeded metric profile) | `13-06-AddDrinkFlowUITests-class-r1.json` |
| 13-06 | VolumeServingUITests | Passed (2 passed, 0 failed) | none (both tests pass their own `-dp_uitest_unit`; Pint provenance and the imperial picker hold under en_US) | `13-06-VolumeServingUITests-class-r1.json` |
| 13-06 | CurrencyUITests | Passed (2 passed, 0 failed) | none (USD profile default, `EUR · €` menu option and Settings currency default hold under en_US; summary read from the DerivedData `Logs/Test` copy, the MCP temp bundle was not finalized) | `13-06-CurrencyUITests-class-r1.json` |
| 13-07 | SettingsUITests | Passed (9 passed, 0 failed) | none (the stored-appearance toggle, guideline persistence, unit switch and delete-all cancel hold under en_US; the helper adds no appearance argument) | `13-07-SettingsUITests-class-r1.json` |
| 13-07 | ExportUITests | Passed (5 passed, 0 failed) | none (the save panel presented in both panel tests, including `test_export_dismissWithoutSaving_showsNoFailureAlert()`, so its baseline row needs no "same failure post-helper" mark) | `13-07-ExportUITests-class-r1.json` |
| 13-08 | WeeklySummaryTapUITests | Passed (2 passed, 0 failed) | none (cold- and warm-launch Insights routing holds with both launches through the helper) | `13-08-WeeklySummaryTapUITests-class-r1.json` |
| 13-08 | DuplicateEditPersistenceUITests | Passed (2 passed, 0 failed) | none (duplicate identity and edit persistence hold under en_US) | `13-08-DuplicateEditPersistenceUITests-class-r1.json` |
| 13-09 | HistoryDaySectionsUITests | Passed (4 passed, 0 failed) | none (day header count and total, oldest-day header and empty state hold under en_US) | `13-09-HistoryDaySectionsUITests-class-r1.json` |
| 13-09 | EditVolumeIntegrityUITests | Passed (1 passed, 0 failed) | none (untouched edit keeps the stored 500 ml shown as fl oz; no assertion weakened; summary read from the DerivedData `Logs/Test` copy, the MCP temp bundle was not finalized) | `13-09-EditVolumeIntegrityUITests-class-r1.json` |

Migration complete: 0 bare initializers outside UITestLaunch.swift, 82 helper sites (13-09). Plans 13-08 and 13-09 ran together in one inline session (token budget); SheetDismissTabSwitchUITests and AccessibilityAuditUITests were migrated but not run.

## Polish-locale suite (D-13)

`PolishLocaleUITests` (`Features/Shell/`, launched with `XCUIApplication.dpMake(locale: .polish)`:
`(pl)` / `pl_PL`), class runs on iPhone 18 Pro (iOS 27.2 simulator).

Cancel label under (pl): English (probe passed; `build/p13/summaries/evidence/13-10-PolishLocaleUITests.test_addDrinkCancel-probe.json`). The test now matches it by position (`navigationBars["Add Drink"].buttons.element(boundBy: 0)`).

| test | r1 | r2 | r3 | note |
|------|----|----|----|------|
| test_export_underPolishLocale_savesThroughPanelByIdentifierAndPosition | Passed | Passed | Passed | picker bar by identifier, Save by last index; method series 3 of 3 also passed (`13-10-PolishLocaleUITests.test_export*-r1..r3`) |
| test_historyToday_underPolishLocale_showsHeaderAndRowTime | Passed | Passed | Passed | 24-hour time (`logged at 19:27`); dot decimals recorded under Deferred observations |
| test_historyCalendarToday_underPolishLocale_matchesByDayNumber | Passed | Passed | Passed | today cell matched by day number |
| test_onboarding_underPolishLocale_defaultsToMillilitres | Passed | Passed | Passed | pl_PL defaults to "Millilitres" |
| test_addDrinkCancel_underPolishLocale_dismissesSheet | Passed | Passed | Passed | position query |

Summaries: `13-10-PolishLocaleUITests-class-r1.json` to `-r3.json` (5 passed each).

### UIT-03 hierarchy probe

Captured 2026-12-09 on iPhone 18 Pro (iOS 27.2 simulator), app launched with `-dp_uitest YES -dp_onboarding_done YES`
and `(en)` / `en_US`, Add Drink opened from History, then Beer tapped. Xcode MCP `DeviceInteractionSynthesize`
refused the inline session ("Session not found"; the session tool requires a device-interaction subagent), so the
hierarchy was read by a one-off, uncommitted XCUITest probe that attached `app.debugDescription` and the bar
buttons (MCP gap, named here). Files: `build/p13/attach/13-10-hierarchy/` (git-ignored, seeded fixture only).

- Sheet grabber: identifier `none`, label system-provided, frame `{{151.0, 58.0}, {100.0, 24.0}}` (step 1 and step 2).
- Add Drink bar (`{{0.0, 78.0}, {402.0, 108.0}}`): one button, index 0, identifier empty, the cancel control (frame `{{20.0, 82.0}, {36.0, 36.0}}`).
- Step-2 bar ("Beer", `{{0.0, 78.0}, {402.0, 54.0}}`) button identifiers: `BackButton`, `drinkForm.confirm`.

## UIT-03 audit (D-14)

One row per grep pattern over `drinkpulseUITests` on the final 13-10 tree (`grep -rnF -- '<pattern>' drinkpulseUITests | wc -l`).
App alerts with English `String(localized:)` titles are app-owned and compliant; the only system alert is the
out-of-process replace confirmation, matched by position.

| pattern | matches | sites | UI owner | query kind | verdict |
|---------|---------|-------|----------|------------|---------|
| springboard | 0 | none | none | none | compliant |
| com.apple. | 0 | none | none | none | compliant |
| addUIInterruptionMonitor | 0 | none | none | none | compliant |
| activityViewController | 0 | none | none | none | compliant |
| UIActivity | 0 | none | none | none | compliant |
| .sheets[ | 0 | none | none | none | compliant |
| .dialogs[ | 0 | none | none | none | compliant |
| alerts[ | 12 | Settings/DeleteAllDataUITests.swift:30, Settings/DeleteAllDataUITests.swift:61, Settings/DeleteAllDataUITests.swift:78, Settings/DeleteAllDataUITests.swift:122, Settings/ExportUITests.swift:35, Settings/ExportUITests.swift:56, Settings/ExportUITests.swift:58, Settings/ExportUITests.swift:73, Settings/ExportUITests.swift:102, Settings/ExportUITests.swift:112, Settings/SettingsUITests.swift:220, Shell/PolishLocaleUITests.swift:63 | app alerts with English `String(localized:)` titles (Delete All Data?, Export complete, Export Failed, Import Failed, Import from DrinkControl); no system alert | app-owned English title | compliant |
| alerts.firstMatch | 3 | Settings/DeleteAllDataUITests.swift:38, Settings/ExportUITests.swift:166, Shell/PolishLocaleUITests.swift:133 | out-of-process replace-confirmation alert (Export, Polish suite) and app alert absence check (DeleteAllData) | position (buttons.element(boundBy: 0)) / existence only | compliant |
| DOCPicker | 4 | Settings/ExportUITests.swift:26, Settings/ExportUITests.swift:50, Settings/ExportUITests.swift:80, Shell/PolishLocaleUITests.swift:50 | out-of-process document picker | identifier | compliant |
| FullDocumentManagerViewControllerNavigationBar | 2 | Settings/ExportUITests.swift:153, Shell/PolishLocaleUITests.swift:47 | out-of-process document picker | identifier; Save by last index (position) | compliant |
| buttons["Cancel"] | 1 | Settings/SettingsUITests.swift:223 | app-owned alert button `action.cancel`; the 9 in-process system Add Drink Cancel sites were replaced in 13-10 | label (app-owned) ; Add Drink Cancel now position | fixed |
| buttons["OK"] | 2 | Settings/DeleteAllDataUITests.swift:64, Settings/DeleteAllDataUITests.swift:81 | app-owned alert button `action.ok` | label (app-owned) | compliant |
| buttons["Done"] | 11 | Settings/DeveloperMenuUITests.swift:20, Settings/DeveloperMenuUITests.swift:56, Shell/PolishLocaleUITests.swift:85, Shell/LaunchHandoffUITests.swift:31, Onboarding/OnboardingHealthStepUITests.swift:49, Onboarding/OnboardingWalk.swift:25, Onboarding/OnboardingDynamicTypeUITests.swift:86, Onboarding/OnboardingFlowUITests.swift:179, Onboarding/OnboardingFlowUITests.swift:209, Onboarding/OnboardingWeeklySummaryUITests.swift:52, Onboarding/OnboardingLocaleDefaultUITests.swift:53 | app-owned `onboarding.health.done` | label (app-owned) | compliant |
| keyboards | 6 | AddDrink/KeyboardDismissUITests.swift:65, AddDrink/KeyboardDismissUITests.swift:71, History/HistorySearchUITests.swift:107, History/EditKeyboardDismissUITests.swift:31, History/EditKeyboardDismissUITests.swift:37, History/HistoryAuditSystemControls.swift:20 | in-process system keyboard | existence only (firstMatch) | compliant |
| Sheet Grabber | 0 | none | in-process system sheet grabber; 2 label sites replaced in 13-10 | position (centred button above the sheet bar) | fixed |
| searchFields | 2 | AddDrink/AddDrinkTypeListUITests.swift:132, History/HistoryUITestElements.swift:41 | app search fields | identifier / firstMatch | compliant |
| .keys[ | 0 | none | none | none | compliant |
| pickerWheels | 6 | AddDrink/VolumeServingUITests.swift:54, AddDrink/AddDrinkPickerFilterUITests.swift:34, AddDrink/AddDrinkTypeListUITests.swift:69, AddDrink/AddDrinkTypeListUITests.swift:87, AddDrink/AddDrinkFlowUITests.swift:73, History/EditDrinkPushUITests.swift:72 | in-process system picker wheels of app pickers | position (element(boundBy:)) | compliant |
| datePickers | 1 | Onboarding/OnboardingFlowUITests.swift:150 | in-process system date picker | count only | compliant |
| menuItems | 0 | none | none | none | compliant |
| NSPredicate(format: "label | 93 | Insights/InsightsAccessibilityAuditUITests.swift:87, Insights/InsightsAccessibilityAuditUITests.swift:143, Insights/InsightsScrubUITests.swift:34, Insights/InsightsScrubUITests.swift:41, Insights/InsightsDynamicTypeUITests.swift:47, Insights/InsightsStreakUITests.swift:32, Insights/InsightsChartAccessibilityUITests.swift:38, Insights/InsightsChartAccessibilityUITests.swift:96, Insights/InsightsUITests.swift:148, Insights/InsightsUITests.swift:161, Insights/InsightsUITests.swift:167, Insights/InsightsUITests.swift:174, Insights/InsightsUITests.swift:200, Insights/InsightsUITests.swift:207, Insights/InsightsUITests.swift:213, Insights/InsightsUITests.swift:219, Insights/InsightsNavigationUITests.swift:54, Insights/InsightsNavigationUITests.swift:73, Insights/InsightsNavigationUITests.swift:91, Insights/InsightsDrinkFreeDaysUITests.swift:32, Settings/DeveloperMenuUITests.swift:30, Settings/DeleteAllDataUITests.swift:135, Settings/GuidelinePickerUITests.swift:98, Settings/GuidelinePickerUITests.swift:117, Settings/SettingsDynamicTypeUITests.swift:52, Settings/SettingsUITests.swift:40, Settings/SettingsUITests.swift:54, Settings/SettingsUITests.swift:69, Settings/SettingsUITests.swift:79, Settings/SettingsUITests.swift:90, Settings/SettingsUITests.swift:111, Settings/SettingsUITests.swift:135, Settings/SettingsUITests.swift:197, Settings/SettingsUITests.swift:200, Settings/SettingsUITests.swift:260, Shell/UIKitTabShellUITests.swift:104, Shell/AccessibilityAuditChartMarks.swift:36, Shell/PolishLocaleUITests.swift:95, Shell/AccessibilityAuditUITests.swift:118, Shell/ShellNavigationUITests.swift:121, Shell/PolishLocaleUITests+History.swift:11, Shell/PolishLocaleUITests+History.swift:17, Shell/PolishLocaleUITests+History.swift:42, Dashboard/DashboardAlcoholFreeUITests.swift:41, Dashboard/DashboardUITests.swift:66, Dashboard/DashboardUITests.swift:123, Dashboard/DashboardUITests.swift:153, Dashboard/DashboardDynamicTypeUITests.swift:25, Dashboard/ReduceMotionDashboardUITests.swift:35, Dashboard/DashboardPercentRuleUITests.swift:56, AddDrink/VolumeServingUITests.swift:71, AddDrink/VolumeServingUITests.swift:90, AddDrink/CustomNameAutocompleteUITests.swift:51, AddDrink/CurrencyUITests.swift:48, AddDrink/HealthWriteHooksUITests.swift:234, AddDrink/HealthWriteHooksUITests.swift:238, AddDrink/AddDrinkTypeListUITests.swift:81, AddDrink/AddDrinkFlowUITests.swift:260, History/HistoryDaySectionsUITests.swift:36, History/HistoryDaySectionsUITests.swift:48, History/EditDrinkAccessibilityAuditUITests.swift:26, History/EditDrinkPushUITests.swift:157, History/EditDrinkPushUITests.swift:161, History/ReduceMotionHistoryUITests.swift:50, History/ReduceMotionHistoryUITests.swift:54, History/HistoryInteractionUITests+Helpers.swift:15, History/HistoryInteractionUITests+Helpers.swift:20, History/HistoryInteractionUITests+Helpers.swift:43, History/HistoryInteractionUITests+Helpers.swift:55, History/ContextMenuDeleteConfirmationUITests.swift:29, History/ContextMenuDeleteConfirmationUITests.swift:33, History/HistorySwipeActionsUITests.swift:34, History/HistorySwipeActionsUITests.swift:38, History/EditDeleteConfirmationUITests.swift:29, History/EditDeleteConfirmationUITests.swift:33, History/WrongRowContextMenuTargetUITests.swift:23, History/HistorySearchUITests.swift:63, History/EditVolumeIntegrityUITests.swift:69, History/EditKeyboardDismissUITests.swift:62, History/HistoryDynamicTypeUITests.swift:37, History/HistoryUnitDisplayUITests.swift:55, History/HistoryUnitDisplayUITests.swift:66, History/DuplicateEditPersistenceUITests.swift:29, History/DuplicateEditPersistenceUITests.swift:42, History/DuplicateEditPersistenceUITests.swift:45, History/DuplicateEditPersistenceUITests.swift:76, History/DuplicateEditPersistenceUITests.swift:80, Onboarding/OnboardingHealthStepUITests.swift:43, Onboarding/OnboardingFlowUITests.swift:85, Onboarding/OnboardingFlowUITests.swift:94, Onboarding/OnboardingFlowUITests.swift:151, Onboarding/OnboardingFlowUITests.swift:217, Onboarding/OnboardingLocaleDefaultUITests.swift:72 | app-owned content (rows, headers, tiles, picker labels); no system-UI token on these lines (held-out check 2 = 0) | label predicate on app content | compliant |

### UIT-03 label-query sites (D-14)

One row per match of the generic system-control-word query
(`grep -rnE '\["(Cancel|Done|OK|Back|Close|Delete|Edit|Save|Search|Clear text|Sheet Grabber|Dismiss|Select|Paste|Copy|Share|More|Return|Next|Continue|Open|Allow|Don.t Allow)"\]' drinkpulseUITests`)
on the final tree. Every remaining match is an app-owned English label.

| site | query | source evidence | UI owner | query kind | verdict |
|------|-------|-----------------|----------|------------|---------|
| drinkpulseUITests/Features/Settings/DeveloperMenuUITests.swift:20 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Settings/DeveloperMenuUITests.swift:56 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Settings/DeleteAllDataUITests.swift:64 | error.buttons["OK"] | `DeleteAllDataSection.swift:42`/`:53` `action.ok` (alert button) | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Settings/DeleteAllDataUITests.swift:81 | warning.buttons["OK"] | `DeleteAllDataSection.swift:42`/`:53` `action.ok` (alert button) | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Settings/SettingsUITests.swift:223 | alert.buttons["Cancel"] | `DeleteAllDataSection.swift:31` `action.cancel` (alert button) | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Shell/PolishLocaleUITests.swift:80 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Shell/PolishLocaleUITests.swift:85 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Shell/LaunchHandoffUITests.swift:31 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/AddDrink/HealthWriteHooksUITests.swift:79 | app.buttons["Delete"] | `HistoryRowActions.swift:38` `action.delete` (row context menu) | app-owned English string | label | compliant |
| drinkpulseUITests/Features/History/HistoryInteractionUITests+DirectionalTransition.swift:98 | app.buttons["Delete"] | `HistoryRowActions.swift:38` `action.delete` (row context menu) | app-owned English string | label | compliant |
| drinkpulseUITests/Features/History/ContextMenuDeleteConfirmationUITests.swift:63 | app.buttons["Delete"] | `HistoryRowActions.swift:38` `action.delete` (row context menu) | app-owned English string | label | compliant |
| drinkpulseUITests/Features/History/ContextMenuDeleteConfirmationUITests.swift:83 | app.buttons["Delete"] | `HistoryRowActions.swift:38` `action.delete` (row context menu) | app-owned English string | label | compliant |
| drinkpulseUITests/Features/History/HistorySwipeActionsUITests.swift:151 | app.buttons["Delete"] | `HistoryRowActions.swift:38` `action.delete` (row context menu) | app-owned English string | label | compliant |
| drinkpulseUITests/Features/History/WrongRowContextMenuTargetUITests.swift:71 | app.buttons["Delete"] | `HistoryRowActions.swift:38` `action.delete` (row context menu) | app-owned English string | label | compliant |
| drinkpulseUITests/Features/History/HistoryInteractionUITests.swift:148 | app.buttons["Delete"] | `HistoryRowActions.swift:38` `action.delete` (row context menu) | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingHealthStepUITests.swift:21 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingHealthStepUITests.swift:26 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingHealthStepUITests.swift:49 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingWalk.swift:25 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingDynamicTypeUITests.swift:63 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingDynamicTypeUITests.swift:74 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingDynamicTypeUITests.swift:86 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingDynamicTypeUITests.swift:98 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingDynamicTypeUITests.swift:99 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingDynamicTypeUITests.swift:102 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:14 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:20 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:41 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:45 | app.buttons["Back"] | `OnboardingHeader.swift:43` `onboarding.back` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:55 | app.buttons["Back"] | `OnboardingHeader.swift:43` `onboarding.back` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:64 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:70 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:107 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:135 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:138 | app.buttons["Back"] | `OnboardingHeader.swift:43` `onboarding.back` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:156 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:179 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingFlowUITests.swift:209 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingWeeklySummaryUITests.swift:21 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingWeeklySummaryUITests.swift:26 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingWeeklySummaryUITests.swift:52 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingLocaleDefaultUITests.swift:43 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingLocaleDefaultUITests.swift:48 | app.buttons["Continue"] | `ProfileStep.swift:17`, `GuidelineStep.swift:13` `onboarding.step.continue` | app-owned English string | label | compliant |
| drinkpulseUITests/Features/Onboarding/OnboardingLocaleDefaultUITests.swift:53 | app.buttons["Done"] | `HealthStep.swift:33` `onboarding.health.done` | app-owned English string | label | compliant |

Fixed in 13-10 (no longer label queries, so not in the table): Add Drink cancel (`DrinkTypeListView.swift:82`
`Button(role: .cancel)`, in-process system-provided label) at ShellNavigationUITests (3 sites),
AddDrinkDragIndicatorUITests, AddDrinkFlowUITests, AddDrinkDynamicTypeUITests and SheetDismissTabSwitchUITests,
now `addDrinkCancelButton` / `sheetBar.buttons.element(boundBy: 0)` (position); the step-2 "no Cancel" checks in
AddDrinkFlowUITests and AddDrinkDynamicTypeUITests, now an identifier-set check (`BackButton`, `drinkForm.confirm`);
the sheet grabber at AddDrinkDragIndicatorUITests and AddDrinkFlowUITests, now `waitForSheetGrabber(above:)`
(position: centred button above the sheet bar) in `AddDrink/AddDrinkSheetQueries.swift`.

The VoiceOver utterance check in `ShellNavigationUITests` (`localizedCaseInsensitiveContains("Cancel")` on spoken
output) is not a query: speech label, app language English.

Held-out checks: `springboard` plus `addUIInterruptionMonitor` matches = 0; lines with a system-UI token
(`DOCPicker`, `FullDocumentManagerViewControllerNavigationBar`, `springboard`) and a label predicate = 0.

### 13-10 class runs after the query changes

| class | result | summary file |
|-------|--------|--------------|
| AddDrinkFlowUITests | Passed (9 passed, 0 failed) | `13-10-AddDrinkFlowUITests-class-r1.json` |
| AddDrinkDragIndicatorUITests | Passed (1 passed, 0 failed) | `13-10-AddDrinkDragIndicatorUITests-class-r1.json` |
| AddDrinkDynamicTypeUITests | Passed (2 passed, 0 failed) | `13-10-AddDrinkDynamicTypeUITests-class-r1.json` |
| ShellNavigationUITests | Passed (6 passed, 0 failed; VoiceOver test ran, not skipped) | `13-10-ShellNavigationUITests-class-r1.json` |

SheetDismissTabSwitchUITests (D1) got the one-line query change and was not run (its runs belong to plan 13-15).

Grabber wait switched to `XCTNSPredicateExpectation` + `XCTWaiter().wait(for:timeout:)` (2026-12-09, after the 13-10
review; it compiles with zero warnings under Swift 6, so the earlier isolation rationale for a deadline loop was wrong):

| class | run | result | note | summary file |
|-------|-----|--------|------|--------------|
| AddDrinkDragIndicatorUITests | r2 | Passed (1 passed) | waiter version | `13-10-AddDrinkDragIndicatorUITests-class-r2.json` |
| AddDrinkFlowUITests | r2 | Failed (8 passed, 1 failed) | `test_addDrinkSheet_showsDragIndicator_onBothSteps`: step-2 wait had `timeout: 1`; the waiter evaluated the predicate once, while the "Beer" bar was briefly unresolved (existence retries in the activity log); defect of this change, not a baseline failure | `13-10-AddDrinkFlowUITests-class-r2.json` |
| AddDrinkFlowUITests | r3 | Passed (9 passed) | step-2 wait uses the default 5 s | `13-10-AddDrinkFlowUITests-class-r3.json` |

## Visual defect decisions (D-09)

Plan 13-12, 2026-12-10 (Thursday), iPhone 18 Pro, iOS 27.2, English launch helper (post-helper). V-ids follow
the list in `### Visual defects for plan 13-12` above (the ledger order, not the plan's example order: the plan's
"V1 Edit Drink dark Price" is V8 here). Post-helper single runs: `build/p13/summaries/evidence/13-12-<Class>.<method>-posthelper.json`.
Elimination experiments: `…-exp-<name>.json` in the same folder (local, uncommitted source changes, each reverted
before the next run). Renders and screenshots: `build/p13/previews/` (local only).

Evidence method:

- Issue element, frame and description: a temporary, uncommitted probe inside `assertNoAuditIssues` attached a
  screenshot, `app.debugDescription` and, per issue, `auditType`, element key, element frame, `compactDescription`
  and `detailedDescription` (attachments only; no pass/fail change). Exported with `xcresulttool export attachments`
  to `build/p13/attach/13-12-<name>/`. Removed before commit.
- MCP gap: `DeviceInteractionStartWorkspaceSession` opened a session, but `DeviceInteractionSynthesize` answered
  "Session not found" for it (the session asks for a separate device-interaction subagent); the session was closed
  with `DeviceInteractionEndSession`. Screenshots and hierarchies therefore come from the probe above (XCUITest
  `app.screenshot()` and `app.debugDescription`), as the plan's fallback allows.
- Contrast: WCAG 2 ratio from saved PNG pixels (`python3 -I`, zlib PNG decode; background = most frequent pixel
  in the box, foreground = the pixel farthest from it in luminance), run only on files under `build/p13/`.
  The peak-pixel method gives an upper bound for anti-aliased text.
- Apple sources (Xcode MCP `DocumentationSearch`): `XCUIAccessibilityAuditType` (audit types `contrast`,
  `dynamicType`, `textClipped`); `XCUIAccessibilityAuditIssue` (`compactDescription`, `detailedDescription`);
  HIG Accessibility > Vision (contrast: up to 17 pt 4.5:1, 18 pt and larger 3:1, bold 3:1; check light and dark);
  HIG Typography > Supporting Dynamic Type (adapt layout at large sizes, keep truncation minimal);
  SwiftUI `NavigationLinkPickerStyle` / `PickerStyle.navigationLink` ("In navigation stacks, prefer the default
  menu style"); Accessibility > Testing system accessibility features (contrast calculator in Accessibility
  Inspector). `TextField(_:text:prompt:)` and `UICalendarView` pages were not needed (V8 not reproduced; the V3
  experiment moved `UICalendarView` without effect).

### V1 — Edit Drink ax5 dynamicType + textClipped (Volume)

- Issue keys: `screen=Edit Drink variant=ax5 type=dynamicType element=Volume`; `… type=textClipped element=Volume`.
  Element: `StaticText` (type 48) `Volume`, frame `{36, 732.7, 168.3, 183.7}`, the label node of the system
  `.navigationLink` Picker row (`Button 'Volume', value: Bottle · 500 ml`). Descriptions: "User will not be able
  to change the font size of this SwiftUI.AccessibilityNode"; "Text of this SwiftUI.AccessibilityNode may be
  clipped at larger Dynamic Type sizes."
- Post-helper: Failed, same two issues (`evidence/13-12-EditDrinkAccessibilityAuditUITests.test_editDrink_ax5_hasNoAuditIssues-posthelper.json`).
- Measured: nothing clipped. AX5 render `V1-current-ax5.png` shows Volume, Strength, Amount labels on one line
  and the values wrapped; simulator screenshots `V1-sim-ax5-editdrink.png` (launch), `-scrolled.png`,
  `-midscroll.png`. System value ink `#7f7f83` on `#ffffff` = 3.99:1 (large text at AX5, above 3:1).
- Experiments (all reverted): `.pickerStyle(.menu)` at AX5 (`-exp-menu.json`): same two issues; explicit label
  `Text(…).font(.body)` (`-exp-bodylabel.json`): same two issues; audit after a full swipe (`-exp-scrolled.json`)
  and after a partial drag with the row fully on screen at y 231.7 (`-exp-midscroll.json`): Volume still flagged.
  So the flag follows the system Picker row node, not the viewport edge, the picker style or the label font.
- Owner: the visible text is app-owned (`addDrink.volume`), but the flagged node and its layout are drawn by the
  system Picker (same family as D11-28 on Add Drink step 2).
- Options:
  - **exemption-d13** (D-10): on `EditDrinkAccessibilityAuditUITests.test_editDrink_ax5_hasNoAuditIssues()` only,
    exempt `dynamicType` on `Volume` and `textClipped` on `Volume` (one type + one key per entry, counted and
    logged, like D11-28). Evidence: `V1-current-ax5.png`, `V1-sim-ax5-editdrink-midscroll.png`.
  - **variant-b** (D-09 product): at accessibility sizes replace the three system Picker rows in
    `DrinkServingSection` with app rows (`NavigationLink` to an option list; label `Text` in `.body`, value `Text`
    in `Color.dpSecondaryText`). Render `V1-B-rows-ax5.png`; value ink `#57575d` on `#ffffff` = 7.18:1. Shared with
    Add Drink step 2, so D11-28 could be retired there too. Audit effect not verified in this plan (13-13 verifies;
    it is a new component, larger change).
- decision: variant-b (owner, 2026-12-10): app rows at accessibility sizes in `DrinkServingSection` (render `V1-B-rows-ax5.png`); implemented and audit-verified in 13-13; if it clears Add Drink step 2 too, 13-13 proposes retiring D11-28 there. No exemption.
- 13-13 result (2026-12-10): `ServingOptionRow` / `ServingOptionList` implemented; the audit still reports the same
  two keys (`evidence/13-13-…ax5-final.json`). With one control at every size the method passes, for app rows
  (`-exp-rowsalways2`) and for system pickers (`-exp-systempickeralways2`). So the trigger is the rows/wheels swap
  at `isAccessibilitySize` while the audit changes the text size, not the system Picker row as 13-12 concluded.
- **amended decision (owner, 2026-12-10, 13-13): keep the app rows and add exemption D13-05 in 13-14**: `dynamicType`
  and `textClipped` on `Volume`, `test_editDrink_ax5_hasNoAuditIssues()` only. The gain of the rows is value ink
  7.18:1 instead of 3.99:1.
- D11-28 on Add Drink step 2 AX5 is **still needed**: `Volume`, `Strength`, `Amount` and `none#type=nil` are still
  reported (`evidence/13-13-…step2-ax5-singletext.json`). No retirement proposed. With title and value as two texts
  the audit also reported the value texts (`Standard · 150 ml`, `12.5%`), outside D11-28 (`-D11-28-check`,
  `-valuehidden`, `-singlenode`: Failed). The row therefore draws both in one `Text` named by the title, so D11-28
  covers the value too, as it did with the system row.

### V2 — Settings contrast on none#type=nil (standard, dark, ax5)

- Issue key (13-02, Polish baseline): `screen=Settings variant=<standard|dark|ax5> type=contrast element=none#type=nil`.
- Post-helper: standard **Passed**, dark **Passed**, ax5 **Failed** (`evidence/13-12-SettingsAccessibilityAuditUITests.test_settings_<variant>_hasNoAuditIssues-posthelper.json`).
  Under the English helper the standard/dark finding has an element: `contrast` on `Weekly Summary`
  (`StaticText`, frame `{36, 821.2, 132.3, 20.3}`), behind the tab bar (bar at y 791), so D11-29
  (`ignoreTabBarOccludedContent`) ignores it. Standard/dark are locale-dependent (red Polish, green English); no
  decision needed for them.
- ax5 (still red): one `contrast` issue, no element ("Contrast failed for SwiftUI.AccessibilityNode").
  Screenshot `V2-sim-settings-ax5.png`: the tab bar glass overlaps the Guideline row values.
  Elimination (`-exp-tabbarhidden.json`): with the tab bar hidden on the Settings tab (local change in
  `TabBarVisibility.hidesTabBar`), the audit reports **0 issues**. Cause: the system tab bar glass over content
  (system-owned, identity-less). Visible text on screen: Sex value `#8a8a8e` on `#ffffff` = 3.44:1 (AX5 large text,
  above 3:1; system menu-picker ink), section headers `#636369` on `#e6eaf4` = 4.96:1, labels 21:1.
- Options:
  - **exemption-d13** (D-10): on `SettingsAccessibilityAuditUITests.test_settings_ax5_hasNoAuditIssues()` only,
    turn on the existing key-scoped opt-in `ignoreTabBarElementlessContrast` (`contrast` + `none#type=nil`, only
    while the real tab bar is shown; counted and logged). Evidence: `-exp-tabbarhidden.json`, `V2-sim-settings-ax5.png`.
  - No product variant: the element is the system tab bar glass; nothing app-owned was found.
- decision: exemption-d13 (owner, 2026-12-10): D13-01, `ignoreTabBarElementlessContrast` on `test_settings_ax5_hasNoAuditIssues()` only (`contrast` + `none#type=nil`, tab bar shown), counted and logged; implemented in 13-14. Standard/dark need nothing (green post-helper).

### V3 — History calendar standard dynamicType (day header and row texts)

- Issue keys post-helper (6 app-owned SwiftUI nodes, more than the 3 under the Polish baseline):
  `Today` `{36, 653, 48, 20.3}`, `1 drink · 2.0 std` `{241, 653, 125, 20.3}`, `Bottle` `{84, 698.3, 45, 20.3}`,
  `2.0` `{322, 698.8, 26.3, 20.3}`, `std` `{331.7, 721.2, 16.7, 13.3}`, `500 ml · 5.0% · 12:00 PM`
  `{84, 720.7, 140.3, 14.3}`; all "User will not be able to change the font size of this SwiftUI.AccessibilityNode".
  32 more `dynamicType` issues on `UILabel` (`UICalendarView` day cells and month header) stay exempted as before.
- Post-helper: Failed (`evidence/13-12-HistoryAccessibilityAuditUITests.test_historyCalendar_standard_hasNoAuditIssues-posthelper.json`).
- Measured: the same `HistoryDayHeader` and `HistoryEventRow` use text styles (`.subheadline`, `.footnote`, …),
  scale at AX5 (render `V3-current-ax5.png`: "Today" header at AX5 size), pass in list mode and pass in
  `test_historyCalendar_ax5_hasNoAuditIssues()` (13-01 inventory). Screenshot `V3-sim-historycalendar-standard.png`.
- Experiments (reverted): calendar section removed (`-exp-nocalendar.json`): not usable, the test requires the
  calendar; `DecoratedCalendar` moved out of the `List` into a `VStack` above it (`-exp-calendaroutside.json`,
  screenshot `V3-exp-calendaroutside-standard.png`): same 5+ issues. Cause not localized; leads left:
  the `.animation(…, value: selectedDay)` on the calendar-mode `List`, and the calendar-mode toolbar/selection
  state. App-owned with identity: no exemption may be offered (UIT-02 prohibition).
- Options:
  - **variant-a** (D-09 product): plan 13-13 continues the localization (time-boxed elimination on the two leads)
    and fixes at the source; no visible design change expected (the texts already scale).
  - **variant-b**: the owner runs Accessibility Inspector's audit on the calendar day detail in the simulator first,
    to confirm the finding outside XCUITest; then 13-13 fixes as in variant-a.
- decision: variant-a (owner, 2026-12-10): 13-13 localizes (time-boxed) and fixes at the source; no exemption.
- 13-13 experiments (8, the owner extended the limit of 4; single runs, `evidence/13-13-HistoryCalendar.standard-*`):

  | exp | change | result |
  |-----|--------|--------|
  | 1 | calendar height fixed at 456 | Failed, 6 texts |
  | 2 | placeholder instead of `UICalendarView` | Failed, 3 (`Today`, `1 drink · 2.0 std`, `std`) |
  | 3 | day section above the calendar | Failed, same 3 |
  | 4 | no `.animation` / `.overlay` / `.toolbar` | Failed, 6 |
  | 5 | `AnyLayout` day header | Failed, 4 row texts |
  | 6 | 5 + `std` in `.caption` + day section on top | Passed |
  | 7 | 5 + `.caption` + calendar capped at `.large` | Passed, 39 exempted `UILabel` issues (was 32) |
  | 8 | as 7, cap `.xxxLarge` | Failed, 4 row texts |

  Reading: `ViewThatFits` in the header caused the two header findings, `.caption2` the `std` finding with the row on
  top. The row texts are reported when the growing calendar above pushes the row off screen (inferred from 6 to 8).
- **amended decision (owner, 2026-12-10, 13-13):** ship the `AnyLayout` header and `std` in `.caption`; the calendar
  keeps growing with the text size (no cap). The method stays red on `Bottle`, `2.0`, `500 ml · 5.0% · 12:00 PM` and
  `std` (`-postfix`). Proposal for 13-14, not verified: audit `dynamicType` after scrolling the row to the top.

### V4 — History search ax5 contrast (no-results description)

- Issue key: `screen=HistorySearch variant=ax5 type=contrast element=Check the spelling or try a new search.`;
  element frame `{19.8, 557, 362.3, 195.7}`, "Contrast failed for SwiftUI.AccessibilityNode". Also present and
  already handled: `textClipped` on `history.search.field` (native search field) and three
  `sufficientElementDescription` issues on keyboard `TUIPredictionViewCell`s.
- Post-helper: Failed (`evidence/13-12-HistorySearchAccessibilityAuditUITests.test_historySearch_active_ax5_hasNoAuditIssues-posthelper.json`).
- Measured: the keyboard (top at y ≈ 546, prediction bar row) covers the description. Screenshot
  `V4-sim-historysearch-ax5.png`: description seen through the keyboard glass `#c2c4cb` on `#dfe0e8` = 1.32:1.
  The same text uncovered on the Frost tint: render `V4-A-top-ax5.png`, `#58585e` on `#e6eaf4` = 5.87:1. Cause: the
  centered `ContentUnavailableView` on the UIKit-hosted results page (ADR-0015) does not move above the keyboard.
  App-owned element with identity: product fix only.
- Options:
  - **variant-a**: top-anchored, scrollable empty state (`ScrollView` + `.defaultScrollAnchor(.top)` around the
    `ContentUnavailableView`, small top padding), so title and description sit under the search bar, above the
    keyboard. Render `V4-A-top-ax5.png` (current centered render: `V4-current-ax5.png`). 5.87:1.
  - **variant-b**: keep the centered layout and make the results page keyboard-aware (the hosting view honors the
    keyboard safe area; fix inside the ADR-0015 UIKit area). No preview render possible (no keyboard in previews);
    13-13 would verify by screenshot.
- decision: variant-a (owner, 2026-12-10): top-anchored scrollable empty state (render `V4-A-top-ax5.png`, 5.87:1); implemented in 13-13.
- 13-13 result: variant-a as rendered still failed (`evidence/13-13-HistorySearch.ax5-variant-a-try1.json`): the
  description spans y 517 to 713 and the keyboard starts at 546. A smaller description only at accessibility sizes
  failed with `dynamicType`, because its text style changes with the size.
- **amended decision (owner, 2026-12-10, 13-13):** at accessibility sizes no icon and the short title "No Results" in
  `.headline`; the description keeps its style; top-anchored and scrollable. Standard sizes keep icon and full title.
  3/3 Passed; screenshot `V4-sim-final-ax5.png` shows the description above the keyboard.

### V5 — Today dark over limit, element-less contrast under D11-31 (D-12)

- Ignored issue: `contrast`, no element, "Contrast nearly passed" / "Contrast is not high enough for
  SwiftUI.AccessibilityNode unless font size is larger" (between 3:1 and 4.5:1 for small text).
- Post-helper: Passed, only through the D11-31 opt-in (`evidence/13-12-DashboardOverLimitAccessibilityAuditUITests.test_home_dark_overLimit_hasNoAuditIssues-posthelper.json`).
- Experiments (reverted): tab bar hidden on Today plus the tab tap skipped (`-exp-tabbarhidden.json`): **still
  1 contrast issue** (test fails) — the tab bar is **not** the cause on this screen, against the D11-31 premise.
  "Daily limit" rule caption removed (`-exp-nocaption.json`): still present. Over-limit captions
  (`LimitGaugeRow`, "… over the limit", red `#ff544d` on `#1f232a` = 4.98:1 peak) recolored (`-exp-captionprimary.json`):
  still present. Screenshots `V5-sim-today-dark-overlimit.png`, `V5-sim-today-dark-overlimit-tabbarhidden.png`.
  Remaining leads (over-limit only, element-less): the "This Week" bar annotations and bars, the hero gauge.
  Cause not localized.
- Options:
  - **narrow** (D-12): remove `ignoreTabBarElementlessContrast` from this method in 13-14 and localize/fix the
    app element in 13-13 (the evidence shows app content, not the tab bar).
  - **keep**: D11-31 stays on this method for now, recorded with this evidence as a known gap.
- decision: keep (owner, 2026-12-10): D13-02, D11-31 stays on `test_home_dark_overLimit_hasNoAuditIssues()` as a known gap; the evidence shows app content, not the tab bar, so the finding is not a tab-bar artifact here.

### V6 — Insights element-less contrast under D11-31 (D-12)

- Post-helper: standard Passed with 5 ignored element-less `contrast` issues, dark Passed with 1
  (`evidence/13-12-InsightsAccessibilityAuditUITests.test_insights_<standard|dark>_hasNoAuditIssues-posthelper.json`).
- Elimination (`evidence/13-12-InsightsAccessibilityAuditUITests.test_insights_standard_hasNoAuditIssues-exp-tabbarhidden.json`):
  with the tab bar hidden on Insights, **0 contrast issues**. Cause: the system tab bar glass; D11-31 holds here.
- Options: **keep** D11-31 on Insights (record as a D13 outcome); **narrow** is not supported by the evidence.
- decision: keep (owner, 2026-12-10): D13-03, D11-31 stays on the Insights audit methods; tab-bar cause confirmed by elimination.

### V7 — Settings AX5 Preferences pickers, D0043-4 (D-11)

- Post-helper: `SettingsDynamicTypeUITests/test_settingsPreferences_atAX5_hasNoClippedOrFixedSizeText()` Passed
  (`evidence/13-12-SettingsDynamicTypeUITests.test_settingsPreferences_atAX5_hasNoClippedOrFixedSizeText-posthelper.json`).
  Across 6 audited pages only page 2 reported issues: two `textClipped` on `none#type=nil`, both exempted. **None
  of the five keyed picker labels** (`Appearance`, `Volume Unit`, `Alcohol Unit`, `Strength Step`, `Currency`) was
  reported. Screenshot `V7-sim-settings-ax5-page2.png`: nothing clipped in the visible rows; the only cut text sits
  under the tab bar glass and the navigation bar (scroll position).
- Options:
  - **exemption-d13 narrowed** (D-10): replace D0043-4 with one entry, `textClipped` on `none#type=nil`, on this
    method only; drop the five label keys and `dynamicType` (no longer reported).
  - **accept D0043-4 as is** under a new D13 id (five labels + `none#type=nil`, `dynamicType` and `textClipped`).
- decision: exemption-d13 narrowed (owner, 2026-12-10): D13-04 replaces D0043-4 with one entry, `textClipped` on `none#type=nil`, on `test_settingsPreferences_atAX5_hasNoClippedOrFixedSizeText()` only; implemented in 13-14.

### V8 — Edit Drink dark Price contrast (watch)

- Post-helper: Passed, no issue (`evidence/13-12-EditDrinkAccessibilityAuditUITests.test_editDrink_dark_hasNoAuditIssues-posthelper.json`).
  Still not reproduced (3 runs 2026-12-08 + 1 run 2026-12-10). No variant, no decision; the row stays a watch row.

## Product-fix regression (13-13)

iPhone 18 Pro, iOS 27.2, 2026-12-10, one class per run, after the last view change. Files:
`build/p13/summaries/13-13-<Class>-regress-r1.json`.

| class | result |
|-------|--------|
| DrinkServingRowsUITests (new) | Passed 2/2 |
| VolumeServingUITests | Passed 2/2 |
| AddDrinkFlowUITests | Passed 9/9 |
| EditVolumeIntegrityUITests | Passed 1/1 |
| HistoryDaySectionsUITests | Passed 4/4 |
| HistoryInteractionUITests | Passed 18/18 |
| HistoryDynamicTypeUITests | Passed 1/1 |
| HistorySearchUITests | Passed 10/10 |
| AddDrinkAccessibilityAuditUITests (`-auditregress-r1`) | Passed 6/6 |

Not run: CurrencyUITests and SettingsUITests (`PriceCurrencySection` and Settings did not change); the remaining
History audit methods (list mode, calendar dark and AX5, search standard), which also render the changed header and
row. 13-14 or 13-15 should run them.

Simulator state: the global content size was found at `accessibility-extra-extra-extra-large` (cause unknown) and was
set to `large` with `xcrun simctl ui booted content_size large`. Three experiment runs made before that are kept as
`…-INVALID-simsize.json` and were repeated. The size was `large` after every later run.

## 13-14 results (2026-12-10)

### Exemptions (Task 2)

| id | method | counted per run | post-fix |
|----|--------|-----------------|----------|
| D13-01 | SettingsAccessibilityAuditUITests/test_settings_ax5_hasNoAuditIssues() | 1 (D11-31 count) | 3/3, class 3/3 tests |
| D13-04 | SettingsDynamicTypeUITests/test_settingsPreferences_atAX5_hasNoClippedOrFixedSizeText() | 2 on page 2, 0 on the other five pages | 3/3, class 2/2 tests |
| D13-05 | EditDrinkAccessibilityAuditUITests/test_editDrink_ax5_hasNoAuditIssues() | 2 | 3/3, class 3/3 tests |

Files: `13-14-<Class>.<method>-r1.json` to `-r3.json`, `13-14-<Class>-class-r1.json`.

### V3 remainder: calendar row texts

| exp | audit of `dynamicType` | result |
|-----|------------------------|--------|
| 1 | after a swipe up, one seeded row | Failed, same 4 keys; the content fits and does not scroll (row y 683 before and after) |
| 2 | after 8 more beers logged through Add Drink and a swipe up | Passed, 0 exempted; row y 171, calendar bottom at y 110 |
| 3 | as 2, no exemption passed; every other type on the launch viewport | Passed |

Evidence: `evidence/13-14-HistoryCalendar.standard-exp1-scroll.json`, `-exp2-8beers.json`, `-exp3-candidate.json`,
screenshot `build/p13/previews/V3-13-14-exp2.png` (the seeded `500 ml · 5.0% · 12:00 PM` row is visible).
Decision (owner, 2026-12-10): make it permanent. The standard variant no longer audits `dynamicType` on the calendar
itself; those 32 findings were exempted before.

### V4 regression: no-results title at regular sizes

The audited element holds the icon and the title (frame 155 x 82). The audit says "Contrast is not high enough …
unless font size is larger". The title is drawn smaller than the description (`build/p13/previews/V4-13-14-standard-regression.png`).

| fix | result |
|-----|--------|
| `if`/`else` with two `Text`s, no font modifier at regular sizes | `contrast` gone; new `dynamicType` and `textClipped` on `none#type=nil`, standard and ax5 (`evidence/13-14-HistorySearch-fix1-branch.json`) |
| one `Text`, `.font(isCompact ? .headline : .title2.bold())` | `contrast` gone; new `dynamicType` on the title, standard and ax5 (`evidence/13-14-HistorySearch-fix2-title2.json`) |

| one `Text`, `.font(.title2.bold())` at every size | **kept**; `contrast` gone, title larger than the description (`build/p13/previews/V4-13-14-titlefix-standard.png`) |

The first two were reverted. The third keeps one text style across the accessibility threshold. The icon did not change.

Runs with the kept fix (class `-titlefix-r1` to `-r12`, plus 4 isolated ax5 runs): standard 12/12, ax5 15/16. The last
three class runs had the software keyboard on screen in both variants. Two isolated ax5 runs have no summary file,
because Xcode had removed their result bundles.

Two rare ax5 failures, causes not proven:

- With the fix, 1 of 16 (`-titlefix-r3`): `dynamicType` on the title and the description. The recording shows the text
  below its final position for one frame after the audit changes the text size. Not seen in 8 runs of the old code.
- Old code, 1 of 8 (`evidence/13-14-HistorySearch.ax5-oldcode-3.json`): `sufficientElementDescription` on three keyboard
  suggestion slots. `HistoryAuditSystemControls` reads the keyboard frame once, before the audit; a keyboard that
  appears later is probably missed.

### D11-31 per screen (D-12)

Ignored element-less `contrast` issues in `13-14-HistoryAccessibilityAuditUITests-class-r1` and
`13-14-HistorySearchAccessibilityAuditUITests-class-r1`, before narrowing.

D11-31 kept: Today dark over limit (D13-02, V5)
D11-31 kept: Insights standard and dark (D13-03, V6)
D11-31 kept: History list (D13-06; 6 ignored in standard, 2 in dark, 2 in ax5)
D11-31 narrowed: History calendar (D13-06; 0 ignored); class 3/3, `13-14-HistoryAccessibilityAuditUITests-narrow-r1.json` to `-r3.json`
D11-31 narrowed: History search (D13-06; 0 ignored); ax5 3/3; standard was red only on the V4 regression key until the title fix, then class 3/3 (`-titlefix-r10` to `-r12`). The software keyboard was off screen in class r1 (seen in the probe right after it) and on screen in class r2 and the ax5 series

## Closeout sweep

Plan 13-15, 2026-12-10 (Thursday), iPhone 18 Pro, iOS 27.2, content size large. One `RunSomeTests` call per class
(Xcode MCP), destination set to iPhone 18 Pro before every call. Summaries in `build/p13/summaries/`. The pass gate
(`13-runs-gate.sh --class latest`) passes for all 14 classes. Red runs are kept below; none was repeated without the
owner's decision.

| class | result (newest run) | tests | summary file |
|-------|---------------------|-------|--------------|
| AddDrinkTypeListUITests | Passed | 5/5 | `13-15-AddDrinkTypeListUITests-class-r1.json` |
| HistoryInteractionUITests | Passed | 18/18 | `13-15-HistoryInteractionUITests-class-r1.json` |
| ExportUITests | Passed | 5/5 | `13-15-ExportUITests-class-r1.json` |
| HistoryUnitDisplayUITests | Passed | 1/1 | `13-15-HistoryUnitDisplayUITests-class-r1.json` |
| EditDrinkAccessibilityAuditUITests | Passed | 3/3 | `13-15-EditDrinkAccessibilityAuditUITests-class-r1.json` |
| SettingsAccessibilityAuditUITests | Passed (r4; r1 to r3 red, see below) | 3/3 | `13-15-SettingsAccessibilityAuditUITests-class-r4.json` |
| SettingsDynamicTypeUITests | Passed | 2/2 | `13-15-SettingsDynamicTypeUITests-class-r1.json` |
| HistoryAccessibilityAuditUITests | Passed | 7/7 | `13-15-HistoryAccessibilityAuditUITests-class-r1.json` |
| HistorySearchAccessibilityAuditUITests | Passed (r2; r1 red, see below) | 2/2 | `13-15-HistorySearchAccessibilityAuditUITests-class-r2.json` |
| DashboardAccessibilityAuditUITests | Passed | 3/3 | `13-15-DashboardAccessibilityAuditUITests-class-r1.json` |
| DashboardOverLimitAccessibilityAuditUITests | Passed | 1/1 | `13-15-DashboardOverLimitAccessibilityAuditUITests-class-r1.json` |
| InsightsAccessibilityAuditUITests | Passed | 4/4 | `13-15-InsightsAccessibilityAuditUITests-class-r1.json` |
| PolishLocaleUITests | Passed | 5/5 | `13-15-PolishLocaleUITests-class-r1.json` |
| UITestLaunchTests | Passed | 3/3 | `13-15-UITestLaunchTests-class-r1.json` |

### Red sweep runs (owner decisions at each stop)

| run | time | failing test | finding |
|-----|------|--------------|---------|
| Settings class r1 | 21:48 | `SettingsAccessibilityAuditUITests/test_settings_standard_hasNoAuditIssues()` | `screen=Settings variant=standard type=dynamicType element=Strength Step`; dark and ax5 passed; no failure screenshot (manifest only) |
| Settings class r2 | 21:51 | same | same key (owner: repeat the class once, openly) |
| HistorySearch class r1 | 22:01 | `HistorySearchAccessibilityAuditUITests/test_historySearch_active_standard_hasNoAuditIssues()` | `type=dynamicType` on `No Results for “zz”` and on `Check the spelling or try a new search.`; ax5 passed; recording `build/p13/attach/13-15-HistorySearch-all/904B1870-0AFD-4E59-A6A1-D83591AE70D0.mp4` |
| (owner) | 22:10 | — | simulator restarted (shutdown and boot, no erase); content size large, appearance light afterwards |
| Settings class r3 | 22:14 | `test_settings_standard_hasNoAuditIssues()` | `Lost connection to testmanagerd` (runner, first test after the restart; no audit verdict) |
| HistorySearch class r2 | 22:18 | — | Passed 2/2 |
| Settings class r4 | 22:23 | — | Passed 3/3 (owner: one more open run) |

Both red keys were `dynamicType` at the default size on screens whose code did not change since the green 13-14 runs
of the same day (Settings 13:36, History search 19:55); only `HistorySearchResultsQueryView` (title font) and the D1
harness changed in between. After the simulator restart both classes passed. Cause not proven; lead: the audit reads a
frame while the text size changes, more often after several hours of runs on one simulator boot (the 13-14 AX5 failure
showed text one frame off its final position). The `Strength Step` key was seen once before (plan 0049, dark variant).
Tracked in open-questions ("Audit `dynamicType` false positives after long simulator sessions").

## No-skip check (success criterion 2)

- `git diff ca0b1830 -- drinkpulseUITests > build/p13/13-15-uitests.diff`: 0 added lines with `XCTSkip`.
- `drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme`: 0 `SkippedTests` nodes.
- The D1 guard `skipUnlessFlashHarnessEnabled()` was removed (Task 1), so the skip sites went from 6 to 5.

## Existing conditional skips

| file | condition | owner / reason | verdict |
|------|-----------|----------------|---------|
| `ShellNavigationUITests` | `XCUIVoiceOverService` fails to start (`throw XCTSkip`) | VoiceOver service unavailable on the host | kept: environment-conditional, not a blanket skip |
| `ReduceMotionDashboardUITests` (2 sites) | `XCTSkipIf(UIAccessibility.isReduceMotionEnabled)` | device has Reduce Motion on; the test drives it through a launch argument | kept: environment-conditional, not a blanket skip |
| `ReduceMotionHistoryUITests` | `XCTSkipIf(UIAccessibility.isReduceMotionEnabled)` | same as above | kept: environment-conditional, not a blanket skip |
| `AccessibilityAuditUITests` | `XCTSkipUnless` on `DP_RUN_A11Y_AUDIT` | D11-26: gated full audit class, opt-in | kept: environment-conditional, not a blanket skip |
| `SheetDismissTabSwitchUITests` | removed in 13-15 | D1 guard, un-gated after 5/5 per method | removed |

## Owner decisions at the phase UAT (2026-12-11)

Recorded from the 13-UAT.md deferred items; the owner chose narrowed exemptions over whole-test skips, so success
criterion 2 ("no test is blanket-skipped") still holds.

| decision | test | rule | evidence |
|----------|------|------|----------|
| D13-07 | `SettingsAccessibilityAuditUITests` standard and dark | `dynamicType` on the key `Strength Step` only, recorded as a warning and counted (`SettingsAuditExemptions.strengthStepDynamicTypeFlake`); classification: intermittent (timing not proven) | isolated 2 of 3 on 2026-12-11 (pass, fail, pass); closeout red sweep r1 and r2; seen once in plan 0049 (dark) |
| D13-08 | `HistorySearchAccessibilityAuditUITests` standard | `dynamicType` on `No Results for “zz”` and `Check the spelling or try a new search.` only, recorded the same way; the AX5 method keeps no such rule; classification: intermittent | closeout red sweep r1, green after a simulator restart |
| UAT 3 | Settings standard and dark | the one isolated post-helper run plus the class runs are accepted; both rows reclassified from "deterministic defect (product)" to "locale-dependent (V2)" | 13-12 post-helper run, class runs 13-14 and 13-15 |
| UAT 4 | `DashboardOverLimitAccessibilityAuditUITests` dark over limit | D13-02 confirmed as a known gap (D11-31 kept); a follow-up todo tracks the product fix | todo `2026-12-11-localize-today-dark-over-limit-elementless-contrast.md` |
| UAT 6 | `AddDrinkTypeListUITests`, `ExportUITests` | the two test-side fixes (empty-dataset precondition, Export dismiss wait) count as the UIT-02 fixed path | 13-11 results |

Scoped runs after D13-07 and D13-08 (iPhone 18 Pro, iOS 27.2, 2026-12-11): `SettingsAccessibilityAuditUITests` 3/3 passed,
`HistorySearchAccessibilityAuditUITests` 2/2 passed. No `XCTSkip` added.
