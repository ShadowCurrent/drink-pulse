---
last_mapped_commit: 3780b441dadd1183feb5032d3ef2bd22a62637c9
last_mapped_at: 2026-12-13
---
# Testing Patterns

**Analysis Date:** 2026-12-13

## Test Framework

**Runner:**
- Swift Testing (`import Testing`, `@Test`, `@Suite`, `#expect`) for unit tests: about 2,570 `#expect` calls across about 150 test files in `drinkpulseTests/`.
- XCTest (`XCTestCase`) for UI tests in `drinkpulseUITests/` and for two performance suites: `drinkpulseTests/Performance/ScreenComputePerformanceTests.swift`, `drinkpulseTests/Features/History/HistoryViewModelTests.swift` (`HistoryViewModelPerformanceTests`).
- Config: no `.xctestplan` file in the repository; the scheme's default test action is used. Test targets are `PBXFileSystemSynchronizedRootGroup`s, so new files need no `project.pbxproj` edits.

**Assertion Library:**
- Swift Testing `#expect` for unit tests (new tests must use it, per AGENTS.md).
- `XCTAssert*` only in legacy XCTest files and UI tests.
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

# Full suite (~25 min): NEVER started by an agent; always proposed to the owner.
```
Xcode MCP `RunSomeTests` is the preferred interface for scoped runs when Xcode is open with `drinkpulse.xcodeproj`. The full suite (`RunAllTests`) is proposed, never started, by agents.

## Test File Organization

**Location:**
- Mirror the production tree by feature. A test for `drinkpulse/<Path>/Foo.swift` lives at `drinkpulseTests/<Path>/FooTests.swift`.
  - `drinkpulse/Domain/AlcoholUnit.swift` → `drinkpulseTests/Domain/AlcoholUnitTests.swift`
  - `drinkpulse/Features/Dashboard/DashboardViewModel.swift` → `drinkpulseTests/Features/Dashboard/DashboardViewModelTests.swift`
  - `drinkpulse/Services/ReminderService.swift` → `drinkpulseTests/Services/ReminderServiceTests.swift`
- Top-level test folders: `drinkpulseTests/{DesignSystem,Diagnostics,Domain,Features,Performance,Services}`.
- Never place a test at the target root.

**Naming:**
- Unit test type: `<Subject>Tests`, e.g. `AlcoholCalculationTests`, `ReminderServiceTests`.
- Split large suites by concern with `+Suffix` files: `HealthServiceTests+Authorization.swift`, `HealthServiceTests+ErrorPaths.swift`, and by behaviour: `HealthServiceConcurrencyTests.swift`, `HealthServiceOrderingTests.swift`, `WeeklySummaryServiceCancellationTests.swift`, `ReminderServiceCancellationTests.swift`.
- Test names describe behaviour. Two styles coexist:
  - Swift Testing with a display-name string: `@Test("offset is zero under Reduce Motion")` (`drinkpulseTests/DesignSystem/FirstRunRevealTests.swift`).
  - Descriptive identifier: `@Test func zeroVolumeGivesZeroAlcohol()`, `@Test func makeRequest_buildsRepeatingTrigger_atGivenHourMinute()`.
  - Legacy: `func test_...` (about 235 occurrences, XCTest-style). Keep legacy names in existing files; new files use the descriptive style.
- UI test type: `<Feature><Aspect>UITests`, e.g. `drinkpulseUITests/Features/Settings/ExportUITests.swift`, `SettingsDynamicTypeUITests.swift`.

**Structure:**
```
drinkpulseTests/
├── DesignSystem/   Diagnostics/   Domain/   Features/<X>/   Performance/   Services/
drinkpulseUITests/
└── Features/<X>/   (Insights, Settings, Shell)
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
- Use `struct` suites; `@MainActor` on the suite when it touches `@MainActor` types (view models, services, `ConsumptionEvent`).
- `@Suite` is used where a suite needs a display name (`@Suite struct WithMotionTests`); otherwise a bare struct.
- `// MARK: -` groups tests by subject method or rule.
- Private `let` constants (`eps`) for tolerances; no shared mutable state between tests.

