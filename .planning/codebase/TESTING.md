---
last_mapped_commit: e8c676a0e51bc7398fe339dec5c2a73cb865fe92
last_mapped_at: 2026-12-22
---
# Testing Patterns

**Analysis Date:** 2026-12-22

Required rules live in `AGENTS.md` (Testing, Quality gates). This document records how the tests are built.

## Test Framework

**Runner:**
- Unit (`drinkpulseTests/`): Swift Testing (`@Test`, `#expect`, `#require`). XCTest remains only for `measure` performance tests: `drinkpulseTests/Performance/ScreenComputePerformanceTests.swift` and the `HistoryViewModelPerformanceTests` class in `drinkpulseTests/Features/History/HistoryViewModelTests.swift`.
- UI (`drinkpulseUITests/`): XCTest with XCUIAutomation. No UI test uses Swift Testing.
- Config: scheme `drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme` (autocreated test plan, no `.xctestplan` file; unit target `parallelizable = "NO"`).

**UI framework exception:** on Xcode 27.3, Swift Testing UI tests do not reattach on the second `launch()` of a run (FB25692723). Write launching UI tests in XCTest. Recheck on each new Xcode by porting `drinkpulseUITests/Features/Settings/ReminderSettingsUITests.swift`.

**Run Commands:**
```bash
# Scoped run (default)
xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" \
  -only-testing:drinkpulseTests/SomeAreaTests \
  -only-testing:drinkpulseUITests/SomeAreaUITests

# Coverage
xcodebuild test ... -enableCodeCoverage YES -derivedDataPath build/
xcrun xccov view --report --only-targets build/Logs/Test/*.xcresult
```

Never start the full suite. Propose it to the owner, who decides, and record the decision. Use Xcode MCP (`RunSomeTests`) in the main checkout and `xcodebuild` in a worktree.

## Test File Organization

**Location:** separate targets that mirror `drinkpulse/`.

```
drinkpulseTests/
  DesignSystem/  Diagnostics/  Performance/  Services/
  Domain/{DataTransfer/(Fixtures/), DrinkStatistics/, Persistence/}
  Features/{AddDrink,Dashboard,History,Insights,Onboarding,Settings,Shell}/
drinkpulseUITests/
  Features/{AddDrink,Dashboard,History,Insights,Onboarding,Settings,Shell}/
```

**Naming:**
- `FooTests.swift`; splits as `FooTests+Topic.swift` (`DashboardViewModelTests+PeriodWindows.swift`).
- UI: `<Feature><Behavior>UITests.swift`, `<Screen>AccessibilityAuditUITests.swift`, `<Screen>DynamicTypeUITests.swift`.
- Helpers and fakes sit beside their tests (`Services/FakeHealthStore.swift`, `Domain/Persistence/StoreOpenHarness.swift`).
- All targets are file-system synchronized: creating the file in the folder adds it. Check that the new test name appears in the test log.

**Test names:** `subject_behavior_whenCondition`. Unit tests mix two forms, with and without the `test_` prefix (`schedule_addsExactlyOneRequest_withReminderIdentifier`, `test_fraction_isZero_whenLimitIsZero`). Follow the form of the file being edited. XCTest methods need `test_`.

## Test Structure

```swift
// drinkpulseTests/Services/ReminderServiceTests.swift
@MainActor
struct ReminderServiceTests {
    ...
    @Test func makeRequest_buildsRepeatingTrigger_atGivenHourMinute() {
        let service = ReminderService(center: FakeNotificationCenter(), defaults: makeDefaults())
        let request = service.makeRequest(hour: 21, minute: 0)

        let trigger = request.trigger as? UNCalendarNotificationTrigger
        #expect(trigger?.repeats == true)
```

