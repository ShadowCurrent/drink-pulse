---
last_mapped_commit: a0527f75b958c60e50f06b7512ea32a703991bc7
last_mapped_at: 2026-12-25
---
# Testing Patterns

**Analysis Date:** 2026-12-25

## Test Framework

**Runner:**
- Unit tests (`drinkpulseTests/`): Swift Testing. XCTest remains in two files: `drinkpulseTests/Performance/ScreenComputePerformanceTests.swift` (`measure`) and `drinkpulseTests/Features/History/HistoryViewModelTests.swift` (which also uses Swift Testing).
- UI tests (`drinkpulseUITests/`): XCTest with XCUIAutomation. `AGENTS.md` gives the reason (FB25692723) and says when to try Swift Testing again.
- Size by a source scan on 2026-12-31: 2368 Swift Testing functions (parameterized tests count once) and 493 UI test methods.
- Config: the shared scheme `drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme`. There is no `.xctestplan` file; the scheme autocreates its plan. The unit test target has `parallelizable = "NO"`.

**Assertion Library:**
- Unit: `#expect`, `try #require`, `Issue.record`.
- UI: `XCTAssert…`, `XCTUnwrap`, always with a message that says what the user should see.

**Run Commands:**

Use Xcode MCP in the main checkout: `RunSomeTests` with the classes of the changed area. Check that the active run destination is an iOS 27 simulator first. In a worktree, use the CLI:

```bash
xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" \
  -enableCodeCoverage YES -derivedDataPath build/ \
  -only-testing:drinkpulseTests/SomeAreaTests \
  -only-testing:drinkpulseUITests/SomeAreaUITests

xcrun xccov view --report --only-targets build/Logs/Test/*.xcresult   # Coverage
```

Never start the full suite. Propose it to the owner at the end of a task (`AGENTS.md`).

## Test File Organization

**Location:**
- Separate targets that mirror the source tree: `drinkpulse/Domain/AlcoholUnit.swift` has `drinkpulseTests/Domain/AlcoholUnitTests.swift`. UI tests go in `drinkpulseUITests/Features/<Feature>/`.
- All targets are file-system-synchronized, so a new file needs no project edit. The widget extension has no test target; its logic is in `drinkpulse/Domain/Widget/` and tested there.

**Naming:**
- Unit: `<Type>Tests.swift`. Split by topic with `<Type>Tests+Topic.swift` (an extension of the same suite) or `<Type><Topic>Tests.swift` (its own suite).
- UI: `<Subject>UITests.swift`. Helpers have no `Tests` suffix: `UITestLaunch.swift`, `AddDrinkSheetQueries.swift`.
- `+` in a source name is usually dropped or folded into the suite of the main type: `Calendar+Days.swift` has `CalendarDaysTests.swift`. Some small types are tested through a neighbour, so search for the type name before you add a new file.

**Structure:**
```
drinkpulseTests/
├── DesignSystem/          # Tokens, contrast, layout measurements (ContrastRatio.swift helper)
├── Diagnostics/
├── Domain/
│   ├── DataTransfer/      # Export, import, merge; Fixtures/*.json
│   ├── DrinkStatistics/
│   └── Persistence/       # Migration, store open, recovery; the largest fixture set
├── Features/<Feature>/    # View models and feature logic
├── Performance/
├── Services/              # Services and the Fake*/Slow* doubles
└── TestZone.swift         # Time zone helper
drinkpulseUITests/Features/
├── <Feature>/
└── Shell/                 # Shared launch, tab, locale and audit helpers
```

## Test Structure

**Suite Organization:**
```swift
@MainActor
struct HealthServiceTests {

    func makeEvent() -> ConsumptionEvent {
        ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
    }

    // MARK: - Availability / authorization gating

    @Test func write_doesNothing_whenHealthUnavailable() async {
        let fake = FakeHealthStore()
        fake.available = false
        let service = HealthService(store: fake)
        let event = makeEvent()

        await service.write(event)

        #expect(fake.saveCount == 0)
        #expect(event.healthKitUUID == nil)
    }
}
```

