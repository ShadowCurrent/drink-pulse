---
last_mapped_commit: d8b14cf15044e792ad5292ab1e29375c0d4537d4
last_mapped_at: 2026-12-18
---
# Testing Patterns

**Analysis Date:** 2026-12-18

## Test Framework

**Runners (rules in AGENTS.md, "Testing"):**
- **Unit tests (`drinkpulseTests/`)**: Swift Testing (`import Testing`, `@Test`, `@Suite`, `#expect`, `#require`). Swift Testing is the default for every new test. Counts as of 2026-12-18: 194 `.swift` files in the target, 161 of them use `@Test`, about 2,758 `#expect` occurrences.
- **Legacy XCTest in unit tests**: only two files still subclass `XCTestCase`: `drinkpulseTests/Performance/ScreenComputePerformanceTests.swift` (`measure {}` performance tests) and `drinkpulseTests/Features/History/HistoryViewModelTests.swift` (`HistoryViewModelPerformanceTests`). Keep XCTest only for `measure {}` and similar cases Swift Testing cannot express.
- **UI tests (`drinkpulseUITests/`)**: XCTest (`XCTestCase` + XCUI). Required by the Xcode 27.3 exception in AGENTS.md. As of 2026-12-18, none of the 105 files in the target imports `Testing` or `XCUIAutomation`; 85 files subclass `XCTestCase`. The exception is documented in the header of `drinkpulseUITests/Features/Settings/ReminderSettingsUITests.swift` (FB25692723: from the second `launch()` in a run, `XCUIAutomation` does not reattach, reproduced 2026-12-16).
- Recheck rule (AGENTS.md): on every new Xcode, port `ReminderSettingsUITests` to Swift Testing and run it. If it passes repeatedly, lift the exception and write new UI tests in Swift Testing.
- Config: no `.xctestplan` file exists in the repository (checked 2026-12-18); the scheme's test action decides what runs. Test targets are `PBXFileSystemSynchronizedRootGroup`s, so new files need no `project.pbxproj` edits.

**Assertion Library:**
- Swift Testing `#expect` / `#require` for unit tests. `XCTAssert*` only in XCTest files (UI tests, the two performance suites).
- Floating-point comparisons use an explicit epsilon: `#expect(abs(event.pureAlcoholGrams - 19.725) < 1e-9)` (`drinkpulseTests/Domain/AlcoholCalculationTests.swift`).

**Run Commands:**
```bash
# Local iOS 27 simulator; pick the id with `xcrun simctl list devices available`
export LOCAL_IOS_27_UDID='<udid>'
xcrun simctl bootstatus "$LOCAL_IOS_27_UDID" -b

# Scoped run (default during phase/task work)
xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" \
  -only-testing:drinkpulseTests/Domain \
  -only-testing:drinkpulseUITests/Features/Settings/ExportUITests

# Coverage report
xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" \
  -enableCodeCoverage YES -derivedDataPath build/
xcrun xccov view --report --only-targets build/Logs/Test/*.xcresult

# Full suite: NEVER started by an agent on its own; always proposed to the owner,
# who chooses full suite, unit-only (drinkpulseTests), or skip (AGENTS.md).
```
Xcode MCP `RunSomeTests` is the preferred interface for scoped runs when Xcode has `drinkpulse.xcodeproj` open. Agents propose `RunAllTests` and do not call it.

## Test File Organization

**Location:**
- Mirror the production tree by feature. A test for `drinkpulse/<Path>/Foo.swift` lives at `drinkpulseTests/<Path>/FooTests.swift` (unit) or `drinkpulseUITests/Features/<X>/…UITests.swift` (UI).
  - `drinkpulse/Domain/AlcoholUnit.swift` → `drinkpulseTests/Domain/AlcoholUnitTests.swift`
  - `drinkpulse/Features/Dashboard/DashboardViewModel.swift` → `drinkpulseTests/Features/Dashboard/DashboardViewModelTests.swift`
  - `drinkpulse/Services/ReminderService.swift` → `drinkpulseTests/Services/ReminderServiceTests.swift`
  - `drinkpulse/Features/Settings/` (preference picker, AX5) → `drinkpulseUITests/Features/Settings/PreferencePickerAX5UITests.swift`