**Patterns:**
- `@MainActor` struct suites; `@Suite` is optional.
- Setup through `make...()` helper functions, not stored state; teardown with `defer`.
- `@Suite(.serialized)` only where global state is shared (`Services/NotificationActionHandlerTests.swift`, `HealthWriteHooksTests.swift`, `NotificationDelegateAssignmentTests.swift`).
- `// MARK: -` groups tests by member under test.
- Unwrap with `try #require(...)`.

**Parameterized tables** for calculation rules, with a count guard:

```swift
// drinkpulseTests/Domain/RiskLevelLimitToleranceTests.swift
    @Test(arguments: cases)
    func level_matchesOwnerPinnedLevel(_ testCase: Case) {
        #expect(RiskLevel.from(pct: Self.percent(of: testCase)) == testCase.level)
    }
```

The `Case` type is `nonisolated`, `Sendable` and `CustomTestStringConvertible`.

## Mocking

**Framework:** none. Hand-written fakes conform to the service protocol.

| Protocol | Fake |
|----------|------|
| `HealthWriting` | `drinkpulseTests/Services/FakeHealthStore.swift` |
| `NotificationScheduling` | `FakeNotificationCenter` in `Services/ReminderServiceTests.swift`, `Services/SlowNotificationCenter.swift` |
| `ProtectedDataProviding` | `Services/FakeProtectedData.swift` |
| `PasteboardWriting` | `Services/FakePasteboard.swift` |
| `StorageCapacityProviding` | `Services/FakeStorageCapacity.swift` |

`Features/Shell/FakeTransitionCoordinator.swift` fakes a UIKit coordinator.

Fakes expose scripted inputs and recorded calls:

```swift
// drinkpulseTests/Services/FakeStorageCapacity.swift
struct FakeStorageCapacity: StorageCapacityProviding {
    let available: Int64?

    func availableForImportantUsage(at url: URL) -> Int64? { available }
}
```

Closure seams cover failures without a protocol:

```swift
// drinkpulseTests/Features/Settings/DeleteAllDataTests+Failures.swift
        let outcome = await DeleteAllData.run(in: fx.context, profile: fx.profile, healthService: fx.service,
                                              recoveryRoot: fx.recoveryRoot, save: failingSave)
```

**What to Mock:** platform capabilities (HealthKit, notifications, protected data, pasteboard, disk capacity), file operations (`StoreFileOps`), save/open closures.

**What NOT to Mock:** domain calculations, services, SwiftData. Use a real in-memory container or a real store in a temp directory.

## Fixtures and Factories

**In-memory container:**

```swift
// drinkpulseTests/Features/Insights/InsightsViewModelTests.swift
    func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }
```

**Isolated defaults:** `UserDefaults(suiteName: "test.reminder.\(UUID().uuidString)")!`. Never use `.standard` for state a test writes.

**Location:**
- JSON backups: `drinkpulseTests/Domain/DataTransfer/Fixtures/`, loaded from the test bundle by `BackupFixtureLoader` (never from a repository path). Use sanitized data only.
- Statistics: `Domain/DrinkStatistics/DrinkStatisticsFixture.swift`.
- Migrations and store failures: `Domain/Persistence/MigrationFixtures*.swift`, `StoreFailureFixture*.swift`, `StoreOpenHarness.swift`, `GoldenSchemaTable*.swift`, `SchemaV99+TestOnly.swift`. Temp directories only, never the host app's Application Support.

**Schema changes:** a new schema version needs matching migration fixtures, property coverage (`MigrationPropertyCoverage*.swift`, guarded by `MigrationPropertyCoverageGuardTests.swift`) and golden hashes (`SchemaGoldenHashTests.swift`, `CurrentSchemaDigestTests.swift`).

## Async and Error Testing

```swift
// drinkpulseTests/Domain/DataTransfer/DataImporterEdgeCaseTests.swift
        #expect(throws: ImportError.self) {
            try DataImporter().importData(badData, into: context)
        }
```