**Patterns:**
- Suites are `@MainActor struct`. `@Suite` is written only sometimes. Use `@Suite(.serialized)` when tests share process state, as `drinkpulseTests/Services/HealthWriteHooksTests.swift` does for `UserDefaults.standard`.
- Name tests `subject_expectation_whenCondition`. `AGENTS.md` shows a `test_` prefix, but fewer than a fifth of the unit tests have it. Follow the file you edit. UI tests need the prefix for XCTest discovery.
- Setup: small `makeX()` factory methods in the suite. There is no shared base class for unit tests.
- Teardown: `defer`, or the closure form `Fixture.with { ... }` when files or permissions must be restored.
- Compare floating-point values with a tolerance: `#expect(abs(event.pureAlcoholGrams - 19.725) < 1e-9)`.
- Use `@Test(arguments:)` for tables. Argument types conform to `CustomTestStringConvertible` for readable output (`Look`, `StoreFailureCategory`).
- A regression test has a doc comment with the finding or decision it protects.

## Mocking

**Framework:** None. Doubles are written by hand and conform to the service protocol.

| Double | Replaces | File |
|--------|----------|------|
| `FakeHealthStore` | `HealthWriting` | `drinkpulseTests/Services/FakeHealthStore.swift` |
| `SlowHealthStore` | `HealthWriting`; wraps `FakeHealthStore` and suspends in each store call; `onFirstSave` runs between the first write and its return | `drinkpulseTests/Services/SlowHealthStore.swift` |
| `FakeNotificationCenter` | `NotificationScheduling` | `drinkpulseTests/Services/ReminderServiceTests.swift` (not its own file) |
| `SlowNotificationCenter` | `NotificationScheduling`; holds the first `add` until `release()` | `drinkpulseTests/Services/SlowNotificationCenter.swift` |
| `FakePasteboard` | `PasteboardWriting` | `drinkpulseTests/Services/FakePasteboard.swift` |
| `FakeProtectedData` | `ProtectedDataProviding`; scripted readings and signals | `drinkpulseTests/Services/FakeProtectedData.swift` |
| `FakeStorageCapacity` | `StorageCapacityProviding` | `drinkpulseTests/Services/FakeStorageCapacity.swift` |
| `FakeTransitionCoordinator` | `UIViewControllerTransitionCoordinator` | `drinkpulseTests/Features/Shell/FakeTransitionCoordinator.swift` |

**Patterns:**
```swift
final class FakeHealthStore: HealthWriting, @unchecked Sendable {
    var status: HealthAuthStatus = .authorized   // scripted input
    var throwOnSave = false                      // scripted failure
    private(set) var saveCount = 0               // recorded call

    func save(grams: Double, date: Date, eventUUID: UUID) async throws -> UUID {
        saveCount += 1
        if throwOnSave { throw FakeHealthError.save }
        ...
    }
}
```

For one-off failures, pass a closure to the seam of the production code instead of a new double: the `save:` parameter of `ProfileSetupViewModel.save(in:save:)`, of `TemplateActions` and of `DrinkFormSave.insert` (which also has `addTemplate:`), or `using:` of `PersistenceFetch.all(_:in:using:)`.

**What to Mock:**
- The protocols in `drinkpulse/Services/`, the clock, free space, protected data, and file operations (`StoreFileOps`).

**What NOT to Mock:**
- SwiftData: use a real in-memory container, or a real store file for migration and recovery.
- Domain calculations: test them with real inputs and hand-checked results.
- Anything below the service protocol (HealthKit, `UNUserNotificationCenter`).

## Fixtures and Factories

**SwiftData in memory:** suites define a private helper of this form. It is repeated in many files; there is no shared version.

```swift
private func makeContainer() throws -> ModelContainer {
    try ModelContainer(
        for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
}
```

Keep the container alive for the whole test.

**UserDefaults:** use a private suite: `UserDefaults(suiteName: "test.reminder.\(UUID().uuidString)")!`.