- Top-level unit folders: `drinkpulseTests/{DesignSystem,Diagnostics,Domain,Features,Performance,Services}`. Top-level UI folder: `drinkpulseUITests/Features/{AddDrink,Dashboard,History,Insights,Onboarding,Settings,Shell}`.
- Never place a test at the target root. Every new test file goes into its feature folder at creation time.

**Naming:**
- Unit test type: `<Subject>Tests`, e.g. `AlcoholCalculationTests`, `ReminderServiceTests`. UI test type: `<Feature><Aspect>UITests`, e.g. `drinkpulseUITests/Features/Settings/ExportUITests.swift`, `SettingsDynamicTypeUITests.swift`.
- Split large suites with `+Suffix` files, by concern or by behaviour:
  - `drinkpulseTests/Services/ReminderServiceTests+Weekdays.swift` (an `extension ReminderServiceTests`, so the `@Suite` stays in `ReminderServiceTests.swift`)
  - `HealthServiceTests+Authorization.swift`, `HealthServiceTests+ErrorPaths.swift`
  - Behaviour-named suites: `HealthServiceConcurrencyTests.swift`, `HealthServiceOrderingTests.swift`, `WeeklySummaryServiceCancellationTests.swift`, `ReminderServiceCancellationTests.swift`
  - Persistence: `drinkpulseTests/Domain/Persistence/StoreOpenCoordinatorEndToEndTests.swift`, `StoreOpenCoordinatorFailureTests.swift`, `StoreDiskUsageTests.swift`
- Test names describe behaviour. Three styles coexist:
  - Swift Testing with a display name: `@Test("offset is zero under Reduce Motion")` (`drinkpulseTests/DesignSystem/FirstRunRevealTests.swift`).
  - Descriptive identifier, underscores separate the parts: `@Test func identifiers_coverTheDailyIdAndEveryWeekday()` (`drinkpulseTests/Services/ReminderServiceTests+Weekdays.swift`), `@Test func zeroVolumeGivesZeroAlcohol()`.
  - Legacy `func test_…` inside Swift Testing `@Test` structs: 281 occurrences in 39 unit files (for example `drinkpulseTests/DesignSystem/LimitGaugeRowTests.swift`, 14 of each). Keep legacy names in existing files; new files use the descriptive style. UI tests use `func test_…` throughout (e.g. `ReminderSettingsUITests.swift`).
- Helpers that are not tests do not carry the `Tests` suffix and sit next to the tests that use them: `drinkpulseTests/Domain/Persistence/E2EStore.swift`, `DiskUsageMeter.swift`, `MigrationFixtures*.swift`, `GoldenSchemaTable*.swift`, `SchemaFingerprint.swift`.

**Structure:**
```
drinkpulseTests/
├── DesignSystem/  Diagnostics/  Domain/ (DataTransfer/, Persistence/)  Features/<X>/  Performance/  Services/
drinkpulseUITests/
└── Features/<X>/   (AddDrink, Dashboard, History, Insights, Onboarding, Settings, Shell)
```

## Test Structure

**Suite Organization (Swift Testing):**
```swift
import Testing
@testable import drinkpulse

@MainActor
struct AlcoholCalculationTests {

    private let eps = 1e-9

    // MARK: - pureAlcoholGrams

    @Test func beerHalfLitre5Percent() {
        let event = ConsumptionEvent(volumeMl: 500, abv: 0.05,
                                     category: .beer, icon: "🍺")
        #expect(abs(event.pureAlcoholGrams - 19.725) < 1e-9)
    }
}
```
- Use `struct` suites. `@MainActor` on the suite when it touches `@MainActor` types (view models, services, `ConsumptionEvent`); about 135 unit-test files carry `@MainActor`.
- `@Suite` is used where a suite needs a display name or traits (`@Suite struct WithMotionTests`); `.serialized` appears in 3 unit files where ordering matters.
- `// MARK: -` groups tests by subject method or rule.
- Private `let` constants (`eps`) for tolerances; no shared mutable state between tests.

