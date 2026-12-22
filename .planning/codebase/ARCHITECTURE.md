---
last_mapped_commit: e8c676a0e51bc7398fe339dec5c2a73cb865fe92
last_mapped_at: 2026-12-22
---
<!-- refreshed: 2026-12-22 -->
# Architecture

**Analysis Date:** 2026-12-22

## System Overview

```text
┌─────────────────────────────────────────────────────────────────────┐
│  App entry + launch gate                                            │
│  `drinkpulse/drinkpulseApp.swift` -> `Features/Shell/ContainerLoader`│
├─────────────────────────────────────────────────────────────────────┤
│  Shell: UIKit tab bar, Add Drink sheet, onboarding cover, haptics   │
│  `Features/Shell/RootShellView.swift`, `UIKitTabShell.swift`        │
├───────────┬───────────┬───────────┬───────────┬─────────┬───────────┤
│ Dashboard │ Insights  │ History   │ Settings  │ AddDrink│ Onboarding│
│ (Today)   │ +YourDrinks│ +Header/ │           │ (sheet) │ (cover)   │
└─────┬─────┴─────┬─────┴─────┬─────┴─────┬─────┴────┬────┴─────┬─────┘
      │ @Query, modelContext, view models (plain values)        │
      ▼                                 ▼                      ▼
┌──────────────────────────┐  ┌──────────────────┐  ┌─────────────────┐
│ Domain/                  │  │ Services/        │  │ DesignSystem/   │
│ models, calculations,    │  │ Health, notif.,  │  │ tokens, shared  │
│ DrinkStatistics/,        │  │ protected data,  │  │ components      │
│ DataTransfer/,           │  │ capacity, paste- │  └─────────────────┘
│ Persistence/             │  │ board            │
└────────────┬─────────────┘  └────────┬─────────┘
             ▼                         ▼
┌──────────────────────────┐  ┌──────────────────────────────────────┐
│ SwiftData store + state  │  │ HealthKit, UserNotifications, UIKit  │
│ file + backup folders    │  │ app APIs                             │
└──────────────────────────┘  └──────────────────────────────────────┘
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| `drinkpulseApp` | Schema, notification delegate, `HealthService`, switch on `loader.state` | `drinkpulse/drinkpulseApp.swift` |
| `ContainerLoader` | Single-flight store open, retry policy, error screen state | `drinkpulse/Features/Shell/ContainerLoader.swift` |
| `RootShellView` | Tabs, Add Drink sheet, onboarding cover, pending notification actions, log haptic | `drinkpulse/Features/Shell/RootShellView.swift` |
| `UIKitTabShell` / `ShellTabBarController` | UIKit tab bar hosting four SwiftUI pages | `drinkpulse/Features/Shell/` |
| `ShellEnvironment` | Re-injects environment into each hosting controller | `drinkpulse/Features/Shell/ShellEnvironment.swift` |
| `DashboardView` + view model | Today: totals, limits, week chart, streaks | `drinkpulse/Features/Dashboard/` |
| `InsightsView` + view model | Period navigation, charts, health metrics, guideline comparison | `drinkpulse/Features/Insights/` |
| Your Drinks | `YourDrinksReport`, card, pushed statistics screen, wording | `drinkpulse/Features/Insights/YourDrinks/` |
| `HistoryHeader` / `HistoryHostingController` | UIKit navigation bar, search, push/pop | `drinkpulse/Features/History/Header/` |
| `HistoryView` + query views | Paged list, calendar, search results, Edit Drink | `drinkpulse/Features/History/` |
| `AddDrinkView` flow | Type list, detail form, draft, serving options | `drinkpulse/Features/AddDrink/` |
| `SettingsView` sections | Profile, guideline, preferences, notifications, Health, data | `drinkpulse/Features/Settings/` |
| `OnboardingView` + view model | First-run profile creation | `drinkpulse/Features/Onboarding/` |
| `DrinkStatistics` types | Pure figures over `LoggedDrink` snapshots | `drinkpulse/Domain/DrinkStatistics/` |
| `StoreOpenCoordinator` | Backup, open, classify, roll back | `drinkpulse/Domain/Persistence/` |

## Pattern Overview

**Overall:** SwiftUI MVVM with `@Query` in views and stateless (persistence-free) `@Observable` view models. No repository layer (ADR-0004).

**Key Characteristics:**
- Views read SwiftData with `@Query` and mutate through `@Environment(\.modelContext)`.
- View models receive plain `[ConsumptionEvent]` / `UserProfile?` values.
- Pure logic lives in value types and `nonisolated` enums, so it is testable without SwiftUI.
- Platform capabilities sit behind protocols in `Services/`.
- DI is manual: initializer parameters with defaults, and `@Entry` environment values.
- Three UIKit areas only: shell tab bar (ADR-0014), History header (ADR-0015), `DecoratedCalendar` (ADR-0016).

## Layers

**Shell (app composition):**
- Purpose: launch gate, tab navigation, cross-tab actions
- Location: `drinkpulse/drinkpulseApp.swift`, `drinkpulse/Features/Shell/`
- Depends on: every feature, `Domain/Persistence`, `Services`
- Used by: the `@main` scene

**Features (presentation):**
- Purpose: screens, view models, feature-local value types
- Location: `drinkpulse/Features/<Name>/`
- Depends on: `Domain`, `Services`, `DesignSystem`
- Used by: Shell. Features also use each other: History uses AddDrink's `DrinkServingSection`, `DrinkFormValues` and presets; Insights uses AddDrink's `DrinkTypePreset` and `DecorativeEmoji`.

**Domain:**
- Purpose: `@Model` entities, calculations, statistics, backup format, store lifecycle
- Location: `drinkpulse/Domain/`
- Depends on: Foundation, SwiftData, a few protocols from `Services/` (`ProtectedDataProviding`, `StorageCapacityProviding`)
- Used by: Features, Services
- Outward references that exist: `ConsumptionEvent.displayName(in:)` uses `DrinkTypePreset` (`Features/AddDrink`); `ReminderWeekdays` uses `AppStorageKeys` (`DesignSystem`); `GuidelineChoice+Display.swift` and `DataTransfer/BackupDocument.swift` import SwiftUI

**Services:**
- Purpose: framework wrappers
- Location: `drinkpulse/Services/`
- Depends on: `Domain`, `AppStorageKeys`, `UITestSeed` (for the test fakes)
- Used by: Shell, Features, Persistence

**DesignSystem:**
- Purpose: colours, card style, shared components, motion and accessibility seams
- Location: `drinkpulse/DesignSystem/`
- Used by: all features

## Data Flow

### Launch

1. `drinkpulseApp.init` assigns the notification delegate synchronously and builds `ContainerLoader` (`drinkpulseApp.swift`).
2. `.task` calls `loader.loadIfNeeded()` after the first frame.
3. The open closure calls `StoreBootstrap.makeContainer` (or `UITestSeed.makeContainer` under `-dp_uitest`).
4. `StoreOpenCoordinator.open()`: protected-data check, state load, journal resume, block checks, pending check, preflight, backup, journal, open.
5. `.ready` shows `RootShellView().modelContainer(container)`; `.failed` shows `StartupErrorView`, a renderer of `StartupErrorScreenModel`.
6. `ShellStartup.run` seeds UI-test fixtures and runs `RecordDeduplicator.sweep`.

### Log a drink (primary write path)

1. `\.addDrink` (from `AddDrinkToolbarItem` or a reminder tap) presents `AddDrinkView`.
2. `DrinkTypeListView` pushes `AddDrinkRoute` (`.preset` / `.recent`) to `DrinkDetailInputView`.
3. `AddDrinkDraft` keeps entered values across back navigation (`Features/AddDrink/AddDrinkDraft.swift`).
4. `save()` in `DrinkDetailInputView+Logic.swift`: build `ConsumptionEvent`, `modelContext.insert`, `RecordDeduplicator.ensureUniqueIdentity`, `HealthWriteHooks.write`, `drinkLogged(event)`, dismiss the sheet.
5. `RootShellView.playLogFeedback` picks the haptic through `LogFeedback`, which reads `DashboardViewModel.todayPct`.
6. `@Query` in each tab picks up the insert.

### Read path (Today, Insights)

1. `@Query` returns all events and profiles.
2. `onChange(of:initial:)` copies them into the view model.
3. View model computes aggregates. `InsightsViewModel` caches grams per day on `events` / `profile` `didSet`.

### Your Drinks

1. `InsightsViewModel.yourDrinks` (`YourDrinks/InsightsViewModel+YourDrinks.swift`) builds a cache key: data revision, calendar, period, offset, today, density.
2. Events become `LoggedDrink` snapshots, alcoholic and 0 % in separate lists.
3. `YourDrinksReport.init` calls the `Domain/DrinkStatistics` types. A hidden part is `nil`.
4. `YourDrinksCard` (a `NavigationCard`) pushes `YourDrinksView`; wording comes from `+YourDrinksText` and `+YourDrinksComparison`.

### History

1. The shell builds the History page as `HistoryHeader(environment:)` with no SwiftUI `NavigationStack`.
2. `HistoryHostingController` owns the segmented control and `UISearchController`; they write `HistoryHeaderState`.
3. `HistoryView` switches between `HistoryListQueryView` (count-based paging) and `HistoryCalendarQueryView` (visible month plus selected day).
4. Search: `HistorySearchFilter.predicate` narrows the fetch, `apply(to:)` matches text in memory with `SearchTextMatcher`.
5. A row calls `historyNavigation.push(.editEvent(EditEventRoute(uuid:)))`; `EditEventDestination` re-queries by `uuid`.
6. Edit save: `DrinkFormValues.write(to:)`, `event.touch()`, `HealthWriteHooks.update`, `pop()`.
7. Log Again and Delete go through `EventActions`.

### Notifications

1. `NotificationActionHandler.route(identifier:)` sets a pending `UserDefaults` flag and posts a `Notification`.
2. `RootShellView` consumes it (opens Add Drink or selects Insights), waiting while onboarding is up.
3. On each `.active` scene phase the shell calls `scheduleIfEnabled` on `ReminderService.shared` and `WeeklySummaryService`.

**State Management:**
- Persistent data: SwiftData, observed by `@Query`.
- Settings and flags: `@AppStorage` with `AppStorageKeys`.
- Screen state: `@State`; view models held in `@State`.
- Shared transient objects: `AddDrinkDraft` (sheet environment), `HistoryHeaderState` (UIKit and SwiftUI), `HealthService` (app environment).

## Key Abstractions

**Grams of pure alcohol:**
- Purpose: unit of truth; everything else is derived
- Examples: `Domain/ConsumptionEvent.swift` (`alcoholGrams(density:)`, `pureAlcoholGrams`), `Domain/AlcoholUnit.swift` (`density(for:)`, `gramsPerUnit(for:)`)
- Pattern: callers pass the mode density; physical mass always uses 0.789

**Guideline limits:**
- Purpose: thresholds computed on demand
- Examples: `Domain/GuidelineChoice+Limits.swift` (`effectiveLimits`), `Domain/GuidelineLimits.swift`, `Domain/RiskLevel.swift` (`from(pct:)`, `isOverLimit(pct:)`)

**Shared day rule:**
- Purpose: one definition of alcohol-free and heavy days
- Examples: `Domain/AlcoholFreeDayRule.swift`, used by Today and Insights

**Statistic values:**
- Purpose: one `nonisolated` `Equatable` `Sendable` struct per figure, failable init when there is nothing to show
- Examples: `Domain/DrinkStatistics/ConsumptionChange.swift`, `DrinkingHabits.swift`, `DrinkTypesByMonth.swift`

**Form values:**
- Purpose: make the unsaved-changes check and Save agree
- Examples: `Features/AddDrink/DrinkFormValues.swift`, `Features/History/EditDrinkServing.swift`, `Features/History/UnsavedEditGuard.swift`

**Service protocols:**
- Examples: `HealthWriting` (`Services/HealthWriting.swift`), `NotificationScheduling`, `ProtectedDataProviding`, `StorageCapacityProviding`, `PasteboardWriting`
- Pattern: protocol, thin system adapter, fake in tests or `UITest*` stub

**Action values in environment:**
- Examples: `AddDrinkAction`, `DrinkLoggedAction`, `HistoryNavigation`, `OnboardingReplayAction`
- Pattern: struct wrapping a `@MainActor` closure, default does nothing, so previews stay inert

**Record identity:**
- Purpose: CloudKit-safe uniqueness in app code
- Examples: `uuid` + `modifiedDate` + `touch()` on models; `Domain/Persistence/RecordDeduplicator.swift`, `UserProfileStore.swift`, `Domain/DataTransfer/DataImporter.swift`

## Entry Points

**App:**
- Location: `drinkpulse/drinkpulseApp.swift`
- Triggers: launch
- Responsibilities: schema, delegate, loader, color scheme, root view switch

**Notification tap:**
- Location: `drinkpulse/Services/NotificationActionHandler.swift`
- Triggers: `UNUserNotificationCenter` delegate callback

**UI-test hooks:**
- Location: `drinkpulse/UITestSeed*.swift`
- Triggers: `-dp_uitest` launch arguments; real code in Debug only, Release has a stub

## Architectural Constraints

- **Threading:** Swift 6 strict concurrency. View models, services and UI are `@MainActor`. Pure domain types and tokens read off-main are `nonisolated`. No `@ModelActor` or detached data work.
- **Global state:** `ReminderService.shared` (one instance is required by its epoch checks). `ViewLoadLogger.pending` (Debug). `UITestSeed` static flags.
- **Hosting boundary:** each tab page and each History pushed page is its own `UIHostingController` and inherits no environment. A new `@Entry` read there must be added to `ShellEnvironment`.
- **History navigation:** no `NavigationStack` under the UIKit header. `NavigationLink` and SwiftUI `dismiss` do not push or pop there.
- **Schema:** live shape is `SchemaV5` (the top-level models). V1 to V4 are frozen snapshots. A shape change needs a new version and stage.
- **CloudKit/HealthKit:** sync is off (no container entitlement). No `@Attribute(.unique)`; every stored property has a default or is optional. `healthKitUUID` is device-local.
- **`DrinkTemplate`:** persisted, exported, imported and deleted, but no screen creates or edits one.

## Anti-Patterns

### NavigationStack habits inside History

**What happens:** `NavigationLink` or `dismiss` in History or Edit Drink.
**Why it's wrong:** there is no SwiftUI stack; the link renders dimmed and `dismiss` does not pop.
**Do this instead:** call `historyNavigation.push` / `pop` (`Features/History/Header/HistoryNavigation.swift`).

### New environment value without shell passthrough

**What happens:** `.environment` set on `RootShellView` only.
**Why it's wrong:** tab pages do not receive it.
**Do this instead:** add it to `Features/Shell/ShellEnvironment.swift` and `ShellEnvironment+Preview.swift`.

### Domain code reaching into features

**What happens:** `ConsumptionEvent.displayName(in:)` reads `DrinkTypePreset`.
**Why it's wrong:** the model layer depends on a feature and formats UI text.
**Do this instead:** put new formatting in the feature (as `Features/History/Components/EventRowStrings.swift` does); do not add more outward references from `Domain/`.

### Re-deriving limits or thresholds

**What happens:** comparing `pct > 1` or recomputing a limit locally.
**Why it's wrong:** it skips the tolerance and lets screens and haptics disagree.
**Do this instead:** use `RiskLevel.isOverLimit(pct:)` and `GuidelineChoice.effectiveLimits` (see `Features/Shell/LogFeedback.swift`).

### Separate save and comparison logic in forms

**What happens:** a form builds its saved values apart from its change check.
**Why it's wrong:** the discard question and Save drift apart.
**Do this instead:** go through `DrinkFormValues.saved…` and `isUnchanged(from:)`.

## Error Handling

**Strategy:** typed errors where the user or a recovery path must react; log category only; never log health data.

**Patterns:**
- Store open throws only `StartupError` (`Domain/Persistence/StartupError.swift`).
- Import throws `ImportError`; `DataSection` shows an alert.
- Destructive multi-step work does one `do/catch` with `rollback()` (`Features/Settings/DeleteAllData.swift`).
- Health and notification writes are best-effort and logged (`Services/HealthService.swift`, `Services/ReminderService.swift`).
- `PersistenceFetch.all` logs a failed fetch and returns empty.
- Some `try?` calls carry no comment (`Services/HealthWriteHooks.swift`, `Domain/Persistence/UserProfileStore.swift`, `Domain/DataTransfer/DataImporter.swift`). Do not copy them; the project rule requires a reason.

## Cross-Cutting Concerns

**Logging:** `os.Logger`, subsystem `com.drinkpulse.app`, per-area category. `Diagnostics/ViewLoadLogger.swift` times view loads in Debug.
**Validation:** in value types (`DrinkPrice`, `DrinkFormValues`, `ReminderWeekdays`, `HistorySearchFilter`).
**Authentication:** none. Health and notification permissions go through services.
**Accessibility:** `DPMotion` / `withMotion` for Reduce Motion, `DPAdaptiveStack` for large type, chart descriptors in `Features/Insights/Components/*+Accessibility.swift`.
**Localization:** `drinkpulse/Localizable.xcstrings`, English only.

---

*Architecture analysis: 2026-12-22*