**Dates and zones:** use `TestZone.calendar(_:)` and `TestZone.date(...)` (`drinkpulseTests/TestZone.swift`), so results do not depend on the zone of the Mac.

**Domain and feature fixtures:**
- `DrinkStatisticsFixture` (`drinkpulseTests/Domain/DrinkStatistics/`) and `YourDrinksFixture` (`drinkpulseTests/Features/Insights/YourDrinks/`): the worked example of plan 0053.
- `RecoveredCopyFixture` (`drinkpulseTests/Domain/Persistence/Recovery/`): a private recovery root with copies of any schema version.
- `RecoveredDataHarness` (`drinkpulseTests/Features/Recovery/`): a `RecoveredDataModel` with scripted copy contents, a read journal and a `ReadGate`.
- `BackupFixtureLoader` (`drinkpulseTests/Domain/DataTransfer/`): loads `Fixtures/probe-export-v2.json` and `Fixtures/sanitized-export-v2.json` from the test bundle.

All fixture data is synthetic. Never use a real export. The `drinkpulse-backup-*.json` and `drinkcontrol.csv` files in the repo root are untracked and are not fixtures.

### Migration and store fixtures

All in `drinkpulseTests/Domain/Persistence/`:

| Helper | Purpose |
|--------|---------|
| `MigrationFixtures` and its `+LegacyV2V3`, `+V4`, `+V5`, `+V6`, `+V7` files | Seed a real store file for each version: `seedV1Store(at:)` to `seedV7Store(at:)`. V1 to V6 use the frozen snapshots, V7 uses the live classes. `seedV6StoreWithManyLinks(at:)` has 40 drinks linked to 3 templates. |
| `StoredProfileValues`, `StoredTemplateValues`, `EventValues` (`MigrationFixtureValues.swift`) | Plain copies of model values, for comparison across opens |
| `MigrationFixtures+Throwing.swift` | Plans whose stage throws: `ThrowingWillMigratePlan`, `ThrowingDidMigratePlan`, `InterruptedFirstMigrationPlan` |
| `MigrationFixtures+Killed.swift` | `KilledFirstMigrationPlan`, `KilledSecondMigrationPlan`; `KilledProcessImage` keeps the files that a killed process would leave |
| `MigrationPropertyCoverage` with `PropertyAssertionLedger` | Fails when a stored property is not registered, is seeded with its default, or has no assertion after migration |
| `GoldenSchemaTable`, `GoldenSchemaVerdict.swift`, `SchemaFingerprint` | Pinned structure and store hashes of each shipped schema, checked by `SchemaGoldenHashTests` |
| `SchemaV99` (`SchemaV99+TestOnly.swift`) | A schema newer than the app. Must stay in the test target. |
| `StoreFailureFixture` | One broken store per `StoreFailureCategory`: garbage, empty, truncated, unreadable, readOnlyDirectory, unknownModelVersion, storeNewerThanApp, mainWithoutWal |
| `StoreErrorShape` | Pins which `SwiftDataError` an open throws |
| `StoreOpenHarness` | `StoreOpenCoordinator` with scripted seams |
| `E2EStore` | Launches against a temp directory through the production `StoreOpenEnvironment` |
| `DiskUsageMeter`, `StoreBootstrap+TestRoots.swift` | Disk use measurement and private test roots |

**For a new schema version:**
1. Freeze the old shape and move its seed to the snapshot types (for V6: `MigrationFixtures+V6.swift`).
2. Add a seed for the new version and a `MigrationV<N>ToV<N+1>Tests.swift` that opens real files.
3. Add a registry file `MigrationPropertyCoverage+V<N+1>.swift` and include it in `MigrationPropertyCoverage.all`.
4. Append a row to `GoldenSchemaTable` in a new file. Paste the entry that the failing `SchemaGoldenHashTests` prints. Never regenerate an existing row for a structural change.
5. Update the plans in `+Throwing` and `+Killed`, `RecoveredCopyFixture.Seed`, and `SchemaV99`.

## UI Tests

