---
last_mapped_commit: e8c676a0e51bc7398fe339dec5c2a73cb865fe92
last_mapped_at: 2026-12-22
---
# Coding Conventions

**Analysis Date:** 2026-12-22

Required rules live in `AGENTS.md`. This document records how the code applies them.

## Naming Patterns

**Files:**
- One primary type per file, PascalCase: `Features/Dashboard/DashboardViewModel.swift`.
- Extensions use `Type+Topic.swift`: `Features/Insights/InsightsViewModel+Charts.swift`, `Domain/UnitSystem+Volume.swift`, `UITestSeed+Fixtures.swift`.
- Long previews move to `Type+Previews.swift`: `Features/Dashboard/DashboardView+Previews.swift`.
- Feature-local subviews go in `Features/<X>/Components/`.
- Service file names do not always match the type: `Services/ProtectedDataService.swift` holds `ProtectedDataProviding` and `SystemProtectedData`.

**Types:**
- Protocols describe a capability: `HealthWriting`, `NotificationScheduling`, `ProtectedDataProviding`, `PasteboardWriting`, `StorageCapacityProviding`.
- System adapters use `System...` (`SystemProtectedData`, `SystemPasteboard`) or `...Adapter` (`Services/HealthKitAdapter.swift`).
- UI-test doubles compiled into the app use `UITest...` (`Services/UITestHealthStore.swift`).
- Caseless `enum` is the namespace for stateless logic and constants: `DeleteAllData`, `AppStorageKeys`, `CardMetrics`, `DPMotion`.

**Functions and variables:**
- camelCase. Put the unit in the name: `volumeMl`, `bodyWeightKg`, `weeklyGoalGrams`, `alcoholGrams(density:)`, `dailyLimitGrams`, `abvPrecisionPermille`.
- App-specific prefix `dp_` for view modifiers and identifiers (`dp_logViewLoad`, `dp_motion.<site>`); `dp` for XCUITest helpers (`dpMake`, `dpTab`, `dpScroll`).
- `AppStorage` keys come from `DesignSystem/AppStorageKeys.swift`. Do not write key literals at call sites.
- Localization keys are dotted and scoped: `settings.reminder.toggle`, `import.error.decodeFailure`.
- Accessibility identifiers are dotted and scoped: `insights.nav.previous`, `empty.logADrink`, `keyboard.hide`.

## Code Style

**Formatting:**
- No formatter or linter config (no SwiftLint, swift-format or `.editorconfig`). Follow the surrounding file.
- 4-space indent. No file header comment.
- 300-line ceiling per Swift file. The longest files are at 298 (`drinkpulse/UITestSeed.swift`, `drinkpulseTests/Domain/Persistence/RecordDeduplicatorTests.swift`), so add a `+Topic` file instead of growing them.

**Compiler settings** (`drinkpulse.xcodeproj`):
- `SWIFT_VERSION = 6.0`, deployment target iOS 27.0.
- App target: `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`, `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES`.

**Concurrency:**
- Code in the app target is main-actor isolated by default. Mark pure types and members that must run off the main actor `nonisolated` (widely used).

```swift
// drinkpulse/Services/StorageCapacityService.swift (declaration line)
nonisolated protocol StorageCapacityProviding: Sendable {
```

- View models are declared `@Observable @MainActor final class`. No `ObservableObject`, `@Published` or `@StateObject` anywhere.
- `@unchecked Sendable` appears only in `Services/UITestHealthStore.swift`, `Services/UITestNotificationCenter.swift`, `Services/NotificationScheduling.swift` (`@retroactive`, for `UNUserNotificationCenter`) and in test fakes. Do not add more in production types.

## Import Organization

- Plain `import` lines, system frameworks only, no third-party packages and no path aliases.
- Order is not enforced; both `Foundation / SwiftData / OSLog` and `OSLog / SwiftUI` occur.
- Keep `import UIKit` inside `Features/Shell/`, `Features/History/Header/`, `Features/History/Components/DecoratedCalendar.swift`, or a `Services/` adapter behind a protocol (`ProtectedDataService.swift`, `PasteboardService.swift`; see `docs/decisions/0017-store-recovery-safety-net.md`). New UIKit needs owner approval.

## State, Data Access and DI

- Views read with `@Query` and mutate through `@Environment(\.modelContext)`. No repository layer.
- View models hold injected plain values and are testable without a store:

```swift
// drinkpulse/Features/Dashboard/DashboardViewModel.swift
@Observable @MainActor final class DashboardViewModel {
    var events: [ConsumptionEvent] = []
    var profile: UserProfile? = nil
    var now: Date = .now
    var calendar: Calendar = .current
```

- Inject `now` and `calendar` for anything time-dependent.
- Multi-step mutations go in a helper that receives the context, with injectable seams as defaulted parameters:

```swift
// drinkpulse/Features/Settings/DeleteAllData.swift
    static func run(
        in context: ModelContext,
        profile: UserProfile?,
        healthService: HealthService?,
        recoveryRoot: URL? = nil,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) async -> Outcome {
```

