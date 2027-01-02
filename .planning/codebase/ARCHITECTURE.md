---
last_mapped_commit: a0527f75b958c60e50f06b7512ea32a703991bc7
last_mapped_at: 2026-12-25
---
<!-- refreshed: 2026-12-25 -->
# Architecture

**Analysis Date:** 2026-12-25

## System Overview

```text
┌──────────────────────────────────────────────────────────────────────────┐
│ App entry: `drinkpulse/drinkpulseApp.swift`                              │
│ ContainerLoader (`Features/Shell/ContainerLoader.swift`)                 │
│   .loading → blank   .failed → StartupErrorView   .ready → RootShellView │
└──────────────┬───────────────────────────────────────────┬───────────────┘
               │ opens the store                           │ shows the UI
               ▼                                           ▼
┌──────────────────────────────┐  ┌────────────────────────────────────────┐
│ Store-open safety net        │  │ Shell `Features/Shell/`                │
│ `Domain/Persistence/`        │  │ RootShellView, UIKitTabShell,          │
│ StoreOpenPipeline →          │  │ ShellEnvironment                       │
│ StoreOpenCoordinator →       │  ├──────────┬─────────┬─────────┬─────────┤
│ ModelContainer+MigrationPlan │  │Dashboard │Insights │History  │Settings │
└──────────────┬───────────────┘  ├──────────┴─────────┴─────────┴─────────┤
               │                  │ AddDrink, Templates (sheets),          │
               │                  │ Onboarding (cover),                    │
               │                  │ ProfileSetup (sheet), Recovery (pushed)│
               │                  └──────┬──────────────────────┬──────────┘
               │                         │ @Query / modelContext│
               ▼                         ▼                      ▼
┌──────────────────────────────────────────────┐  ┌────────────────────────┐
│ Domain `drinkpulse/Domain/`                  │  │ Services               │
│ @Model classes, calculations, guidelines,    │  │ `drinkpulse/Services/` │
│ day rule, DrinkStatistics/, DataTransfer/    │  │ Health, notifications, │
└──────────────┬───────────────────────────────┘  │ protected data, disk   │
               ▼                                  └───────────┬────────────┘
┌──────────────────────────────────────────────┐  ┌───────────▼────────────┐
│ SwiftData store (SchemaV7), in the App Group │  │ HealthKit, UNUser-     │
│ + state file, PreMigrationBackups/,          │  │ NotificationCenter,    │
│   RecoveredStores/ (Application Support)     │  │ UIKit system APIs      │
└──────────────────────────────────────────────┘  └────────────────────────┘

`drinkpulse/DesignSystem/` (tokens, shared views, environment modifiers) serves every screen.
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| `drinkpulseApp` | Entry point, notification delegate, load-state gate | `drinkpulse/drinkpulseApp.swift` |
| `ContainerLoader` | One store open at a time, retry policy per error class | `drinkpulse/Features/Shell/ContainerLoader.swift` |
| `StoreOpenPipeline` | One open: place of the store, move, lock, coordinator, marker for the widget | `drinkpulse/Domain/Persistence/StoreOpenPipeline.swift` |
| `StoreBootstrap` | Production configuration, plain open, folder cleanup | `drinkpulse/Domain/Persistence/StoreBootstrap.swift` |
| `StoreOpenCoordinator` | Backup, journal, open, failure handling | `drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift` |
| `MigrationPlan` | `SchemaV1` to `SchemaV7` and the six stages | `drinkpulse/Domain/Persistence/MigrationPlan.swift` |
| `RootShellView` | Tabs, Add Drink sheet, onboarding cover, pending notification actions, logging haptic | `drinkpulse/Features/Shell/RootShellView.swift` |
| `ShellEnvironment` | Injects environment values into every tab host | `drinkpulse/Features/Shell/ShellEnvironment.swift` |
| `DashboardViewModel` | Today's totals, limits, risk, streaks | `drinkpulse/Features/Dashboard/DashboardViewModel.swift` |
| `InsightsViewModel` | Period totals, charts, trends, Your Drinks | `drinkpulse/Features/Insights/InsightsViewModel.swift` |
| `HistoryViewModel` | Day sections, pagination, calendar data | `drinkpulse/Features/History/HistoryViewModel.swift` |
| `DrinkListContent` | Rows of the Add Drink list and its search from events, templates and list settings | `drinkpulse/Features/AddDrink/DrinkListContent.swift` |
| `TemplateActions` | The only writer of a template from the UI | `drinkpulse/Features/Templates/TemplateActions.swift` |
| `RecoveredDataModel` | State and operations of every recovered copy | `drinkpulse/Features/Recovery/RecoveredDataModel.swift` |
| `ProfileSetupViewModel` | Inserts a profile only if none exists | `drinkpulse/Features/ProfileSetup/ProfileSetupViewModel.swift` |
| `MergePlan` / `RestoreMerge` | Decide and apply an insert-only restore | `drinkpulse/Domain/DataTransfer/MergePlan.swift`, `drinkpulse/Domain/DataTransfer/RestoreMerge.swift` |
| `DataImporter` | JSON import, newer record wins | `drinkpulse/Domain/DataTransfer/DataImporter.swift` |
| `HealthService` | Serialized Apple Health writes | `drinkpulse/Services/HealthService.swift` |
| `ReminderService`, `WeeklySummaryService` | Local notifications | `drinkpulse/Services/ReminderService.swift`, `drinkpulse/Services/WeeklySummaryService.swift` |

## Pattern Overview

**Overall:** MVVM on SwiftUI and SwiftData, without a repository layer (ADR-0004), in one app target. The widget extension (`DrinkPulseWidgets/`) has the Today widget, which draws a summary file that the app writes, and Drinks by Day, which counts in the store (ADR-0025).

**Key Characteristics:**
- Views read with `@Query` and mutate through `@Environment(\.modelContext)`.
- View models are `@Observable @MainActor final class`, receive plain values and never own a `ModelContext`. A method may take a context as a parameter (`ProfileSetupViewModel.save(in:)`, `RecoveredDataModel.restore(_:in:)`).
- Grams of pure alcohol are the unit of truth. Units, percentages, risk and the calendar day of a drink are derived and never stored.
- Dependencies are passed by hand: initializer parameters, closures and `@Entry` environment values.
- File-level persistence logic is built from injected seams, so failures and process kills can be tested.
- UIKit is limited to the tab bar, the History header and `DecoratedCalendar` (ADR-0014 to ADR-0016). A few other files import UIKit for system APIs only: `drinkpulse/Services/BackgroundTaskService.swift`, `drinkpulse/Services/ProtectedDataService.swift`, `drinkpulse/Services/PasteboardService.swift`, `drinkpulse/DesignSystem/Color+Adaptive.swift`.

## Layers

**App:**
- Purpose: start the process and choose between loading, failure and shell.
- Location: `drinkpulse/drinkpulseApp.swift`, `drinkpulse/UITestSeed.swift` and its extensions
- Contains: `@main`, UI-test hooks (real code under `#if DEBUG`, a stub in Release)
- Depends on: Shell, Persistence, Services

