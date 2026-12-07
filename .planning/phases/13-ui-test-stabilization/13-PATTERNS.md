# Phase 13: UI-test stabilization - Pattern Map

**Mapped:** 2026-12-07
**Files analyzed:** 14 new/modified file groups
**Analogs found:** 13 / 14

All analog paths were verified as git-tracked (`git ls-files`). Paths are relative to `/Users/fempter/Developer/drinkpulse`. Excerpt line numbers are from this session's reads.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `drinkpulseUITests/Features/Shell/UITestLaunch.swift` (new) | test helper (XCUIApplication factory) | request-response (launch args) | `Features/Onboarding/OnboardingLocaleDefaultUITests.swift` `makeApp(locale:)` (l.24-33) | role-match |
| `drinkpulseUITests/Features/Shell/UITestCalendar.swift` (new, or inside helper) | test helper | transform | `Features/Insights/InsightsStreakUITests.swift` (uses `Calendar.current`) | partial |
| 74 UI test files (modify: `XCUIApplication()` -> helper) | test | mechanical migration | `ExportUITests.launchApp` (l.11-15) | exact (one-token swap) |
| `drinkpulseUITests/Features/Shell/PolishLocaleUITests.swift` (new) | test (suite) | request-response + system UI | `Features/Settings/ExportUITests.swift` (save-panel flow) + `OnboardingLocaleDefaultUITests.swift` | role-match |
| `drinkpulseUITests/Features/Shell/AccessibilityAuditSupport.swift` (modify, split) | test helper (audit) | event-driven (issue handler) | itself (287 lines; split first) | exact |
| `drinkpulseUITests/Features/Shell/AccessibilityAuditKey.swift` + `AuditLaunch.swift` (new split-outs) | test helper | transform | l.1-60 of `AccessibilityAuditSupport.swift` | exact |
| D13-xx exemption closures (new, per feature) | test helper (exemption) | event-driven | `Features/History/HistoryAuditSystemControls.swift` | exact |
| `drinkpulseUITests/Features/Settings/ExportUITests.swift` (modify) | test | request-response (system panel) | itself, l.45-60 | exact |
| `drinkpulseUITests/Features/AddDrink/AddDrinkTypeListUITests.swift` (modify) | test | CRUD (seeded dataset) | `UITestSeed.seedEmptyFixture` users (`-dp_uitest_dataset empty`) | exact |
| `drinkpulse/UITestSeed.swift` `resetTransientDefaults()` (modify, DEBUG) | config/test seam | batch (defaults reset) | itself, l.81-88 | exact |
| `drinkpulseUITests/Features/Shell/SheetDismissTabSwitchUITests.swift` (modify) | test | event-driven | itself, l.72-79 | exact |
| `drinkpulseUITests/Features/History/HistoryInteractionUITests*.swift` (diagnose; D-08 fix in `drinkpulse/Features/History/EditEventView*.swift`) | test / view | CRUD | `EditVolumeIntegrityUITests`, `DuplicateEditPersistenceUITests` (passing edit tests) | role-match |
| Visual fixes: `PriceCurrencySection.swift`, `DrinkServingSection.swift`, Settings views (modify, D-09 checkpoint) | component | render | `Color.dpSecondaryText` use in `drinkpulse/DesignSystem/` | role-match |
| `.planning/phases/13-ui-test-stabilization/13-TRIAGE.md` (new) | doc/ledger | n/a | RESEARCH.md "Triage ledger row" | no code analog |

## Pattern Assignments

### `UITestLaunch.swift` (test helper, launch args)

**Analog:** `drinkpulseUITests/Features/Onboarding/OnboardingLocaleDefaultUITests.swift`