**Launch pattern:**
```swift
@MainActor
final class ExportUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws { continueAfterFailure = false }

    private func launchApp(extraArguments: [String] = []) {
        app = XCUIApplication.dpMake()   // pinned to English, en_US
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES"] + extraArguments
        app.launch()
    }
}
```

**Shared helpers** (in `drinkpulseUITests/Features/`):
- `Shell/UITestLaunch.swift`: `XCUIApplication.dpMake(locale:)`, `dpSetLocale(_:)`. Always create the app with `dpMake`.
- `Shell/UITestTabs.swift`: `UITestTabs.today`, `dpTab(_:)` (works in both tab bar layouts), `dpScroll(by:)`.
- `Shell/UITestCalendar.swift`: the calendar the app runs under. Use it instead of `Calendar.current` for week and month math.
- `Shell/AuditLaunch.swift`, `Shell/AccessibilityAuditSupport.swift`: accessibility audits (see below).
- `Shell/ScreenSharpness.swift`, `Settings/ScreenColour.swift`: pixel checks on screenshots.
- `Onboarding/OnboardingWalk.swift`, `Recovery/RecoveryUITestCase.swift` (base class), `AddDrink/AddDrinkSheetQueries.swift`, `History/HistoryUITestElements.swift`, `Settings/FormSwitchSupport.swift` (`tapSwitch(_:)`), `Settings/DrinkListQueries.swift` (`dpDrinkList(_:)` launches with the dataset `templates`; also used by the tests of the template form).

**Queries:** prefer accessibility identifiers. The app's own English text is safe. Match system controls by identifier or position, never by label.

**Waiting:** use `waitForExistence(timeout:)`, `waitForNonExistence(timeout:)` or `XCTWaiter` with a predicate. Some older loops use `usleep` between scrolls; do not add fixed pauses where a condition can be awaited.

### Launch arguments and seeding hooks

`UITestSeed` (`drinkpulse/UITestSeed.swift` and its `+Topic` files) reads the arguments. The hooks compile in Debug only; Release gets stubs. `ShellStartup` inserts the fixtures into an empty store once per process.

With `-dp_uitest`:
- the app uses an in-memory SwiftData container, so nothing survives a relaunch;
- `UITestHealthStore` and `UITestNotificationCenter` (`drinkpulse/Services/`) replace HealthKit and the notification center;
- recovery and backup folders are temporary;
- `UITestSeed.resetTransientDefaults()` clears the reminder, weekly summary, Health, appearance and pending-screen defaults at launch. It does not clear `dp_onboarding_done`.