**UI test structure (XCTest, current required form):**
```swift
import XCTest

@MainActor
final class ReminderSettingsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp(locale: UITestLocale = .english) {
        app = XCUIApplication.dpMake(locale: locale)
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
        ]
        app.launch()
    }

    func test_reminderToggle_revealsAndHidesTimeRow() throws {
        launchApp()
        // drive the real UI, assert user-visible outcome
    }
}
```
- `dpMake(locale:)` is defined at `drinkpulseUITests/Features/Shell/UITestLaunch.swift:25`; it sets an explicit locale (`UITestLocale`, default `.english`).
- Feature-specific XCUI helpers live beside the feature (`drinkpulseUITests/Features/Settings/FormSwitchSupport.swift`, `drinkpulseUITests/Features/Settings/ScreenColour.swift` for colour sampling, `drinkpulseUITests/Features/Shell/UITestTabs.swift`).

**Patterns:**
- Setup: a `private func makeX()` builder per suite, fresh instances per test. `makeDefaults()` returns `UserDefaults(suiteName: "test.reminder.\(UUID().uuidString)")`, isolating persistence per test.
- Teardown: none needed for in-memory and isolated defaults. Cancellation/timer tests cancel explicitly (see `ReminderServiceCancellationTests.swift`).
- In-memory SwiftData for view models and integration-shaped tests:
```swift
let container = try ModelContainer(
    for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
    configurations: ModelConfiguration(isStoredInMemoryOnly: true)
)
```
(see `drinkpulseTests/Features/Dashboard/DashboardViewModelTests.swift`, `drinkpulseTests/Features/Insights/InsightsViewModelTests.swift`, `drinkpulseTests/Features/Settings/DeleteAllDataTests.swift`).
- Store-level tests use a temp directory through `E2EStore` (`drinkpulseTests/Domain/Persistence/E2EStore.swift`), which opens the store through the production `StoreOpenEnvironment` and never touches the host's Application Support.
- Assertion pattern: `#expect(value == expected)` for exact values, `#expect(abs(a - b) < eps)` for doubles, `#expect(throws: ...)` for error paths, `#require` to unwrap optionals that a later line depends on (46 unit files use `#require`).

## Mocking

**Framework:** None (no Mockingbird/Cuckoo). Hand-written fakes that conform to the production protocol.

**Seams (production protocols that tests fake):**
- `NotificationScheduling`: `FakeNotificationCenter` (defined in `drinkpulseTests/Services/ReminderServiceTests.swift`), `SlowNotificationCenter.swift` (gate for ordering and cancellation tests).
- `HealthWriting` → `FakeHealthStore` (`drinkpulseTests/Services/FakeHealthStore.swift`).
- `PasteboardService` → `FakePasteboard.swift`.
- `StorageCapacityService` → `FakeStorageCapacity.swift`.
- `ProtectedDataService` → `FakeProtectedData.swift`.

**Production UI-test doubles** are selected by launch argument, not by test code: `drinkpulse/Services/UITestHealthStore.swift`, `drinkpulse/Services/UITestNotificationCenter.swift`. Launch flags are `-dp_uitest YES` and `-dp_onboarding_done YES` (plus `dp_uitest_*` variants such as `dp_uitest_dataset`, `dp_uitest_deleteall_failure`, seeded in `drinkpulse/UITestSeed.swift` and its `UITestSeed+*.swift` files).

**Patterns:**
```swift
final class FakeHealthStore: HealthWriting, @unchecked Sendable {
    var throwOnSave = false
    private(set) var saveCount = 0
    private(set) var savedGrams: [Double] = []

    func save(grams: Double, date: Date, eventUUID: UUID) async throws -> UUID {
        saveCount += 1
        if throwOnSave { throw FakeHealthError.save }
        // record and return
    }
}
```
- Fakes are `final class`, expose configurable behaviour as `var` flags (`throwOnSave`, `authorizationResult`) and recorded calls as `private(set) var` counters/arrays.
- `@unchecked Sendable` is used in test fakes. For the three production sites see CONVENTIONS.md, "Known deviations".
- Error fakes: a dedicated `enum FakeHealthError: Error { case save, delete, query, auth }` per fake family, or a private `struct TestError: Error {}`.
- Call-count wrappers: `CallCounter` with `countingCenter(_:_:)` wraps a dependency to count access.

**What to Mock:**
- Platform capabilities behind a protocol: UserNotifications, HealthKit, pasteboard, file-protection state, storage capacity, clock/calendar where relevant.
- Failure modes: authorization denied, throws on save/delete/query, cancellation mid-flight.