**Features:**
- Purpose: screens, view models and feature-local views.
- Location: `drinkpulse/Features/`
- Depends on: Domain, Services, DesignSystem, and some views of other features
- Used by: `RootShellView`
- Cross-feature reuse that exists today: History and Add Drink share form parts; Add Drink, History and Settings use `Features/Templates/`; Profile Setup reuses `SexChoice`, `OnboardingChoiceRow` and `OnboardingCard`; Today, Insights and Settings show entry points of Recovery and Profile Setup.

**Domain:**
- Purpose: models, calculations, statistics, persistence, import and export.
- Location: `drinkpulse/Domain/`
- Depends on: Foundation, SwiftData, SQLite3 (read-only probes), CryptoKit (derived identity). `Persistence/` also uses the protocols `ProtectedDataProviding`, `StorageCapacityProviding` and `BackgroundTaskProviding` from `drinkpulse/Services/`.
- Used by: all other layers

**Services:**
- Purpose: wrap system capabilities behind protocols (ADR-0008).
- Location: `drinkpulse/Services/`
- Contains: protocol, system adapter and service type; UI-test fakes
- Used by: Features, app entry and `Domain/Persistence/`

**DesignSystem:**
- Purpose: colours, typography, cards, motion, shared controls, current-date refresh.
- Location: `drinkpulse/DesignSystem/`
- Also holds `AppStorageKeys`, which Domain and Services read.