| Argument | Values | Effect |
|----------|--------|--------|
| `-dp_uitest` | `YES` | Turns on test mode. Only its presence is checked. |
| `-dp_onboarding_done` | `YES` | `AppStorage` key, set through the argument domain |
| `-dp_color_scheme` | `system`, `light`, `dark` | `AppStorage` key. It overrides the stored value, so do not use it in a test that changes the appearance. |
| `-dp_health_write_enabled` | `YES` | `AppStorage` key |
| `-dp_force_onboarding` | `YES` | Shows onboarding and seeds nothing |
| `-dp_uitest_dataset` | see below | Chooses the seeded drinks. Default: one beer now. |
| `-dp_uitest_unit` | `UnitSystem` raw value | Default metric |
| `-dp_uitest_add_drink_search` | phrase | Add Drink opens with the phrase in its search field, without an active search |
| `-dp_uitest_guideline` | `GuidelineChoice` raw value | Default WHO |
| `-dp_uitest_no_profile` | `YES` | Drinks without a profile |
| `-dp_uitest_delete_profile_midsession` | `YES` | Deletes the profile after the shell appears |
| `-dp_uitest_provenance` | `YES` | One imperial pint |
| `-dp_uitest_pending_open_insights` | `YES` | Cold launch from the weekly summary |
| `-dp_uitest_warm_weekly_tap` | `YES` | Arms a weekly summary tap while the app runs |
| `-dp_uitest_reduce_motion` | `YES` | Forces Reduce Motion in `DPMotion` |
| `-dp_uitest_switch_zone` | IANA zone | Changes the app's zone after it was in the background |
| `-dp_uitest_force_export_fetch_failure` | `YES` | Export fetch fails |
| `-dp_uitest_force_unreadable_csv` | `YES` | DrinkControl import reads a missing file |
| `-dp_uitest_sample_csv` | `YES` | DrinkControl import reads a synthetic file |
| `-dp_uitest_sample_json` | `YES` | DrinkPulse import reads a synthetic backup with one drink and one template |
| `-dp_uitest_deleteall_failure` | `store`, `health`, `copies`, `both` | Delete All Data step that fails |
| `-dp_uitest_deleteall_slow` | `YES` | Each Health lookup takes four seconds |
| `-dp_uitest_hidden_types` | raw values joined by commas, or `all` | Hides these types in Add Drink |
| `-dp_uitest_template_layout` | `ownSection`, `byCategory` | Layout of the templates |
| `-dp_uitest_hide_recent` | `YES` | Hides Recent |
| `-dp_uitest_template_save_failure` | `YES` | The save of a drink logged with Save as Template fails |
| `-dp_uitest_recovery` | `readable`, `unreadable`, `several`, `handled`, `empty` | Seeds recovered copies; `readable` also has one template that can't be restored |
| `-dp_uitest_recovery_health_failure` | `YES` | First Health save fails |
| `-dp_uitest_force_store_failure` | `YES`, `unknown`, `lowspace`, `cannotopen`, `migrationfailed`, `corrupt`, `corruptunreadable`, `locked` | Startup error screen |
| `-dp_uitest_open_url` | `discard`, `capture` | Answers `openURL` without leaving the app |
| `-dp_uitest_app_store_id` | digits | App Store link target |

Datasets: `multiday`, `paginationstress`, `sameday`, `outsidewindow`, `search`, `historysearch`, `empty`, `overweekly`, `alcoholfreetoday`, `infiniteamount`, `hugeamount`, `tomorrow`, `nozone`, `zeroprecision`, `usatlimit`, `usoverlimit`, `yourdrinks`, `yourdrinkshistory`, `alcoholfreedrinks`, `samenamedrinks`, `categorynames`, `templates` (two visible templates, a hidden one, two drinks). An unknown name silently gives the default beer. The seeds are in `drinkpulse/UITestSeed+Fixtures.swift`, `+YourDrinks.swift`, `+Templates.swift` and `+HistorySearch.swift`.

System arguments in use: `-AppleLanguages` and `-AppleLocale` (through `dpMake`), `-UIPreferredContentSizeCategoryName` (through `AuditLaunch`), and the environment variable `TZ` for time zone tests.

Most hooks check `UITestSeed.isActive`. `-dp_force_onboarding` and `-dp_uitest_pending_open_insights` do not, so always pass `-dp_uitest` with them.

**To add a hook:** put a static property in a `UITestSeed+Topic.swift` file, guard it with `isActive`, document the argument with `///`, and add the same member to the `#else` branch if code outside `#if DEBUG` calls it. Arguments that only `seedFixtures` reads, such as those in `UITestSeed+Templates.swift`, need no Release stub.

**Probes:** one-point elements that exist only in test mode: `dp_health_sample_count` and `dp_shell_state` (`drinkpulse/Features/Shell/RootShellView.swift`), `dp_motion.<site>` (`drinkpulse/DesignSystem/DPMotionProbe.swift`).

### Accessibility audits

- Per-screen classes (`<Screen>AccessibilityAuditUITests`, `<Screen>DynamicTypeUITests`) call `assertNoAuditIssues(...)` or `assertNoAuditIssuesWhileScrolling(...)` from `AccessibilityAuditSupport.swift`. The AX5 variants pass `AuditLaunch.ax5Category`.
- While a SwiftUI `searchable` search is active, the audit reports nothing about the list (seen on iOS 27.3 in Add Drink, also without the keyboard), so the test passes whatever the rows look like. Audit such rows with `-dp_uitest_add_drink_search`.
- Call `pinAppearance(_:)` for light and dark variants. It restores the simulator's setting.
- Exemptions are narrow owner decisions with an ID, passed per call and recorded as warnings (`SettingsAuditExemptions.swift`, `OnboardingAuditExemptions.swift`, `HistoryAuditSystemControls.swift`, `AccessibilityAuditBarControls.swift`). Do not add one without the owner.
- `AccessibilityAuditUITests` (all screens) is skipped unless `DP_RUN_A11Y_AUDIT=1` is set.
- `XCTExpectFailure` marks known open findings in the Recovery audits.