**What NOT to Mock:**
- Domain calculations (`ConsumptionEvent`, `AlcoholUnit`, `GuidelineChoice`, `RiskLevel`). Test with real inputs.
- SwiftData itself: use an in-memory `ModelContainer`, not a fake context.
- View models: test them directly with real value inputs (`events`, `profile`, `now`, `calendar`).

## Fixtures and Factories

**Test Data:**
- Inline construction per test, with explicit category and icon: `ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")`. Named factories are private helpers in the suite file or in an `extension` file.
- Realistic amounts are used (500 ml beer at 5 %, 125 ml wine at 12 %, 50 ml spirit at 40 %, US 355 ml drink).
- Boundary values are tested explicitly: `volumeMl: 0`, `abv: 0`, `abv: 1.0`, `quantity: 10`, NaN handling in `RiskLevel.isOverLimit`.
- Persistence fixtures: `drinkpulseTests/Domain/Persistence/MigrationFixtures.swift` with per-version extensions (`+V4`, `+V5`, `+LegacyV2V3`, `+Throwing`), `MigrationFixtureValues.swift`, and golden schema tables (`GoldenSchemaTable.swift`, `GoldenSchemaVerdict.swift`) used by `MigrationTests.swift`.
- Backup fixtures: `drinkpulseTests/Domain/DataTransfer/BackupFixtureLoader.swift`, `SanitizedBackupFixtureTests.swift`.

**Shared test helpers:** `drinkpulseTests/DesignSystem/ContrastRatio.swift` (WCAG contrast computation used by `DPSemanticColorsTests.swift`, `RiskToneTests.swift`). Disk-usage measurement for store tests: `drinkpulseTests/Domain/Persistence/DiskUsageMeter.swift`.

**UI-test helpers:** beside the feature, e.g. `drinkpulseUITests/Features/Shell/UITestLaunch.swift`, `UITestCalendar.swift`, `AccessibilityAuditSupport.swift`, `AccessibilityAuditOcclusion.swift`, `Settings/FormSwitchSupport.swift`, `Settings/ScreenColour.swift` (a `struct ScreenColour`, helper only).

## Coverage

**Requirements (AGENTS.md):**
- Overall testable code: at least 90 % line coverage.
- Domain (`drinkpulse/Domain/`): 100 %.
- View models: at least 90 %.
- Services (`drinkpulse/Services/`): at least 85 %; happy path plus denied/error paths through the injected protocol.
- Excluded from denominator: SwiftUI layout, SwiftData persistence internals, `@main`, generated localization accessors, presentation-only modifiers.

**Recorded measurements (not re-measured in this mapping run):**
- Overall app coverage 94.65%, the latest figure (plan 11-05, carried in `.planning/STATE.md` and `docs/DEVLOG.md`). Older entries in `docs/DEVLOG.md` record 93.14% (line 35) and 93.31% (line 161).
- Domain coverage 90.06% against the 100% target, recorded in `.planning/STATE.md`. `docs/DEVLOG.md` (line 41) discusses the literal Domain-100% target and its accepted gaps (schema snapshots). The Domain target is therefore not verified as met by any file in the repository.
- Per-file figures are recorded case by case in DEVLOG entries (e.g. "Line coverage of the three logic files: 99.1 %", `docs/DEVLOG.md` around line 7022).

**View Coverage:**
```bash
xcrun xccov view --report --only-targets build/Logs/Test/*.xcresult
```
Coverage is measured only by running the coverage command or the `GetCodeCoverage` MCP tool after a test run; neither was run for this document.

## Test Types

**Unit Tests (`drinkpulseTests/`):**
- Domain calculations, guideline limits, unit conversions, risk classification, weekly summary calculator, import/export parsing (`drinkpulseTests/Domain/DataTransfer/`), reminder weekday logic (`drinkpulseTests/Domain/ReminderWeekdaysTests.swift`).
- View model logic via `@MainActor` suites with in-memory SwiftData.
- Services via injected fakes: `ReminderServiceTests` family, `HealthServiceTests` family, `WeeklySummaryServiceTests` family, `NotificationActionHandlerTests`.
- Persistence and startup pipeline: `drinkpulseTests/Features/Shell/ContainerLoaderTests.swift`, `drinkpulseTests/Domain/Persistence/` (migration, preflight, store-open, end-to-end, disk usage).
- Design-system tokens and motion: `DPMotionTests`, `WithMotionTests`, `FirstRunRevealTests`, `ArcShapeTests`.
- Performance (XCTest, `measure {}`): `drinkpulseTests/Performance/ScreenComputePerformanceTests.swift`, `HistoryViewModelPerformanceTests` in `drinkpulseTests/Features/History/HistoryViewModelTests.swift`. Wall-clock budgets can be flaky on loaded simulators.
- Diagnostics: `drinkpulseTests/Diagnostics/ViewLoadLoggerTests.swift`.