- DI uses `@Entry` environment values:

```swift
// drinkpulse/Services/HealthServiceEnvironment.swift
extension EnvironmentValues {
    @Entry var healthService: HealthService? = nil
}
```

- `Features/Shell/ShellEnvironment.swift` re-injects values into UIKit-hosted pages. Read it before adding a new `@Entry` that tab pages need.
- Mutators of synced models call `touch()`. For Settings controls use `touchingBinding` (`Features/Settings/UserProfile+TouchingBinding.swift`), which skips no-op writes.

## Error Handling

- Typed errors, nested in the owning type where local (`StoreRollback.RollbackError`, `StoreStateFile.SaveError`). User-facing ones conform to `LocalizedError`:

```swift
// drinkpulse/Domain/DataTransfer/ImportError.swift
enum ImportError: LocalizedError {
    case unsupportedVersion(Int)
    case decodeFailure(underlying: Error)
```

- Return an outcome enum from destructive flows (`DeleteAllData.Outcome`), and `rollback()` on a failed save.
- UI actions: `do/catch`, restore the control state, show the state to the user, log (`Features/Settings/Components/ReminderRows.swift`, `enable()`).
- `try?` is for ignorable failures, with a comment saying why (`Features/Settings/AppVersionInfo.swift`: `// try? is fine: a missing build time only drops the second line; no user data involved.`). Not every existing `try?` has that comment (for example `Features/Settings/Components/HealthSection.swift` fetch with `?? []`); add one in new code.
- `try!` and `!` appear only in preview code and tests. No `fatalError` or `preconditionFailure` in the app target.

## Logging

**Framework:** `os.Logger`, subsystem `com.drinkpulse.app`, one `category` per area. No `print` in the app target.

```swift
// drinkpulse/Features/Settings/DeleteAllData.swift
    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "DeleteAllData")
```

- Log error type, counts and durations, not values:

```swift
logger.error("Delete all failed, rolled back: \(String(describing: type(of: error)))")
logger.notice("Delete all done: \(events.count) events, health incomplete: \(healthIncomplete)")
```

- Mark `privacy: .public` only on non-user data (durations, counts, type names).
- Several call sites log `error.localizedDescription` without a privacy marker (`Services/ReminderService.swift`, `Services/HealthService.swift`, `Services/WeeklySummaryService.swift`, `Features/Settings/Components/`). Prefer the error-type form in new code.
- Debug-only performance signposts: `Diagnostics/ViewLoadLogger.swift` (`.dp_logViewLoad("Name")`).

## User-Facing Strings

- Catalog: `drinkpulse/Localizable.xcstrings`, English only.
- Default form is `String(localized: "key")`.
- Some SwiftUI sites pass the key straight to `Text` or `.navigationTitle` as `LocalizedStringKey` (`Features/Insights/YourDrinks/YourDrinksView.swift`, `TypesByMonthChart.swift`, `Features/History/Components/HistoryDayHeader.swift`). Use `String(localized:)` in new code.
- `Domain/DataTransfer/DrinkControlImporter.swift` builds `"Row \(idx + 2): ..."` as a literal. Do not copy this.

## Comments

- `///` doc comments are heavy and explain why: invariants, owner decisions and their dates, plan or decision IDs (`plan 0052, D0052-5`, `D11-29`), and audit IDs.
- Apple API use records the source and availability in the doc comment (`Services/ProtectedDataService.swift`).
- `// MARK: -` separates sections.
- No `TODO` or `FIXME` in the app target.

## Function and Module Design

- Small computed properties and pure functions; derived values are never stored.
- `guard` with early return for invalid input (`guard limitGrams > 0 else { return 0 }`).
- Value types by default; classes for view models, SwiftData models, services and fakes.
- No barrel files.

## Views and Previews

- Add `#Preview` with mock data in an in-memory `ModelContainer`; include dark and AX5 variants for design-system views:

```swift
// drinkpulse/DesignSystem/BrandCardStyle.swift
#Preview("Light") { BrandCardPreview() }
#Preview("Dark") { BrandCardPreview().preferredColorScheme(.dark) }
#Preview("AX5") { BrandCardPreview().dynamicTypeSize(.accessibility5) }
```

- Views without any preview: `Features/Shell/TabBarVisibility.swift`, `Features/History/HistoryCalendarQueryView.swift`, `HistoryListQueryView.swift`, `EditEventDestination.swift`, `Components/DecoratedCalendar.swift`, `Header/HistoryPages.swift`, `Header/HistoryHeader.swift`.
- Colors with contrast requirements are asset color sets (`DesignSystem/RiskLevel+Tone.swift`).

## Test Hooks in Production Code

- UI-test hooks live in `drinkpulse/UITestSeed*.swift` under `#if DEBUG`, with a Release stub of the same API where every flag is `false`.
- Gate each new hook on a `-dp_...` launch argument and on `isActive` (`-dp_uitest`).

---

*Convention analysis: 2026-12-22*