**Diagnostics:**
- Purpose: view-load timing.
- Location: `drinkpulse/Diagnostics/ViewLoadLogger.swift`

## Data Flow

### Launch and Store Open

1. `drinkpulseApp.init()` assigns the notification delegate and builds the `ContainerLoader` (`drinkpulse/drinkpulseApp.swift:26`). No store is opened here.
2. `.task` calls `loader.loadIfNeeded()` after the first frame (`drinkpulse/Features/Shell/ContainerLoader.swift:47`).
3. `StoreOpenPipeline.open()` decides the place of the store, moves an old one into the App Group, takes the lock if files may change, and runs `StoreOpenCoordinator.open()` (`drinkpulse/Domain/Persistence/StoreOpenPipeline.swift`; table in `docs/architecture.md`, "Store in the App Group").
4. The result sets `ContainerLoadState`: `.ready(container)` shows `RootShellView`; `.failed(StartupError)` shows `StartupErrorView`.
5. `ShellStartup.run(context:)` removes duplicate records (`drinkpulse/Features/Shell/ShellStartup.swift`), and a `.task` starts `RecoveredDataModel`.

### Store Open Pipeline

`StoreOpenCoordinator.open()` (`drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift:14`) works in this order:

1. Protected data unavailable: stop as `locked`. Nothing is read or written.
2. Load `StoreState` from the JSON file next to the store (`StoreStateFile.swift`): schema marker, migration journal, failure marker, last backup. If the file is unreadable, the store is missing and copies exist on disk, stop as `unknown`.
3. Finish a `rollingBack` journal of an earlier process (`StoreRollback`).
4. Block checks: `migrationFailed` blocks the same build; `outOfSpace` allows one retry per build (`StoreOpenCoordinator+Preflight.swift:29`).
5. A migration that the end of the process cut off restores the backup and starts over (`StoreOpenCoordinator+Killed.swift`, ADR-0021).
6. If a migration is pending (`StoreState.pendingReason`): free-space check (`StoragePreflight`), verified backup (`PreMigrationBackup`), then the journal is saved.
7. Open the container with `MigrationPlan`.
8. Success: save the schema marker, clear journal and failure marker, prune with `RecoveryRetention`.
9. Failure without a journal: classify from read-only probes (`StoreProbe`, `StoreDiagnosis`), touch no file. Failure with a journal: decide from the files, and roll back only a store that changed (`StoreOpenCoordinator+Failure.swift:11`). The backup is restored by the next process.

The coordinator throws only `StartupError`. `RollbackGate` allows one file restructuring per process.

### Schema Versions

- The live schema is `SchemaV7` (`drinkpulse/Domain/Persistence/Schemas/SchemaV7.swift`). It points to the top-level classes `ConsumptionEvent`, `DrinkTemplate` and `UserProfile`.
- `SchemaV1` to `SchemaV6` are frozen snapshots with nested model copies.
- `v1ToV2` and `v2ToV3` are custom stages; `v3ToV4`, `v4ToV5`, `v5ToV6` and `v6ToV7` are lightweight.
- `v5ToV6` adds `ConsumptionEvent.timeZoneIdentifier`. Existing drinks get the property default `"Europe/Berlin"`. An older build cannot open a V6 store.
- `v6ToV7` adds the drink list settings of `UserProfile` and price, currency and notes of `DrinkTemplate`, removes `isFavorite` and `colorHex`, and makes `DrinkTemplate.events` optional. An older build cannot open a V7 store.
- V7 is committed and therefore frozen. The next shape change needs a `SchemaV7` snapshot, `SchemaV8` and a `v7ToV8` stage.

### Logging a Drink