**Patterns:**
- Setup: a `private func makeX()` builder per suite, creating fresh instances per test (e.g. `makeDefaults()` returns `UserDefaults(suiteName: "test.reminder.\(UUID().uuidString)")`, isolating persistence per test).
- Teardown: none needed for in-memory and isolated defaults. Cancellation/timer tests cancel explicitly (see `ReminderServiceCancellationTests.swift`).
- In-memory SwiftData for view models and integration-shaped tests:
```swift
let container = try ModelContainer(
    for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
    configurations: ModelConfiguration(isStoredInMemoryOnly: true)
)
```
(see `drinkpulseTests/Features/Dashboard/DashboardViewModelTests.swift`, `drinkpulseTests/Features/Insights/InsightsViewModelTests.swift`, `drinkpulseTests/Features/Settings/DeleteAllDataTests.swift`).
- Assertion pattern: `#expect(value == expected)` for exact values, `#expect(abs(a - b) < eps)` for doubles, `#expect(throws: ...)` for error paths.

## Mocking

**Framework:** None (no Mockingbird/Cuckoo). Hand-written fakes that conform to the production protocol.

**Seams (production protocols that tests fake):**
- `NotificationScheduling` → `FakeNotificationCenter` (`drinkpulseTests/Services/ReminderServiceTests.swift`), `SlowNotificationCenter.swift`, `UITestNotificationCenter` in production for UI tests (`drinkpulse/Services/UITestNotificationCenter.swift`).
- `HealthWriting` → `FakeHealthStore` (`drinkpulseTests/Services/FakeHealthStore.swift`).
- `PasteboardService` → `FakePasteboard.swift`.
- `StorageCapacityService` → `FakeStorageCapacity.swift`.
- `ProtectedDataService` → `FakeProtectedData.swift`.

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
- `@unchecked Sendable` is accepted in test fakes only; production code must satisfy Sendable without it.
- Error fakes: a dedicated `enum FakeHealthError: Error { case save, delete, query, auth }` per fake family, or a private `struct TestError: Error {}`.
- Call-count closures: `CallCounter` with `countingCenter(_:_:)` wraps a dependency to count access.
- Production UI-test doubles (`UITestHealthStore.swift`, `UITestNotificationCenter.swift`) are selected by launch arguments, not by test code.

**What to Mock:**
- Platform capabilities behind a protocol: UserNotifications, HealthKit, pasteboard, file-protection state, storage capacity, clock/calendar where relevant.
- Failure modes: authorization denied, throws on save/delete/query, cancellation mid-flight.

**What NOT to Mock:**
- Domain calculations (`ConsumptionEvent`, `AlcoholUnit`, `GuidelineChoice`, `RiskLevel`). Test with real inputs.
- SwiftData itself: use an in-memory `ModelContainer`, not a fake context.
- View models: test them directly with real value inputs (`events`, `profile`, `now`, `calendar`).

## Fixtures and Factories

**Test Data:**
- Inline construction per test, with explicit category and icon: `ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")`. Named factories are private helpers in the suite file.
- Realistic amounts are used (500 ml beer at 5 %, 125 ml wine at 12 %, 50 ml spirit at 40 %, US 355 ml drink).
- Boundary values are tested explicitly: `volumeMl: 0`, `abv: 0`, `abv: 1.0`, `quantity: 10`, NaN handling in `RiskLevel.isOverLimit`.

**Shared test helpers:** `drinkpulseTests/DesignSystem/ContrastRatio.swift` (WCAG contrast computation used by `DPSemanticColorsTests.swift`, `RiskToneTests.swift`).

