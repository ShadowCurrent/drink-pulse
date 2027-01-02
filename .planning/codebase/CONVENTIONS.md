---
last_mapped_commit: a0527f75b958c60e50f06b7512ea32a703991bc7
last_mapped_at: 2026-12-25
---
# Coding Conventions

**Analysis Date:** 2026-12-25

`AGENTS.md` holds the binding project rules. This document shows how the code applies them, and lists the places where the code differs (see "Differences from AGENTS.md").

## Naming Patterns

**Files:**
- One main type per file, named after the type: `drinkpulse/Domain/RiskLevel.swift`.
- Extensions: `Type+Topic.swift`. Use this to split a type before it reaches 300 lines: `drinkpulse/Features/Insights/InsightsViewModel+Navigation.swift`, `drinkpulse/Domain/ConsumptionEvent+Day.swift`.
- Long previews: `Foo+Previews.swift`, for example `drinkpulse/Features/Dashboard/DashboardView+Previews.swift`.
- View models: `<Feature>ViewModel.swift`. Models with a wider scope than one view use other names: `RecoveredDataModel`, `StartupErrorScreenModel`, `AddDrinkDraft`, `HistoryHeaderState`.
- Shared UI components in `drinkpulse/DesignSystem/` use the prefix `DP` (`DPArcProgress`, `DPMotion`, `DPPercent`) or `Brand` (`Brand`, `BrandCardStyle`), or a descriptive name (`MetricTile`, `TilePair`). There is no single prefix rule.

**Functions:**
- lowerCamelCase, verb first for actions (`suspendWrites()`, `daySections(_:now:calendar:)`), noun for values (`density(for:)`, `day(in:)`).
- Event handlers in views: `handleDPImport(_:)`, `startExport()` (`drinkpulse/Features/Settings/Components/DataSection.swift`).

**Variables:**
- lowerCamelCase. Put the unit in the name when a number has one: `volumeMl`, `bodyWeightKg`, `weeklyGoalGrams`, `abvPrecisionPermille`, `elapsedMs`.
- Booleans read as statements: `isSuspended`, `hasSeeded`, `saveFailed`, `showExporter`.
- The view model property in a view is `vm`: `@State private var vm = DashboardViewModel()`.

**Types:**
- UpperCamelCase. The app struct `drinkpulseApp` is the exception.
- Service protocols describe a capability: `HealthWriting`, `NotificationScheduling`, `ProtectedDataProviding`, `StorageCapacityProviding`, `PasteboardWriting`. System adapters are named `HealthKitAdapter`, `SystemPasteboard`, `SystemProtectedData`.
- Stateless helpers are caseless enums with static members: `EventActions`, `ShellStartup`, `HealthWriteHooks`, `LimitRuleCaption`, `PersistenceFetch`.

**Keys and identifiers:**
- `UserDefaults` keys: `dp_snake_case`, defined only in `drinkpulse/DesignSystem/AppStorageKeys.swift`. Never write a key inline in app code.
- Localization keys: dotted, area first: `settings.data.export.error.message`, `dashboard.chip.calories`.
- Accessibility identifiers: `area.element`, for example `today.hero`, `history.row.delete`, `insights.nav.next`. Test-only probes use `dp_…` (`dp_health_sample_count`). A few older ones have no area (`confirmDeleteButton`, `confirmContextDeleteButton`).

## Code Style

**Formatting:**
- No formatter is configured. Match the surrounding file: 4 spaces, lines up to about 120 characters, trailing commas in multi-line collection literals.
- Long signatures break after `(`, with the closing `)` on its own line.
- `// MARK: - Topic` separates sections in longer files.

**Linting:**
- No SwiftLint or SwiftFormat. The checks are the compiler (zero warnings) and the 300-line command in `AGENTS.md`. No Swift file in the repo is over 300 lines. `drinkpulse/Features/Shell/RootShellView.swift` (290) and `drinkpulse/UITestSeed.swift` (291) are near the limit, so split them before you add code.