**Launch-arg shape precedent** (l.24-33):
```swift
private func makeApp(locale: String) -> XCUIApplication {
    let a = XCUIApplication()
    a.launchArguments += [
        "-dp_uitest", "YES",
        "-dp_force_onboarding", "YES",
        "-AppleLocale", locale,
        "-AppleLanguages", "(en)",
    ]
    return a
}
```
Copy: key/value pair order and `"(en)"` form. Use replace-not-append (RESEARCH Pattern 1: `dpLaunchApp(locale:)` + `dpSetLocale`; strip existing pair, then append). This file must migrate onto the helper and keep overriding region (`en_US`, `de_DE`) through `dpSetLocale`. `@MainActor` on the helper (test classes are `@MainActor final class`).

Call-site migration: `app = XCUIApplication()` -> `app = XCUIApplication.dpLaunchApp()`; the existing `app.launchArguments += [...]` lines stay (see `ExportUITests.launchApp`, l.11-15; `AddDrinkTypeListUITests.launch()`, l.12-18). Relaunch sites (`WeeklySummaryTapUITests`, two apps) both migrate. After migration `grep -rn "XCUIApplication()" drinkpulseUITests` must return only the helper.

### `UITestCalendar.swift` / four Insights files (D-16)

**Analog files that need it:** `Features/Insights/InsightsStreakUITests.swift`, `InsightsAccessibilityAuditUITests.swift` (`elapsedDaysInCurrentWeek()`), `InsightsChartAccessibilityUITests.swift` (`expectedElapsedSlots("Week")`), `InsightsDrinkFreeDaysUITests.swift`. Also `Calendar.current` in `Features/History/ReduceMotionHistoryUITests.swift` and `HistoryInteractionUITests+Helpers.swift` (check, likely not week-dependent).
Pattern to add (from RESEARCH Pitfall 1):
```swift
var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "en_US")
```
Replace `Calendar.current` in those four files with this shared value. Runner stays `pl_DE`; app runs `en_US` (Sunday week start). Tests that finish onboarding without `-dp_uitest_unit` now default to US units (adapt).

### `PolishLocaleUITests.swift` (new small suite)

**Analog:** `Features/Settings/ExportUITests.swift` (system-UI by identifier/position) and `OnboardingLocaleDefaultUITests.swift` (locale override).

**Save-panel by identifier + position** (ExportUITests l.26-33; `tapSaveButton()` in same file uses last nav-bar button by position):
```swift
let filenameField = app.textFields["DOCPicker.filenameTextField"]
XCTAssertTrue(filenameField.waitForExistence(timeout: 8), "...")
```
Launch with `XCUIApplication.dpLaunchApp(locale: .polish)` (`(pl)` / `pl_PL`). Members per RESEARCH: Export round trip, History today header + row time, calendar today cell by day number, onboarding default units under `pl_PL`, Add Drink Cancel (in-process system label). Number-format findings: record in TRIAGE as deferred, do not fix.

### `AccessibilityAuditSupport.swift` (split + counted D13-xx exemption)

**Analog:** itself. File is 287 lines; split before adding.

**Split-out candidates:** `AccessibilityAuditKey` (l.1-47) and `AuditLaunch` (l.50-~85) to their own files.

**Exemption branch order** (l.133-165): `exemptElementKeys` -> `exemptSystemControl` -> chart day marks -> elementless contrast -> occluded content -> failure. Current `exemptSystemControl` branch (l.139-143) is **uncounted**:
```swift
} else if let reason = exemptSystemControl?(issue) {
    // Owner decision per screen (e.g. plan 0045 History system controls); recorded.
    self.recordAuditWarning("Exempted system-control audit issue (\(reason)): screen=\(screen) "
        + "variant=\(variant) type=\(AccessibilityAuditKey.typeName(for: issue.auditType)) "
        + "element=\(AccessibilityAuditKey.elementKey(for: issue.element))", file: file, line: line)
```
D-10 requires warning AND count: add `var systemControlIgnored = 0`, increment in this branch, and after the audit add an attachment (`lifetime = .keepAlways`) "D13-xx exempted: N screen= variant=", also when 0. Copy attachment shape from the `exempted > 0` block (l.173-179) and the `recordIgnoredCount` / `recordElementlessContrastCount` helpers (l.169-176).