1. `AddDrinkToolbarItem`, an empty state or a reminder tap presents `AddDrinkView`.
2. `DrinkTypeListView` shows the rows of `DrinkListContent` and pushes `DrinkDetailInputView` through `AddDrinkRoute`. `DrinkFormSource` says what the form starts from: a type, a searched name, a past drink or a template.
3. `save()` lets `DrinkFormSave` insert a `ConsumptionEvent`, ensure a unique `uuid` and link the template, then calls `HealthWriteHooks.write` and `drinkLogged` (`drinkpulse/Features/AddDrink/DrinkDetailInputView+Logic.swift:48`).
4. `@Query` in the screens delivers the new list, and `onChange` copies it into the view models.
5. `RootShellView.playLogFeedback(for:)` plays the haptic (`drinkpulse/Features/Shell/RootShellView.swift:182`).

Log Again and Delete go through `EventActions` (`drinkpulse/Features/History/EventActions.swift`), which saves explicitly. `DrinkDetailInputView.save()` saves explicitly only with the switch Save as Template (`drinkpulse/Features/AddDrink/DrinkFormSave.swift`). When that fails, an alert says so and its OK closes the sheet.

### Drink Templates

Rules in `docs/domain.md`, decision in ADR-0023.

- `UserProfile` stores the settings of the list: hidden types, layout, Recent (`drinkpulse/Domain/UserProfile+DrinkList.swift`). `DrinkListSettings` is their value; without a profile it holds the defaults.
- Views read templates with `@Query` and turn them into values only through `TemplateValues.all(_:)` (`drinkpulse/Features/Templates/TemplateValues.swift`).
- `TemplateFormSheet` is the one form. `TemplateFormStart` says what it starts from: empty, a drink or a template. It opens from Settings > Drink List, from the row actions of History and from the toolbar of Edit Drink.
- `TemplateActions` creates, updates, hides and deletes: it saves earlier edits first, then its own change, rolls back only that and throws `Failure.saveFailed`. `addOrShow`, used by the switch in Add Drink, neither saves nor rolls back.
- `DrinkIdentity` (`drinkpulse/Domain/DrinkIdentity.swift`) decides whether two drinks are the same.
- A drink keeps its own copy of all values. Nothing visible reads the link to its template.

### The Day of a Drink

A drink belongs to the calendar day of the zone it was logged in. "Today" is the current day of the phone (ADR-0022, `docs/domain.md`).

- **Stored:** `consumptionDate` (absolute instant) and `timeZoneIdentifier` (IANA name, optional). `init` sets the zone of the phone, also for Log Again (`drinkpulse/Domain/ConsumptionEvent.swift:64`).
- **Derived:** `ConsumptionEvent.day(in:)` takes year, month and day in the drink's zone and returns the start of that day in the given calendar (`drinkpulse/Domain/ConsumptionEvent+Day.swift:10`, `drinkpulse/Domain/Calendar+Days.swift:24`). A missing or unknown zone falls back to the zone of the calendar.
- **Fetching:** a predicate compares instants only. Widen the range by `Calendar.zoneMargin` (two days) on both sides, then filter with `day(in:)` in memory. Used in `HistoryCalendarQueryView.swift`, `WeeklySummaryService.swift`, `LogFeedback.swift`; `DashboardViewModel.swift:64` uses the margin to narrow its array.
- **Future days:** after a flight west a drink can be dated ahead. `Calendar.lastDay(now:drinkDays:)` extends the shown range by at most two days.
- **Display:** format a day with `inZone(of:)` (`drinkpulse/DesignSystem/FormatStyle+Zone.swift`) and a time in the drink's zone (`drinkpulse/Features/History/Components/EventRowStrings.swift`).
- **Identity of a section:** the History list and the search results use `DaySection.calendarDay` (era, year, month, day), because the start of day is another instant in another zone, and a new identity would close a form opened from a row.
- **Editing:** `EditEventView` sets the date picker to the drink's zone and never changes the stored zone.
- **Refresh:** screens take "now" and the calendar from `onCurrentDateChange` and `\.dateSource` (`drinkpulse/DesignSystem/CurrentDateRefresh.swift`): app active, day changed, time zone changed.
- **Transfer:** the JSON key is `timeZone`. A new drink without it gets the phone's zone; an import without it leaves the zone of an existing drink unchanged. `DrinkControlImporter` reads its wall times in the zone it is given and stores that zone.