**Compiler settings** (`drinkpulse.xcodeproj/project.pbxproj`):
- `SWIFT_VERSION = 6.0`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`, `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES` (import every module whose members a file uses).
- `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` is set for the app target (Debug and Release), not for the test targets. App code is main-actor isolated unless marked otherwise; test suites write `@MainActor` themselves.

## Concurrency

- Mark pure domain types and functions `nonisolated` when code off the main actor needs them: `nonisolated enum RiskLevel` (`drinkpulse/Domain/RiskLevel.swift`), `nonisolated func density(for:)` (`drinkpulse/Domain/AlcoholUnit.swift`), `extension Calendar { nonisolated func days(in:) }`.
- Write `@MainActor` explicitly on view models and services, even though it is the default.
- Use async/await. `DispatchQueue` is not used. `Task.detached(priority: .utility)` appears only for file reads in `drinkpulse/Features/Recovery/RecoveredDataModel.swift`.
- `@unchecked Sendable` in the app target exists only on the UI-test doubles in `drinkpulse/Services/` and on the `UNUserNotificationCenter` conformance in `drinkpulse/Services/NotificationScheduling.swift`. Do not add more.
- To protect an async service against interleaving, follow the per-event task chain (`runSerial`) and the `writePeriod` counter in `drinkpulse/Services/HealthService.swift`.

## Import Organization

**Order:**
- One `import` per line at the top of the file, system frameworks only. There are no third-party modules.
- Usual order: `Foundation` or `SwiftUI` first, then `SwiftData`, then `OSLog`. The order is not enforced: `Charts` comes before or after `SwiftUI`.
- Test files put `@testable import drinkpulse` last.

**Path Aliases:**
- Not applicable. The app is a single module, and targets are file-system-synchronized, so new files need no project edit.

## Views

- Read data with `@Query` in the view and pass plain values to the view model in `.onChange(of:initial:)`. Pattern from `drinkpulse/Features/Dashboard/DashboardView.swift`:

```swift
@State private var vm = DashboardViewModel()
@Environment(\.dateSource) private var dateSource
@Query(sort: \ConsumptionEvent.consumptionDate, order: .reverse)
private var allEvents: [ConsumptionEvent]

.onChange(of: allEvents, initial: true) {
    vm.calendar = dateSource.calendar()
    vm.now = dateSource.now()
    vm.events = allEvents
}
.onCurrentDateChange { now, calendar in
    vm.calendar = calendar
    vm.now = now
}
```

- Take the current date and calendar from `DateSource` (`drinkpulse/DesignSystem/CurrentDateRefresh.swift`), never from `.now` deep in a calculation. A screen that keeps a date must use `.onCurrentDateChange`, so it follows a day or time zone change.
- Assign a drink to a day with `ConsumptionEvent.day(in:)` (`drinkpulse/Domain/ConsumptionEvent+Day.swift`), which uses the drink's own time zone. Do not use `startOfDay(for: consumptionDate)`.
- Animate store changes with `withMotion(reduceMotion:_:)` (`drinkpulse/DesignSystem/WithMotion.swift`), and decide other animations with `DPMotion`. This keeps Reduce Motion and its UI-test override working.
- Use existing building blocks: `MetricTile` and `TilePair` for tiles, `.brandBackground()`, `.brandNavigationTitle(_:subtitle:)`, `NavigationCard`, `DPAdaptiveStack`.
- Take colours from tokens (`Brand`, `MetricColor`, `DPSemanticColors.swift`, `RiskLevel+Tone.swift`). New tokens use `Color(light:dark:lightHigh:darkHigh:)` from `drinkpulse/DesignSystem/Color+Adaptive.swift` and need values for Increase Contrast.
- Dependencies come through the environment with `@Entry`:

```swift
extension EnvironmentValues {
    @Entry var healthService: HealthService? = nil
}
```

**Previews:** use `#Preview` with an in-memory `ModelContainer` and synthetic data (`ConsumptionEvent.previewBeer`, `UserProfile.preview`). `try!` is accepted there.

**Accessibility:** combine tiles with `.accessibilityElement(children: .combine)`, give interactive elements a label, and give charts an `accessibilityChartDescriptor` (`drinkpulse/Features/Insights/Components/AlcoholAreaChart.swift`, `WeekdayBarChart.swift`).