## Coverage

**Requirements** (targets in `AGENTS.md`; no tool enforces them, and the shared scheme does not turn coverage on):

| Area | Target |
|------|--------|
| `Domain/` | 100% |
| View models | at least 90% |
| `Services/` | at least 85% |
| Overall | at least 90% |

**Latest local report:** `build/Logs/Test/Test-drinkpulse-2026.12.20_22-47-05-+0100.xcresult` (untracked, 2026-12-20). The bundle shows 0% for the UI test target, so it measures unit tests only and cannot be compared with the overall target. Later code is not included.

| Area | Line coverage, unit tests only |
|------|-------------------------------|
| `drinkpulse.app` | 45.16% |
| `Domain/` | 94.72% |
| Files with `ViewModel` in the name | 96.92% |
| `Services/` | 80.16%, including thin adapters and UI-test doubles that the target does not count |

The last overall figure found in `docs/DEVLOG.md` for a full suite is 94.10% (entry of 2026-08-04). There is no current full-suite measurement.

**View Coverage:**
```bash
xcrun xccov view --report --files-for-target drinkpulse.app <path>.xcresult
```

## Test Types

**Unit Tests:**
- Domain calculations, view models with plain values, services with fakes, design tokens (contrast in every `Look`).
- Layout facts can be measured without a UI test through `UIHostingController.sizeThatFits` (`drinkpulseTests/DesignSystem/MetricTileTests.swift`).

**Integration Tests:**
- In the unit target: real store files through migration, backup, rollback and recovery (`StoreOpenCoordinatorEndToEndTests`, `MigrationSweepTests`), and export and import round trips (`ComprehensiveRoundTripTests`).

**E2E Tests:**
- `drinkpulseUITests/`: the real app with seeded data. Every user-facing change needs one that asserts what the user sees.

**Performance Tests:**
- `ScreenComputePerformanceTests` measures view model work on 1000 events. No baseline is stored in the repo.

## Common Patterns

**Async Testing:** hold a double at a known point instead of sleeping:
```swift
let center = SlowNotificationCenter()
let service = ReminderService(center: center, defaults: makeDefaults())
defer { center.release() }

let scheduling = Task { try await service.schedule(hour: 9, minute: 0) }
try #require(await center.waitUntilAddEntered(), "schedule never reached add within the deadline")

await service.cancel()
center.release()
try await scheduling.value

#expect(await center.pendingRequestIdentifiers().isEmpty)
```

**Error Testing:**
```swift
#expect(throws: RecoveredCopyError.notFound) { try ... }   // Equatable error: exact case
#expect(throws: ImportError.self) { try ... }              // type only
```

For a service that swallows errors, assert the state it leaves (`drinkpulseTests/Services/HealthServiceTests+ErrorPaths.swift`).

**Migration Testing:**
```swift
let url = MigrationFixtures.makeTempStoreURL()
defer { MigrationFixtures.removeStoreFiles(at: url) }
let seeded = try MigrationFixtures.seedV5Store(at: url)
let container = try StoreBootstrap.openContainer(
    schema: MigrationFixtures.liveSchema(), configuration: MigrationFixtures.liveConfiguration(at: url)
)
```

## Gaps

- `drinkpulse/Services/HealthKitAdapter.swift`, `ProtectedDataService.swift` and `PasteboardService.swift` have no unit tests of their own. UI tests use doubles for Health, so the real HealthKit calls run only on manual use.
- `FakeNotificationCenter` and several helpers live inside a test file. Move them to their own file when you touch them.

---

*Testing analysis: 2026-12-25*