**Integration Tests:** No separate target. Integration-shaped checks use an in-memory `ModelContainer`, a temp store (`E2EStore`), and fakes.

**UI Tests (`drinkpulseUITests/`, XCTest for now, mandatory for every user-facing feature):**
- Organized by feature under `drinkpulseUITests/Features/{AddDrink,Dashboard,History,Insights,Onboarding,Settings,Shell}`.
- Accessibility audits: `drinkpulseUITests/Features/Shell/AccessibilityAuditUITests.swift`, plus per-feature `*AccessibilityAuditUITests.swift` files (Dashboard, History, AddDrink, Insights, Settings, Onboarding), with shared support in `AccessibilityAuditSupport.swift`.
- Dynamic Type (up to AX5): `*DynamicTypeUITests.swift` per feature, plus `Settings/PreferencePickerAX5UITests.swift` (preference pickers at AX5; the test header explains why one picker stands for five).
- Integrity regressions driving the real screen: `drinkpulseUITests/Features/History/EditVolumeIntegrityUITests.swift`, `EditStrengthIntegrityUITests.swift`.
- Import and export: `drinkpulseUITests/Features/Settings/CSVImportUITests.swift` (seeded by `drinkpulse/UITestSeed+CSVImport.swift`), `ExportUITests.swift`.
- Startup and error screens: `drinkpulseUITests/Features/Shell/StartupErrorUITests.swift`, `StartupErrorVariantsUITests.swift`.
- Launch: state is driven by launch arguments and gated test hooks (`drinkpulse/UITestSeed.swift`, `UITestSeed+DeleteAll.swift`, `UITestSeed+Fixtures.swift`, `UITestSeed+StoreFailure.swift`, `UITestSeed+HistorySearch.swift`, `UITestSeed+CSVImport.swift`). Prefer driving the real UI over back-door state.

**Locale:**
- Always launch with an explicit locale via `XCUIApplication.dpMake(locale:)` (`drinkpulseUITests/Features/Shell/UITestLaunch.swift`), never depend on the simulator locale. The simulator locale on the owner's machine is not English.
- Do not match system-process UI (share sheets, system alerts) by localized label; use stable identifiers or button position.

**E2E Tests:** Not used beyond the XCUI flows above.

## Common Patterns

**Async Testing (Swift Testing):**
```swift
@Test func save_recordsGrams_whenAuthorized() async throws {
    let store = FakeHealthStore()
    let service = HealthService(store: store)
    try await service.save(event: makeEvent())
    #expect(store.savedGrams == [19.725])
}
```
Cancellation and ordering use explicit `Task` handles and a gated fake (`SlowNotificationCenter.swift`); do not rely on `sleep` for ordering when a gate can be used.

**Error Testing:**
```swift
@Test func save_throwsAndCounts_whenStoreFails() async {
    let store = FakeHealthStore()
    store.throwOnSave = true
    let service = HealthService(store: store)
    await #expect(throws: FakeHealthError.self) {
        try await service.save(event: makeEvent())
    }
    #expect(store.saveCount == 1)
}
```

**Regression tests:** Every fixed bug gets a test that fails first. Name the test after the behaviour that regressed (e.g. `HealthServiceBulkRemoveTests.swift`, `NotificationDelegateAssignmentTests.swift`).

**Gaps and risks:**
- Legacy naming is concentrated in 39 unit files (281 `test_` occurrences, inside Swift Testing suites). New files must use the descriptive style.
- Only two unit files are XCTest (performance). Every UI test is XCTest until the FB25692723 exception is lifted; new UI tests follow the XCTest form above, not Swift Testing.
- No test plan file, so the scheme default decides what runs; the UI suite is part of the default test action.
- The 90% overall and 100% Domain targets are not verified by a current run; see Coverage.

---

*Testing analysis: 2026-12-18*
