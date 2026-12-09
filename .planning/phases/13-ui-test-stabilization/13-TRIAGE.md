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
| AddDrinkTypeListUITests/test_step1_showsSections_andNoRecent_whenNoHistory() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (test) | Confirmed: every run fails at `AddDrinkTypeListUITests.swift:35`, `XCTAssertFalse failed - Recent must be hidden when there is no history`; the sections assertions before it pass. `launch()` passes no `-dp_uitest_dataset`, so `UITestSeed.seedFixtures` inserts its default event dated now and the Recent section exists. No failure screenshot is attached (export `--only-failures` found no matching attachments) | fix in test (plan 13-11): launch with `-dp_uitest_dataset empty` (`UITestSeed.seedEmptyFixture`) | — | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-01-AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory-r1.json` to `-r3.json` |
| HistoryInteractionUITests/test_editCustomNameAndNotes_persist() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | Passed 3 of 3 isolated and in the class run (7th of 18, after the context-menu tests and `test_editCategoryChange_persists()`). The earlier failure (row not found within 5 s after tapping `drinkForm.confirm`, which has no prior wait) did not appear on this date under the Polish baseline | not reproduced (keep the row; the unguarded `drinkForm.confirm` tap is a lead only, unconfirmed) | — | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-01-HistoryInteractionUITests.test_editCustomNameAndNotes_persist-r1.json` to `-r3.json`; class run `13-01-HistoryInteractionUITests-class-r1.json` |
| HistoryInteractionUITests/test_editCategoryChange_persists() | F: app crash (2026-12-08 Tue) | F: app crash (2026-12-08 Tue) | F: app crash (2026-12-08 Tue) | crash | Confirmed app crash, same signature in all three runs: `EXC_BREAKPOINT` (SIGTRAP) on the main thread in SwiftUI `DataSource.rows(in:)` < `CustomWheelPickerDataSource.rows(in:)` < `CoreCoordinator.pickerView(_:viewForRow:forComponent:reusing:)` < `UIPickerView` layout, inside a SwiftUI list update. Failing step (activity log): tap `addDrink.type.wine` in Change Type, then the wait for the "Edit Drink" bar; the crash happens before `drinkForm.confirm` is reached. Lead, unconfirmed: the wheel picker in `DrinkServingSection.swift` (the only `.pickerStyle(.wheel)` in the app) rebuilds its rows when the category changes Beer to Wine. The test passed in the class run (6th of 18, after the context-menu tests), so the crash depends on launch state (passes after other tests, crashes on a fresh isolated launch): inverse order dependence | fix in product (D-08 path): reproduce and fix the wheel-picker crash on category change; then 3 of 3 isolated | — | iPhone 18 Pro, Failed x3 (crash), `build/p13/summaries/13-01-HistoryInteractionUITests.test_editCategoryChange_persists-r1.json` to `-r3.json`; crash reports in the simulator DiagnosticReports (`drinkpulse-2026-12-08-0831*.ips`, `-0832*.ips`, local only); class run `13-01-HistoryInteractionUITests-class-r1.json` |
| ExportUITests/test_export_dismissWithoutSaving_showsNoFailureAlert() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | Passed 3 of 3 isolated; the save panel (`DOCPicker.filenameTextField`) presented within the 8 s wait every time. The recorded failure was a single full-suite run (panel not presented within 8 s, `ExportUITests.swift:47`); no class run is part of this plan | not reproduced (timing lead kept: if it recurs, bounded wait per D-15, then 5 of 5) | — | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-01-ExportUITests.test_export_dismissWithoutSaving_showsNoFailureAlert-r1.json` to `-r3.json` |
| HistoryUnitDisplayUITests/test_unitSwitch_reRendersSubtitle() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | Passed 3 of 3 isolated; no failure evidence on this date | not reproduced | — | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-01-HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle-r1.json` to `-r3.json` |
| HistoryInteractionUITests/test_segmentSwitch_alternatingDirection_endsInCorrectState() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | DL-T07 watch row. Passed 3 of 3 isolated and in the class run (11th of 18) | not reproduced (watch row) | — | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-01-HistoryInteractionUITests.test_segmentSwitch_alternatingDirection_endsInCorrectState-r1.json` to `-r3.json`; class run `13-01-HistoryInteractionUITests-class-r1.json` |
| InsightsUITests/test_heroCard_holdsHeight_whenSwitchingToAllTimeScope() | — | — | — | removed | removed in 2370b520 (plan 0046) | none (D-18: DL-T01 closed) | — | — |
| SheetDismissTabSwitchUITests/test_sheetCancelThenTabSwitch_cycle_staysNavigable_recordsFrameDeltas() | — | — | — | pending | D1 simulator crash (gated by `skipUnlessFlashHarnessEnabled()`) | gated: triage in plan 13-15 at 5 of 5 (D-17) | — | — |
| SheetDismissTabSwitchUITests/test_sheetCancelThenTabSwitch_emptyStore_recordsFrameDeltas() | — | — | — | pending | D1 simulator crash (gated by `skipUnlessFlashHarnessEnabled()`) | gated: triage in plan 13-15 at 5 of 5 (D-17) | — | — |
| EditDrinkAccessibilityAuditUITests/test_editDrink_dark_hasNoAuditIssues() | P (2026-12-08 Tue) | P (2026-12-08 Tue) | P (2026-12-08 Tue) | not reproduced | No issue in 3 runs (green in the class inventory too). The D-01 "Price contrast in dark" finding did not appear under the Polish baseline on this date. Lead kept, unconfirmed (A3): the Price `TextField` placeholder in `PriceCurrencySection` on `brandRowBackground` | not reproduced (keep the row; if it recurs, read the audit element first, then D-09 checkpoint) | — | iPhone 18 Pro, Passed x3, `build/p13/summaries/13-02-EditDrinkAccessibilityAuditUITests.test_editDrink_dark_hasNoAuditIssues-r1.json` to `-r3.json` |
| EditDrinkAccessibilityAuditUITests/test_editDrink_ax5_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (product) | Same two issues in all three runs (`test-details`, line 51): `screen=Edit Drink variant=ax5 type=dynamicType element=Volume`; `screen=Edit Drink variant=ax5 type=textClipped element=Volume`. D11-29 log: `ignored=0 tabBarFound=false`. No failure screenshot attached (`--only-failures` export: manifest only). Lead: the Volume picker of the shared `DrinkServingSection`, which at AX5 renders as a system Form picker row (`.navigationLink`); Add Drink step 2 AX5 already exempts the same key under D11-28, Edit Drink passes no exemption | exemption candidate (D-10): system-rendered Form picker row, D11-28 family on a second screen; alternative product fix (D-09): change the AX5 layout of `DrinkServingSection`. Owner decides at the D-09 checkpoint | — | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-EditDrinkAccessibilityAuditUITests.test_editDrink_ax5_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/EditDrinkAccessibilityAuditUITests.test_editDrink_ax5_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| SettingsAccessibilityAuditUITests/test_settings_standard_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (product) | Same single issue in all three runs (line 45): `screen=Settings variant=standard type=contrast element=none#type=nil`. D11-29 log: `ignored=0 tabBarFound=true`. The method passes only `ignoreTabBarOccludedContent` and does not opt into `ignoreTabBarElementlessContrast` (D11-31). No failure screenshot attached. Lead: an element-less contrast somewhere on Settings with the tab bar shown; the owning control is not known yet | product fix (D-09): localize the element first (swap one control at a time, as plan 0048 did for onboarding); exemption candidate (D-10) only if localization shows a system-owned element | — | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-SettingsAccessibilityAuditUITests.test_settings_standard_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/SettingsAccessibilityAuditUITests.test_settings_standard_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| SettingsAccessibilityAuditUITests/test_settings_dark_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (product) | Same single issue in all three runs (line 52): `screen=Settings variant=dark type=contrast element=none#type=nil`. D11-29 log: `ignored=0 tabBarFound=true`. No D11-31 opt-in. No failure screenshot attached. Same lead as the standard variant | product fix (D-09): same localization as the standard variant (one defect, V2) | — | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-SettingsAccessibilityAuditUITests.test_settings_dark_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/SettingsAccessibilityAuditUITests.test_settings_dark_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| SettingsAccessibilityAuditUITests/test_settings_ax5_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (product) | Same single issue in all three runs (line 61): `screen=Settings variant=ax5 type=contrast element=none#type=nil`. D11-29 log: `ignored=0 tabBarFound=true`. No D11-31 opt-in; no `dynamicType`/`textClipped` issue on the Preferences pickers in this class (the D0043-4 keys are exempted only in `SettingsDynamicTypeUITests`). No failure screenshot attached | product fix (D-09): same localization as the standard variant (one defect, V2) | — | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-SettingsAccessibilityAuditUITests.test_settings_ax5_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/SettingsAccessibilityAuditUITests.test_settings_ax5_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| HistoryAccessibilityAuditUITests/test_historyCalendar_standard_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (product) | Same three issues in all three runs (line 94): `screen=HistoryCalendar variant=standard type=dynamicType element=Today`; `… type=dynamicType element=std`; `… type=dynamicType element=<selected-day summary text: drink count and std total>`. D11-29 and D11-31 logs: `ignored=0 tabBarFound=true`. 32 further `dynamicType` issues per run (the 31 day cells and the month header) are exempted as `UICalendarView day cell` and logged. No failure screenshot attached. Lead: the app-owned texts of the calendar-mode day detail (day header and summary row) use a fixed or non-scaling font | product fix (D-09): app-owned texts; make them scale with Dynamic Type | — | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-HistoryAccessibilityAuditUITests.test_historyCalendar_standard_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/HistoryAccessibilityAuditUITests.test_historyCalendar_standard_hasNoAuditIssues-r1` to `-r3` (manifest only) |
| HistorySearchAccessibilityAuditUITests/test_historySearch_active_ax5_hasNoAuditIssues() | F (2026-12-08 Tue) | F (2026-12-08 Tue) | F (2026-12-08 Tue) | deterministic defect (product) | Same single issue in all three runs (line 51): `screen=HistorySearch variant=ax5 type=contrast element=Check the spelling or try a new search.` D11-29 and D11-31 logs: `ignored=0 tabBarFound=true`; one `textClipped` on `history.search.field` is exempted as native search field text. No failure screenshot attached. Lead: the description of the app-owned no-results `ContentUnavailableView` in `HistorySearchResultsQueryView` (`history.search.noResults.description`), which already sets `Color.dpSecondaryText`; at AX5 the rendered contrast is still too low (style override or ink on the Frost tint, unconfirmed) | product fix (D-09): app-owned element | — | iPhone 18 Pro, Failed x3, `build/p13/summaries/13-02-HistorySearchAccessibilityAuditUITests.test_historySearch_active_ax5_hasNoAuditIssues-r1.json` to `-r3.json`; attachments `build/p13/attach/HistorySearchAccessibilityAuditUITests.test_historySearch_active_ax5_hasNoAuditIssues-r1` to `-r3` (manifest only) |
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