**Narrow D11-31 (D-12):** remove `ignoreTabBarElementlessContrast: true` from call sites whose cause is fixed (Insights, Today dark).

### D13-xx exemption closure (per feature)

**Analog:** `drinkpulseUITests/Features/History/HistoryAuditSystemControls.swift` (full file read).

Pattern: `@MainActor enum X { static func exemption(in app:) -> (XCUIAccessibilityAuditIssue) -> String? }`, switch on `issue.auditType`, key via `AccessibilityAuditKey.elementKey(for: issue.element)`, return a reason string or `nil`:
```swift
return { issue in
    let key = AccessibilityAuditKey.elementKey(for: issue.element)
    switch issue.auditType {
    case .textClipped where key == searchFieldKey: return "native search field text"
    ...
    default: return nil
    }
}
```
One `auditType` plus one key per rule; doc comment lists owner decision id and date. Other siblings: `Features/Shell/AuditSearchField.swift`, `Features/Onboarding/OnboardingAuditExemptions.swift`, `AccessibilityAuditBarControls.swift`. Edit Drink AX5 Volume case: existing `exemptElementKeys: ["Volume", "Strength", "Amount", "none#type=nil"]` on Add Drink step 2 (D11-28) is the precedent; do not copy silently, needs D13-xx.

### `ExportUITests.swift` (D-15 timing)

**Analog:** itself, l.45-60. Change the first wait in `test_export_dismissWithoutSaving_showsNoFailureAlert` from `timeout: 8` to a bounded 15-20 s on the same identifier; keep `XCTAssertTrue(waitForExistence...)`; no sleep, no retry. Optional (assumption A2): dismiss by nav-bar leftmost button by position instead of `app.swipeDown(velocity: .fast)` (l.54). Gate: 5 of 5.

### `AddDrinkTypeListUITests.swift` (deterministic test defect)

**Analog:** `-dp_uitest_dataset empty` path in `drinkpulse/UITestSeed.swift` l.143 (`if seedEmptyFixture { return }`) and l.227-232 (matches lowercased `"empty"`). In `test_step1_showsSections_andNoRecent_whenNoHistory`, launch with extra args `["-dp_uitest_dataset", "empty"]`; the default `launch()` (l.12-18) seeds one 500 ml beer dated `.now`, so Recent exists. Other tests in the class keep the seeded beer. Do not change `launch()` globally.

### `UITestSeed.swift` `resetTransientDefaults()` (Pitfall 4)

**Analog:** itself, l.81-88 (DEBUG, `guard isActive`); Release stub `static func resetTransientDefaults() {}` at l.283. Called from `drinkpulse/drinkpulseApp.swift:27`.
```swift
nonisolated static func resetTransientDefaults() {
    guard isActive else { return }
    UserDefaults.standard.removeObject(forKey: AppStorageKeys.reminderEnabled)
    ...
    UserDefaults.standard.removeObject(forKey: UITestHealthStore.sampleCountKey)
}
```
Add `removeObject` for `AppStorageKeys.colorScheme` (`dp_color_scheme`), `reminderHour`, `reminderMinute`, `pendingAddDrink` (keys in `drinkpulse/DesignSystem/AppStorageKeys.swift` l.5-10). Keep inside the DEBUG block. Caveat (RESEARCH anti-pattern): do not put `-dp_color_scheme system` in the shared helper, because the argument domain would override `SettingsUITests` toggling. Unit test not required (UITestSeed is test seam); prove with a whole-class run (D-06).

### `SheetDismissTabSwitchUITests.swift` (D-03/D-17)

**Analog:** itself. Gate is in code, not the scheme (`drinkpulse.xcscheme` has no skip node):
```swift
func test_sheetCancelThenTabSwitch_cycle_staysNavigable_recordsFrameDeltas() throws {
    try skipUnlessFlashHarnessEnabled()   // l.46 and l.63
```
helper at l.72-79 (`DP_RUN_FLASH_HARNESS`). If 5/5 explicit-id runs pass (D-17): remove both calls, the helper, and the doc comments that mention the guard. If a run crashes, keep and record. Run only by explicit method id, never by class selector. For triage runs without editing: remove guard in the working tree first.