### Data Transfer

`drinkpulse/Domain/DataTransfer/` has two write paths with different rules. Do not mix them.

| | Import from a file | Restore of a recovered copy |
|---|---|---|
| Type | `DataImporter`, `DrinkControlImporter` (CSV) | `MergePlan` + `RestoreMerge` |
| Existing record | JSON: replaced when the file has a newer `modifiedDate` | never changed |
| Profile | JSON: updates the current one or inserts | inserted only when none exists |
| Save | not saved by the importer | one save, rollback on error |

- `ExportBundle` (versions 1 and 2 are supported) contains `ExportRecord`, `TemplateRecord` and `ProfileRecord`. `BackupExport` and `BackupDocument` write it.
- `ImportValidation` rejects values the app cannot use.
- `RecoveredRecords` is the source-independent value of a copy. Rows without a usable stored `uuid` get one derived from their content (`RecoveredRecords+Identity.swift`, ADR-0018, ADR-0019). The formula is frozen by a test.

### Recovered Copies

1. `RecoveredDataModel.live()` connects `RecoveredCopyCatalog`, `RecoveredCopyLoader` and `RecoveredCopyReader` (`drinkpulse/Features/Recovery/RecoveredDataModel+Live.swift:6`). Under UI tests it uses a separate folder.
2. `start()` sweeps old scratch folders, lists `RecoveredStores/` and reads the copies one by one in a detached task (`RecoveredDataModel.swift:90`).
3. `RecoveredCopyReader` copies the files into a scratch folder in `tmp/`, opens that copy with `MigrationPlan` and returns `RecoveredRecords`. The original is never opened.
4. `RecoveredReadMarker` records a read before it starts. A marker left by an ended process shows the copy as unreadable until the user taps Try Again.
5. `RecoveredDataCard` (Today) and `RecoveredDataSection` (Settings) push a `RecoveredDataRoute`. `RecoveredDataView` shows a `RecoveredPreview` built from `MergePlan`.
6. `restore` runs `RestoreMerge.apply`, which makes the plan again on fresh data (`RecoveredDataModel+Actions.swift:67`). Restore, complete export and dismiss write `handledAt`; `RecoveryRetention` may delete the copy 30 days later.
7. Apple Health is written only after the user agrees (`RecoveredDataModel+Health.swift`).

### Missing Profile

- Drinks can exist without a `UserProfile`. `AlcoholDisplay(profile:)` then shows grams at density 0.789, and view models return `nil` for limits, percentages and risk.
- `ProfilePromptCard` (Today, Insights) and `ProfilePromptSection` (Settings) lead to `ProfileSetupSheet`. Sex has no default. `save(in:)` returns `.saved`, `.alreadyExists` or `.failed` and rolls back on an error.

### Delete Data

`DeleteAllData.run` (`drinkpulse/Features/Settings/DeleteAllData.swift`) has two scopes, `.drinks` and `.everything` (ADR-0020). The order is a safety property: suspend the recovery model, pause Health writes, remove Health samples, delete and save, reset onboarding (`.everything` only), then remove copies and backups. While the model is suspended, `DeletingDataCover` covers the app.

**State Management:**
- `@State` for view state; `@Observable` for view models, `ContainerLoader` and `RecoveredDataModel`.
- `@AppStorage` with keys from `drinkpulse/DesignSystem/AppStorageKeys.swift` for device settings and pending notification actions.
- `dp_onboarding_done` is the only source for "onboarding finished" (ADR-0012). Never derive it from a query result.

## Key Abstractions

**`StoreOpenEnvironment`:**
- Purpose: every side effect of the store open (files, probes, clock, build, open).
- Example: `drinkpulse/Domain/Persistence/StoreOpenEnvironment.swift`
- Pattern: struct of values and closures; `production(...)` for the app, scripted seams in tests