## View Models

- Declare `@Observable @MainActor final class`. Mark dependencies and internal state that views do not read `@ObservationIgnored` (`drinkpulse/Features/Recovery/RecoveredDataModel.swift`).
- Do not store a `ModelContext`. Where a view model must write, it receives the context as a method parameter, with the save as an injectable closure:

```swift
func save(
    in context: ModelContext, save: (ModelContext) throws -> Void = { try $0.save() }
) -> SaveResult
```

  Source: `drinkpulse/Features/ProfileSetup/ProfileSetupViewModel.swift`. Use this pattern so that failure branches are testable.
- Inject clocks and announcements as closures with production defaults: `now: @escaping () -> Date = { .now }`.

## Domain and Persistence

- Mass comes from `ConsumptionEvent.alcoholGrams(density:)` or `pureAlcoholGrams`. Density comes from `AlcoholUnit.density(for:)`. Never write 0.789 or 0.8 inline.
- Decide "over the limit" only with `RiskLevel.isOverLimit(pct:)`.
- New editable model fields call `touch()` in their mutator. Settings controls use `UserProfile.touchingBinding(_:)` (`drinkpulse/Features/Settings/UserProfile+TouchingBinding.swift`).
- Every stored property is optional or has a default. Frozen schemas live in `drinkpulse/Domain/Persistence/Schemas/`; `SchemaV7` points at the live classes. Never edit an older `SchemaVN`.
- After an `await` or a delete, check `isRemoved` (`drinkpulse/Domain/PersistentModel+Removed.swift`) before you touch a model object.
- Read the templates of a query only through `TemplateValues.all(_:)`, and give views, routes and drafts the value, never the model. Write them only through `TemplateActions` (`drinkpulse/Features/Templates/`).
- Compare drinks with `DrinkIdentity`, never field by field.
- In a list grouped by day, use `DaySection.calendarDay` as the identity, not a start of day.
- Enums that decode from backups fall back to a safe case for an unknown value (`AlcoholUnit.init(from:)`).

## Error Handling

**Patterns:**
- Errors are typed enums or structs: `ImportError` (`drinkpulse/Domain/DataTransfer/ImportError.swift`), `StartupError`, `BackupError`, `RecoveredCopyError`, `StoreRollback.RollbackError`. User-visible errors conform to `LocalizedError` with a localized `errorDescription`.
- A user action that fails shows a message. View state holds it (`exportError`, `importError`) and an alert presents it.
- Never turn a failed read into a valid-looking result in a data export. `DataSection.startExport()` presents the exporter only when both fetches succeeded.
- After a failed insert, call `context.rollback()`, but flush earlier edits first so the rollback cannot drop them (`ProfileSetupViewModel.save`, `TemplateActions`).
- Apple Health writes are best effort: `HealthService` logs the failure and does not throw. Bulk removal counts failures and returns `HealthBulkRemoval`.
- For a fetch that may fall back to empty, use `PersistenceFetch.all(_:in:)`, which logs the failure, instead of `try?`.
- There are no empty `catch` blocks, no `print` calls and no `fatalError` in the app target. No force unwrap or `try!` was found outside previews and preview data.

## Logging

**Framework:** `os.Logger`, subsystem `com.drinkpulse.app`.

**Patterns:**
- Types: `private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "EventActions")`. Nonisolated files: `private nonisolated let log = Logger(...)` at file scope.
- Existing categories include `startup`, `persistence`, `performance`, `Shell`, `HealthService`, `RecoveredData`, `DeleteAllData`, `DataTransfer`, `AddDrink` and `TemplateActions`. Reuse one when the area matches.
- Log the error type, not its text. Mark only non-personal values `.public`:

```swift
Self.logger.error("Profile save failed, \(step): \(String(describing: type(of: error)), privacy: .public)")
```

- Log counts, milliseconds, enum case names and error domain or code. Never log drink contents, notes, prices, body metrics or timestamps of drinks.

## Localization