**Location:**
- Fakes and shared helpers sit beside the tests that use them under `drinkpulseTests/Services/` (`Fake*.swift`).
- UI-test helpers sit beside the feature: `drinkpulseUITests/Features/Shell/UITestTabs.swift`, `UITestCalendar.swift`, `UITestLaunch.swift`, `AccessibilityAuditSupport.swift`, `Settings/FormSwitchSupport.swift`.

## Coverage

**Requirements (AGENTS.md):**
- Overall testable code: at least 90 % line coverage.
- Domain (`drinkpulse/Domain/`): 100 %.
- View models: at least 90 %.
- Services (`drinkpulse/Services/`): at least 85 %; happy path plus denied/error paths through the injected protocol.
- Excluded from denominator: SwiftUI layout, SwiftData persistence internals, `@main`, generated localization accessors, presentation-only modifiers.

**View Coverage:**
```bash
xcrun xccov view --report --only-targets build/Logs/Test/*.xcresult
```

Coverage is not re-measured during documentation mapping; treat the figures above as targets, not measured results.

## Test Types

**Unit Tests (`drinkpulseTests/`):**
- Domain calculations, guideline limits, unit conversions, risk classification, weekly summary calculator, import/export parsing (`drinkpulseTests/Domain/DataTransfer/`).
- View model logic via `@MainActor` suites with in-memory SwiftData.
- Services via injected fakes: `ReminderServiceTests`, `HealthServiceTests` family, `WeeklySummaryServiceTests` family, `NotificationActionHandlerTests`.
- Persistence/startup pipeline: `drinkpulseTests/Features/Shell/ContainerLoaderTests.swift`, `drinkpulseTests/Domain/Persistence/` tests.
- Design-system tokens and motion: `DPMotionTests`, `WithMotionTests`, `FirstRunRevealTests`, `ArcShapeTests`.
- Performance: `drinkpulseTests/Performance/ScreenComputePerformanceTests.swift` (XCTest `measure`-style).
- Diagnostics: `drinkpulseTests/Diagnostics/ViewLoadLoggerTests.swift`.

**Integration Tests:** No separate target. Integration-shaped checks use an in-memory `ModelContainer` plus fakes.

**UI Tests (`drinkpulseUITests/`, XCUITest, mandatory for every user-facing feature):**
- Organized by feature under `drinkpulseUITests/Features/{Insights,Settings,Shell}`.
- Accessibility audits: `AccessibilityAuditUITests.swift`, `InsightsAccessibilityAuditUITests.swift`, `SettingsAccessibilityAuditUITests.swift`, with `AccessibilityAuditSupport.swift`, `AccessibilityAuditOcclusion.swift`, `SettingsAuditExemptions.swift`.
- Dynamic Type (up to AX5): `InsightsDynamicTypeUITests.swift`, `SettingsDynamicTypeUITests.swift`.
- Startup and error screens: `StartupErrorUITests.swift`, `StartupErrorVariantsUITests.swift`.
- Launch: state is driven by launch arguments and gated test hooks (`drinkpulse/UITestSeed.swift`, `UITestSeed+DeleteAll.swift`, `UITestSeed+Fixtures.swift`, `UITestSeed+StoreFailure.swift`). Prefer driving the real UI over back-door state.

**Locale:**
- Always launch with an explicit locale via `XCUIApplication.dpMake(locale:)` (`drinkpulseUITests/Features/Shell/UITestLaunch.swift`), never depend on the simulator locale (the simulator is Polish on this machine).
- Do not match system-process UI (share sheets, system alerts) by localized label; use stable identifiers or button position.

**E2E Tests:** Not used beyond XCUITest flows above.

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
Cancellation and ordering use explicit `Task` handles and a slow fake (`SlowNotificationCenter.swift`); do not rely on `sleep` for ordering when a gate can be used.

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
- About 90 of 150 unit test files use the legacy `test_` naming or XCTest; new code must use Swift Testing.
- Two XCTest performance suites use wall-clock budgets; they can be flaky on loaded simulators.
- No test plan file, so the scheme default decides what runs; the UI suite is part of the default test action.

---

*Testing analysis: 2026-12-13*