**Capability protocols:**
- Purpose: replace system frameworks in tests.
- Examples: `HealthWriting`, `NotificationScheduling`, `ProtectedDataProviding`, `StorageCapacityProviding`, `PasteboardWriting` in `drinkpulse/Services/`
- Pattern: narrow protocol, thin adapter, injected through the initializer

**Environment actions:**
- Purpose: let a tab trigger work owned by the shell.
- Examples: `drinkpulse/Features/Shell/AddDrinkAction.swift`, `drinkpulse/Features/Shell/DrinkLoggedAction.swift`, `drinkpulse/Features/Shell/OnboardingRestart.swift`
- Pattern: action struct plus `@Entry`, passed on by `ShellEnvironment`

**Route values:**
- Purpose: navigation by value.
- Examples: `drinkpulse/Features/AddDrink/AddDrinkRoute.swift`, `drinkpulse/Features/Recovery/RecoveredDataRoute.swift`, `drinkpulse/Features/History/EditEventRoute.swift`
- Pattern: `navigationDestination(for:)` stands outside rows and cards that can disappear. History pushes through `\.historyNavigation`, because UIKit owns its stack.

**`AlcoholDisplay`:**
- Purpose: the one rule for unit, density and label.
- Example: `drinkpulse/Domain/AlcoholDisplay.swift`

**`LoggedDrink` and `YourDrinksReport`:**
- Purpose: snapshots and finished figures for the statistics screen.
- Examples: `drinkpulse/Domain/DrinkStatistics/LoggedDrink.swift`, `drinkpulse/Features/Insights/YourDrinks/YourDrinksReport.swift`

**`TemplateValues` and `TemplateFormStart`:**
- Purpose: carry a template or the start of a form without holding a model that can be deleted meanwhile.
- Examples: `drinkpulse/Features/Templates/TemplateValues.swift`, `drinkpulse/Features/Templates/TemplateFormStart.swift`

## Entry Points

**App:**
- Location: `drinkpulse/drinkpulseApp.swift`
- Triggers: launch
- Responsibilities: delegate, loader, colour scheme, `healthService`

**Notification taps:**
- Location: `drinkpulse/Services/NotificationActionHandler.swift`
- Triggers: a tap on the reminder or the weekly summary
- Responsibilities: `route(identifier:defaults:)` sets a pending flag and posts an event; `RootShellView` opens Add Drink or Insights, and waits while a cover is shown. The reminder is ignored while a form is open in a sheet (`AddDrinkRequest`)

**Widget link:**
- Location: `RootShellView.openLink`, `drinkpulse/Domain/Widget/WidgetLink.swift`
- Triggers: a tap on Add Drink in the Today widget
- Responsibilities: sets the pending flag and opens Add Drink, and waits while a cover is shown. Ignored while a form is open in a sheet, by the same rule as the reminder

**File import:**
- Location: `drinkpulse/Features/Settings/Components/DataSection.swift`
- Triggers: the user picks a JSON or CSV file

**UI-test launch arguments:**
- Location: `drinkpulse/UITestSeed.swift`
- Triggers: `-dp_uitest` and related arguments, Debug builds only

## Architectural Constraints