- Assert a specific case where the error is `Equatable`: `#expect(throws: Failure.move)` (`Domain/Persistence/StoreBootstrapTests+Rollback.swift`).
- Async tests are `async throws` and await the production call directly.
- Concurrency tests poll with `Task.yield` under a deadline instead of fixed sleeps (`Services/SlowNotificationCenter.swift`, `HealthServiceConcurrencyTests.swift`).

## UI Tests

**Setup:**

```swift
// drinkpulseUITests/Features/Settings/ReminderSettingsUITests.swift
    private func launchApp(locale: UITestLocale = .english) {
        app = XCUIApplication.dpMake(locale: locale)
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
        ]
        app.launch()
    }
```

- Create the app with `XCUIApplication.dpMake(locale:)` (`Features/Shell/UITestLaunch.swift`), which pins language and region independently of the simulator.
- Class is `@MainActor final class ...: XCTestCase`. `continueAfterFailure = false` for flows, `true` for audits and Dynamic Type sweeps.
- Wait with `waitForExistence(timeout:)` (5 to 15 s). A few gesture tests use `usleep` or `Thread.sleep`; do not add more for plain waiting.
- Reuse helpers: `UITestTabs.swift` (`dpTab`, `dpScroll`), `tapSwitch` (`Settings/FormSwitchSupport.swift`), `AddDrink/AddDrinkSheetQueries.swift`, `History/HistoryUITestElements.swift`, `Onboarding/OnboardingWalk.swift`, `Shell/UITestCalendar.swift`.

**Launch arguments** (handled in `drinkpulse/UITestSeed*.swift`, Debug only): `-dp_uitest YES` (test container), `-dp_onboarding_done YES`, `-dp_force_onboarding YES`, `-dp_uitest_dataset multiday|historysearch|...`, `-dp_uitest_unit metric`, `-dp_color_scheme system`, plus failure hooks such as `-dp_uitest_force_export_fetch_failure YES`.

**Accessibility audits:** use `assertNoAuditIssues(in:types:screen:variant:...)` from `Features/Shell/AccessibilityAuditSupport.swift`, which wraps `performAccessibilityAudit`, with launch arguments from `Shell/AuditLaunch.swift` and `pinAppearance(_:)`. Variants cover standard, dark and AX5. Exemptions are narrow, per call and owner-decided; do not add a global allow-list or exclude an audit type.

**Skips:** `XCTSkipIf` / `XCTSkipUnless` for device conditions (`History/ReduceMotionHistoryUITests.swift`, `Shell/AccessibilityAuditUITests.swift`).

**System UI:** match system-owned elements by identifier or position, not localized label.

## Coverage

**Requirements** (`AGENTS.md`): Domain 100%, view models at least 90%, services at least 85%, overall testable code at least 90%. No automated gate; check by hand.

**Last overall figure found:** app 93.42%, from `.planning/milestones/v1.4-quick/260718-vgy-fix-bug-insights-month-week-view-drinkfr/260718-vgy-SUMMARY.md` (dated 2026-07-18). Not current. Later `docs/DEVLOG.md` entries record per-file or per-layer results of scoped runs only, as far as searched.

**View Coverage:** commands above, or Xcode MCP `GetCodeCoverage` after a test run.

## Test Types

**Unit Tests:** domain calculations, view models, services through fakes, design-system rules (contrast ratios in `DesignSystem/DPSemanticColorsTests.swift` with `ContrastRatio.swift`, rendering with `ImageRenderer` in `SearchMatchRowRenderingTests.swift`).

**Integration Tests:** store open, backup, recovery and migration on real temp stores (`Domain/Persistence/`); export/import round trips (`Domain/DataTransfer/`).

**E2E Tests:** XCUITest in `drinkpulseUITests/`: flows, data integrity, accessibility audits, Dynamic Type, Reduce Motion, Polish locale.

**Performance Tests:** XCTest `measure` in `drinkpulseTests/Performance/` and `HistoryViewModelTests.swift`.

---

*Testing analysis: 2026-12-22*