### History edit tests (D-08 diagnosis)

**Analogs (passing):** `EditVolumeIntegrityUITests`, `DuplicateEditPersistenceUITests`. Failing: `HistoryInteractionUITests.test_editCustomNameAndNotes_persist`, `test_editCategoryChange_persists`, failing at the step after `drinkForm.confirm` tap (no `waitForExistence` before the tap, unlike other edit tests that wait 3 s). App-side if a defect is proven: `drinkpulse/Features/History/EditEventView+Actions.swift` `save()` (writes all fields, `event.touch()`, `HealthWriteHooks.update`, `navigation.pop()`). First add a failing regression test, then fix; keep CloudKit/HealthKit rules and `touch()`.

### Visual fixes (D-09)

**Analog:** `Color.dpSecondaryText` (4.96:1) in `drinkpulse/DesignSystem/`. Price contrast lead: `PriceCurrencySection` plain `TextField(String(localized:), text:)`; alternative `TextField(_:text:prompt:)` with `Text(...).foregroundStyle(Color.dpSecondaryText)` (Apple doc cited in RESEARCH). Volume AX5: `DrinkServingSection` shared by Add Drink step 2 and Edit Drink. Each fix needs a `#Preview` render for the owner checkpoint, and its audit class green.

## Shared Patterns

### Condition wait (D-07, D-15)
**Source:** `ExportUITests.swift` l.26-28. `XCTAssertTrue(element.waitForExistence(timeout: N), "message")` with a stable identifier; assert the returned Bool; no `sleep`, no retries. Positional queries for system buttons: `buttons.element(boundBy: count - 1)`.

### Triage run protocol (D-04)
MCP `RunSomeTests` one id per call, `{"targetName":"drinkpulseUITests","testIdentifier":"Class/method()"}`; `XcodeListRunDestinations` first (iPhone 18 Pro); verify `xcrun xcresulttool get test-results summary --path <bundle>` for `deviceName` and `result`. Timing bar 5/5, deterministic 3/3.

### Test class skeleton
**Source:** `ExportUITests.swift` l.3-15: `@MainActor final class`, `continueAfterFailure = false` in `setUpWithError`, `launchApp(extraArguments:)` with `-dp_onboarding_done YES -dp_uitest YES`.

### English-only app strings
App alerts/buttons matched by English `String(localized:)` titles (allowed); system UI only by identifier or position (UIT-03).

### File-size gate
After each plan: `find drinkpulse drinkpulseTests drinkpulseUITests -name "*.swift" -not -path "*/Preview Content/*" | xargs wc -l | awk '$1 > 300 {print}'`. Near ceiling: `AccessibilityAuditSupport.swift` 287, `SettingsUITests.swift` 263, `AddDrinkFlowUITests.swift` 260, `HealthWriteHooksUITests.swift` 259, `HistoryInteractionUITests.swift` 252.

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `13-TRIAGE.md` | ledger | n/a | Process doc; use D-05 columns and the RESEARCH row template |
| Counted `exemptSystemControl` attachment | helper | event-driven | Branch exists but is uncounted; copy counter style from `recordIgnoredCount` / `recordElementlessContrastCount` |
| Shared English launch helper with replace semantics | helper | request-response | No shared launcher exists (74 files set args individually); `makeApp(locale:)` is only a partial precedent |

## Metadata

**Analog search scope:** `drinkpulseUITests/Features/{Shell,Settings,Onboarding,History,AddDrink,Insights}`, `drinkpulse/UITestSeed.swift`, `drinkpulse/DesignSystem/AppStorageKeys.swift`, `drinkpulse.xcscheme` (via RESEARCH).
**Files scanned:** about 12 read directly, rest via grep and RESEARCH reads.
**Pattern extraction date:** 2026-12-07