- The string catalog `drinkpulse/Localizable.xcstrings` has English only.
- Use `String(localized: "dotted.key")` for `String` values. Components that take `LocalizedStringKey` receive the key literal: `.brandNavigationTitle("tab.home")`.
- Counted nouns use automatic grammar agreement: `"^[\(streak) day](inflect: true)"`.
- Test-only words are typed as `String`, so that they do not enter the catalog (`drinkpulse/DesignSystem/DPMotionProbe.swift`).

## Comments

**When to Comment:**
- Explain why: a constraint, a rejected alternative, a platform defect. Do not repeat what the code does.
- Reference the decision or plan: `(plan 0046, D0046-4)`, `(ADR-0004)`, `(15 D-18)`.
- For Apple API decisions in code, name the documentation source and date, as in `drinkpulse/Services/PasteboardService.swift`.
- No file header comments, and no `TODO` or `FIXME` markers in the app target. Open work goes to `docs/` or `.planning/`.

**Doc comments:**
- Use `///` on types and non-obvious members, in short plain English sentences. Trivial members have none.

## Function Design

**Size:** Keep functions short, and extract private helpers and computed sub-views (`streakTiles` in `DashboardView`).

**Parameters:** Pass `now` and `calendar` explicitly to date logic, with `.now` and `.current` as defaults at the outer edge. Pass side effects as closures with a production default.

**Return Values:** Return small value types or enums for outcomes (`SaveResult`, `HealthBulkRemoval`, `ImportResult`) instead of a bare `Bool` when there are more than two outcomes. Exit early with `guard`.

## Module Design

**Exports:** Single app module with internal access by default. Use `private` and `private(set)` to narrow it. A member that an extension in another file needs is internal, because `private` does not cross files.

**Barrel Files:** Not applicable.

**UI-test hooks in app code:** All hooks go through `UITestSeed` (`drinkpulse/UITestSeed.swift` and its extensions). They compile in `#if DEBUG`, and the `#else` branch has a stub with the same API. Add both branches for a hook that production code calls. See `.planning/codebase/TESTING.md`.

## Commits

- Reference the plan: `[plan-0055] record that ...`. Phase work uses `docs(15-05): ...`. Small changes use a plain imperative sentence or `fix: ...`.
- No AI attribution in messages (`AGENTS.md`).

## Differences from AGENTS.md

| Rule | What the code does | Where |
|------|--------------------|-------|
| `try?` only with a comment that says why | Several uses have no comment next to them. Two of them hide a failed save. | `drinkpulse/Services/HealthWriteHooks.swift`, `drinkpulse/Domain/DataTransfer/DataImporter.swift`, `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift`, `drinkpulse/Features/Settings/Components/HealthSection.swift`, `drinkpulse/Features/Settings/Components/DataSection.swift`, `drinkpulse/Domain/Persistence/StoreProbe.swift`, `drinkpulse/Domain/Persistence/RecoveryManifest.swift` |
| Log error categories only | Some services log `error.localizedDescription`. It has no `.public` marker, so the system redacts it by default. | `drinkpulse/Services/HealthService.swift`, `drinkpulse/Services/ReminderService.swift`, `drinkpulse/Services/WeeklySummaryService.swift`, `drinkpulse/Features/Settings/Components/ReminderRows.swift` |
| Every SwiftUI view has a preview | These files have a view, but neither a `#Preview` nor their own `+Previews.swift` file. | `drinkpulse/Features/Recovery/Components/RecoveredUnreadableView.swift`, `RecoveredDataForm.swift` in the same folder, `drinkpulse/Features/History/EditEventDestination.swift`, `HistoryListQueryView.swift`, `HistoryCalendarQueryView.swift`, `Header/HistoryPages.swift` |
| UIKit UI in three areas only | UIKit is also imported for non-UI system APIs and dynamic colours. | `drinkpulse/Services/BackgroundTaskService.swift`, `drinkpulse/Services/PasteboardService.swift`, `drinkpulse/Services/ProtectedDataService.swift`, `drinkpulse/DesignSystem/Color+Adaptive.swift` |

For new code follow `AGENTS.md`, not these exceptions.

---

*Convention analysis: 2026-12-25*