- **Threading:** the app target uses Swift 6 with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`. Mark value types and helpers that run off the main actor `nonisolated`. The app uses the live store on the main actor. The reader of Drinks by Day opens it in the widget process, on a background queue of the system (`DrinksByDayLoader`). Recovered copies are read in `Task.detached`. There is no `@ModelActor`.
- **Global state:** `ReminderService.shared`, `RollbackGate.shared`, `ShellStartup.hasSeeded` and `UserDefaults`.
- **Tab hosts:** each tab is its own `UIHostingController` and does not inherit the environment of `RootShellView`. Add every new `@Entry` that tab content reads to `ShellEnvironment`.
- **Circular dependencies:** one module, so the compiler does not enforce layers. Known upward references: `Domain/ConsumptionEvent.swift` uses `DrinkTypePreset` (`Features/AddDrink/`), `Services/WeeklySummaryService.swift` uses `InsightsPeriod` (`Features/Insights/`). History and Add Drink use each other's types.
- **Deleted models:** SwiftData traps when an unloaded attribute of a removed object is read. Read a profile through `ifNotRemoved` (`drinkpulse/Domain/PersistentModel+Removed.swift`), check `isDetached` for rows built from a query, and read templates only through `TemplateValues.all(_:)`.
- **CloudKit readiness:** sync is off. Model properties still need defaults or optionals and must not be unique; editable records keep `modifiedDate` and call `touch()`.
- **Store files:** only `Domain/Persistence/` moves or deletes them. `ContainerLoader` and views never do.

## Anti-Patterns

### Grouping drinks by `startOfDay(for: consumptionDate)`

**What happens:** the day is taken from the instant in the phone's zone.
**Why it's wrong:** a drink logged abroad moves to another day, and with it totals, limits and streaks.
**Do this instead:** use `event.day(in: calendar)` and widen fetches by `Calendar.zoneMargin`, as in `drinkpulse/Features/History/HistoryCalendarQueryView.swift`.

### Assuming a profile

**What happens:** code falls back to `?? .who` or `?? .standardDrinks`.
**Why it's wrong:** the app would show limits for a sex or guideline the user never chose.
**Do this instead:** use `AlcoholDisplay(profile:)` and optional limits, as in `drinkpulse/Features/Dashboard/DashboardViewModel.swift`.

### Treating a failed fetch as an empty store

**What happens:** `DataImporter` reads existing records with `(try? context.fetch(...)) ?? []` (`drinkpulse/Domain/DataTransfer/DataImporter.swift:33`).
**Why it's wrong:** after a failed fetch every record looks new, and an import would duplicate the history.
**Do this instead:** let the fetch throw, as `CurrentData.fetch(from:)` does (`drinkpulse/Domain/DataTransfer/CurrentData.swift:32`).

### Domain code that reaches into a feature

**What happens:** `ConsumptionEvent.displayName(in:)` looks up `DrinkTypePreset` from `Features/AddDrink/`.
**Why it's wrong:** the domain model depends on a screen's catalogue.
**Do this instead:** put types shared by Domain and features in `drinkpulse/Domain/`, like `drinkpulse/Domain/DrinkTypeGroup.swift`.

### Editing a shipped schema

**What happens:** a property is changed while the live version stays `SchemaV7`.
**Why it's wrong:** the schema hash changes, and existing stores no longer open.
**Do this instead:** freeze `SchemaV7` as a snapshot like `drinkpulse/Domain/Persistence/Schemas/SchemaV6.swift`, then add `SchemaV8` and a stage.

## Error Handling

**Strategy:** typed errors at the boundaries; the user sees a message, the log gets a category.

**Patterns:**
- Typed throws in persistence and restore: `StartupError`, `StoreStateFile.SaveError`, `StoreRollback.RollbackError`, `RestoreError`.
- Multi-step writes save earlier edits first, then change, save once and call `rollback()` on failure: `RestoreMerge`, `ProfileSetupViewModel`, `TemplateActions`, `DeleteAllData`.
- Saves are passed as a closure, so tests can make them fail.
- When evidence is missing, the persistence code keeps files and reports instead of deleting.
- `PersistenceFetch.all` logs a failed fetch and returns an empty list; use it only where an empty list is harmless.

## Cross-Cutting Concerns

**Logging:** `os.Logger`, subsystem `com.drinkpulse.app`, one category per area (for example `persistence`, `migration`, `RecoveredData`, `HealthService`). Log counts, case names and error types only.

**Validation:** `drinkpulse/Domain/DataTransfer/ImportValidation.swift` and `drinkpulse/Domain/PriceLimits.swift` for files; `drinkpulse/Features/AddDrink/DrinkFormValues.swift` for forms.

**Authentication:** not applicable; the app has no account and no backend. HealthKit and notification permissions are handled in `drinkpulse/Services/`.

**Accessibility and motion:** animations go through `drinkpulse/DesignSystem/DPMotion.swift` and `drinkpulse/DesignSystem/WithMotion.swift`, which honour Reduce Motion.

---

*Architecture analysis: 2026-12-25*
