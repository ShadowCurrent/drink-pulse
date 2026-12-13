---
last_mapped_commit: 3780b441dadd1183feb5032d3ef2bd22a62637c9
last_mapped_at: 2026-12-13
---
<!-- refreshed: 2026-12-13 -->
# Architecture

**Analysis Date:** 2026-12-13

## System Overview

```text
┌──────────────────────────────────────────────────────────────────────┐
│                 App entry: `drinkpulseApp` (@main)                   │
│   `drinkpulse/drinkpulseApp.swift` · ContainerLoadState gate         │
└───────────────┬──────────────────────────────────────┬───────────────┘
                │ .ready(ModelContainer)               │ .failed
                ▼                                      ▼
┌──────────────────────────────────────┐   ┌──────────────────────────┐
│  Shell: `RootShellView`              │   │ `StartupErrorView`       │
│  `Features/Shell/`                   │   │ (pure renderer of model) │
│  UIKitTabShell → ShellTabBarController│   └──────────────────────────┘
│  Add Drink sheet · onboarding cover  │
└───┬────────────┬────────────┬────────┴──────────────┐
    ▼            ▼            ▼                       ▼
┌────────┐ ┌────────────┐ ┌──────────────┐ ┌──────────────────────┐
│ Today  │ │ Insights   │ │ History      │ │ Settings             │
│Dashboard│ │ Features/  │ │ Features/    │ │ Features/Settings/   │
│Features/│ │ Insights/  │ │ History/     │ │                      │
└───┬────┘ └─────┬──────┘ └──────┬───────┘ └──────────┬───────────┘
    │            │               │                    │
    │  @Query ◀──┴───────────────┴────────────────────┘ (views read SwiftData)
    │  view models (@Observable @MainActor) receive plain values
    ▼            ▼
┌──────────────────────────────────────────────────────────────────────┐
│  Domain/  — @Model entities, pure value types, calculations,         │
│             guideline engine, DataTransfer, Persistence (store open) │
└───────────────┬──────────────────────────────────────────────────────┘
                │ ModelContext (SwiftData; CloudKit planned, not enabled)
                ▼
┌──────────────────────────────────────────────────────────────────────┐
│  On-device SwiftData store (app container)                          │
└──────────────────────────────────────────────────────────────────────┘

  Side layer:  `Services/` (notifications, HealthKit, pasteboard,
               protected-data, storage capacity) behind protocols,
               injected into views / view models.
  Shared UI:   `DesignSystem/` (tokens, cards, motion seam, formatters).
  Dev-only:    `Diagnostics/` (`#if DEBUG` timing instrumentation).
```

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| App entry | Scene, startup gate, notification delegate assignment, service injection | `drinkpulse/drinkpulseApp.swift` |
| Container loader | One-shot, single-flight store open; retry policy; startup screen events | `drinkpulse/Features/Shell/ContainerLoader.swift` |
| Root shell | Four tabs, Add Drink sheet, first-run cover, logging haptic, notification routing | `drinkpulse/Features/Shell/RootShellView.swift` |
| UIKit tab bar | `UITabBarController` hosted via `UIViewControllerRepresentable` (ADR-0014) | `drinkpulse/Features/Shell/UIKitTabShell.swift`, `ShellTabBarController.swift` |
| Shell environment | Injects `modelContext`, `healthService`, `addDrink`, `drinkLogged` into each hosted page | `drinkpulse/Features/Shell/ShellEnvironment.swift` |
| Today | Daily hero, tiles, limits, week chart | `drinkpulse/Features/Dashboard/DashboardView.swift`, `DashboardViewModel.swift` |
| Add Drink | Two-step flow: type list → serving/strength input, save | `drinkpulse/Features/AddDrink/AddDrinkView.swift`, `DrinkDetailInputView.swift` |
| History | Day-grouped list and calendar; UIKit header and navigator (ADR-0015) | `drinkpulse/Features/History/HistoryView.swift`, `HistoryViewModel.swift`, `Header/` |
| Insights | Period charts, trends, health metrics, guideline comparison | `drinkpulse/Features/Insights/InsightsView.swift`, `InsightsViewModel.swift` |
| Settings | Form: profile, guideline, notifications, Health, data, privacy | `drinkpulse/Features/Settings/SettingsView.swift` |
| Onboarding | First-run flow shown as full-screen cover | `drinkpulse/Features/Onboarding/OnboardingView.swift`, `OnboardingViewModel.swift` |
| Domain entities | SwiftData models (grams are primary data) | `drinkpulse/Domain/ConsumptionEvent.swift`, `DrinkTemplate.swift`, `UserProfile.swift` |
| Guideline engine | Limits per guideline and sex; risk levels | `drinkpulse/Domain/GuidelineChoice+Limits.swift`, `GuidelineLimits.swift`, `RiskLevel.swift` |
| Unit / density rules | Display mode density and physical density (ADR-0005/0006) | `drinkpulse/Domain/AlcoholUnit.swift` |
| Schema and migration | Versioned schemas V1–V5 and migration plan | `drinkpulse/Domain/Persistence/Schemas/`, `MigrationPlan.swift` |
| Store open | Bootstrap, preflight, probe, rollback, recovery manifests | `drinkpulse/Domain/Persistence/StoreBootstrap.swift`, `StoreOpenCoordinator.swift` |
| Data transfer | Backup export and import, legacy import | `drinkpulse/Domain/DataTransfer/` |
| Health service | Apple Health write-back behind `HealthWriting` | `drinkpulse/Services/HealthService.swift`, `HealthKitAdapter.swift` |
| Reminder service | Daily log reminders and weekly summary via `NotificationScheduling` | `drinkpulse/Services/ReminderService.swift`, `WeeklySummaryService.swift` |
| Notification routing | `UNUserNotificationCenterDelegate` and tap routing | `drinkpulse/Services/NotificationActionHandler.swift` |
| Design system | Tokens, card style, motion seam, risk palette, percent formatter | `drinkpulse/DesignSystem/` |

## Pattern Overview

**Overall:** SwiftUI + SwiftData MVVM-lite. Views own `@Query` reads and simple mutations; `@Observable @MainActor` view models hold computation and receive plain values. Platform capabilities sit behind protocol-based services. Two UIKit islands (tab bar, History header/calendar) are allowed by ADR-0014/0015/0016.

**Key Characteristics:**
- No repository layer. ADR-0004 supersedes ADR-0003; do not add one.
- Unit of truth is grams of pure alcohol; standard drinks, units and BAC are derived (`drinkpulse/Domain/AlcoholUnit.swift`).
- Single-user, on-device, no backend. The only sync path is SwiftData/CloudKit, which is planned and not enabled.
- Strict Swift 6 concurrency. UI, view models and services are `@MainActor`; pure domain types are `nonisolated` where read off-main (e.g. `drinkpulse/Domain/Persistence/Schemas/SchemaV5.swift`).
- Startup is gated: the first frame renders a blank background; container open runs in a `.task` after the first frame (`drinkpulse/drinkpulseApp.swift`).
- Environment-based manual DI, no DI framework (`drinkpulse/Features/Shell/ShellEnvironment.swift`, `drinkpulse/DesignSystem/AppStorageKeys.swift`).

## Layers

**App / Startup:**
- Purpose: Start the app, open the store, gate the UI on load state.
- Location: `drinkpulse/drinkpulseApp.swift`, `drinkpulse/Features/Shell/ContainerLoader.swift`, `drinkpulse/Features/Shell/StartupErrorView.swift`, `StartupErrorScreenModel.swift`
- Contains: `@main` App, `ContainerLoadState` (`.loading` / `.ready` / `.failed`), startup error model.
- Depends on: `Domain/Persistence/`, `Services/`
- Used by: Nothing above it.

**Features (presentation):**
- Purpose: One folder per screen area; View, ViewModel, and feature-local components.
- Location: `drinkpulse/Features/<Feature>/` (Shell, Dashboard, AddDrink, History, Insights, Settings, Onboarding)
- Contains: SwiftUI views, `@Observable @MainActor` view models, `Components/` subfolders.
- Depends on: `Domain/`, `Services/` (through injected protocols or environment), `DesignSystem/`
- Used by: Shell (`RootShellView`) only.

**Domain:**
- Purpose: Persistent entities and pure-Swift business rules.
- Location: `drinkpulse/Domain/`
- Contains: `@Model` classes (`ConsumptionEvent`, `DrinkTemplate`, `UserProfile`), calculators (`WeeklySummaryCalculator.swift`, `AlcoholFreeDayRule.swift`), guideline types, `DataTransfer/`, `Persistence/`.
- Depends on: SwiftData, Foundation only. No UI imports (`drinkpulse/Domain/**`).
- Used by: Features, Services.

**Services:**
- Purpose: Wrap platform frameworks behind narrow protocols so logic is testable with fakes.
- Location: `drinkpulse/Services/`
- Contains: `ReminderService` + `NotificationScheduling`, `HealthService` + `HealthWriting` (+ `HealthKitAdapter`, `UITestHealthStore`), `NotificationActionHandler`, `ProtectedDataService`, `StorageCapacityService`, `PasteboardService`, `WeeklySummaryService`, `HealthBulkRemoval`, `HealthWriteHooks`.
- Depends on: System frameworks (UserNotifications, HealthKit, UIKit pasteboard) via adapters.
- Used by: Shell, Settings, AddDrink/History through `EventActions` and `HealthWriteHooks`.

**Design system:**
- Purpose: Single source for colour, card, motion and formatting decisions.
- Location: `drinkpulse/DesignSystem/`
- Contains: `Brand.swift`, `BrandCardStyle.swift`, `DPMotion.swift`, `WithMotion.swift`, `FirstRunReveal.swift`, `DPPercent.swift`, `RiskLevel+Tone.swift`, shared cards (`MetricTile`, `TilePair`, `LimitGaugeRow`), `NoDrinksYetView`.
- Depends on: Domain value types (e.g. `RiskLevel`).
- Used by: Features.

**Diagnostics:**
- Purpose: Dev-only timing instrumentation.
- Location: `drinkpulse/Diagnostics/`
- Contains: `#if DEBUG` view-load timing. Not part of production paths.

## Data Flow

### Primary Request Path (log a drink)

1. Tap "Add Drink" (`addDrink.button`) in a screen toolbar → `\.addDrink` environment action (`drinkpulse/Features/Shell/AddDrinkAction.swift`) sets `showAddDrink` in `RootShellView`.
2. `AddDrinkView` presents `DrinkTypeListView` → `DrinkDetailInputView(preset:prefill:dismissSheet:)` (`drinkpulse/Features/AddDrink/`).
3. Confirm (`drinkForm.confirm`) inserts a `ConsumptionEvent` via `@Environment(\.modelContext)`, writes the Health sample through `HealthWriteHooks` when enabled (`drinkpulse/Services/HealthWriteHooks.swift`).
4. The user-log path calls `\.drinkLogged` (`drinkpulse/Features/Shell/DrinkLoggedAction.swift`) → `LogFeedback` decides haptic from `DashboardViewModel.todayPct` (`drinkpulse/Features/Shell/LogFeedback.swift`).
5. `@Query` in Today, Insights, History re-evaluates and view models recompute from the new `[ConsumptionEvent]`.

### Startup Path

1. `drinkpulseApp.init()` resets transient defaults, assigns `NotificationActionHandler` as delegate synchronously, builds `ContainerLoader` with an `open` closure (`drinkpulse/drinkpulseApp.swift`).
2. Scene shows a blank background (`.loading`); `.task { await loader.loadIfNeeded() }` runs the open after first frame.
3. Open path: UI-test container under `UITestSeed.isActive`, otherwise `StoreBootstrap.makeContainer(schema:configuration:protectedData:)` (`drinkpulse/Domain/Persistence/StoreBootstrap.swift`), which runs `StoreOpenCoordinator` (preflight, probe, rollback, backups).
4. `.ready(container)` → `RootShellView().modelContainer(container)`; `.failed(error)` → `StartupErrorView`. Protected-data and scene-phase signals re-trigger open per the D-06 retry policy.

### Notification Tap Path

1. `UNUserNotificationCenter` calls `NotificationActionHandler.didReceive` → `static route(identifier:defaults:)`.
2. Cold launch: sets a pending flag in `UserDefaults` (`AppStorageKeys.pendingAddDrink` / `pendingOpenInsights`), consumed by `RootShellView` through `@AppStorage`.
3. Warm app: posts a tap notification observed by the shell, which switches tab or opens Add Drink. While the onboarding cover is up, actions wait (`RootShellView`).

### Secondary Flow: Edit / Delete

- History row → `historyNavigation` push of `HistoryDestination.editEvent(EditEventRoute(uuid:))` (`drinkpulse/Features/History/EditEventRoute.swift`, UIKit navigator in `Header/`).
- `EditEventDestination` resolves the live event with a `@Query` on `uuid`; mutations via `EventActions` (`drinkpulse/Features/History/EventActions.swift`).

**State Management:**
- View-owned state: `@State private var` (e.g. `selectedTab`, `showAddDrink` in `RootShellView`).
- Preferences and flags: `@AppStorage` keys in `drinkpulse/DesignSystem/AppStorageKeys.swift`. `dp_onboarding_done` is write-only from explicit user action (ADR-0012).
- Persisted state: SwiftData only. No view model owns persistence.
- Shared injected state: environment values (`\.healthService`, `\.firstRunRevealed`, `\.replayOnboarding`).

## Key Abstractions

**`VersionedSchema` (SchemaV1–SchemaV5):**
- Purpose: Frozen shape snapshots for SwiftData migration.
- Examples: `drinkpulse/Domain/Persistence/Schemas/SchemaV1.swift` … `SchemaV5.swift`, `drinkpulse/Domain/Persistence/MigrationPlan.swift`
- Pattern: New version per model change; never amend a shipped version (AGENTS.md, ADR-0009).

**`ConsumptionEvent` / `DrinkTemplate`:**
- Purpose: Logged drink (grams, quantity, volume, time, optional template reference or snapshot) and reusable preset.
- Examples: `drinkpulse/Domain/ConsumptionEvent.swift`, `ConsumptionEvent+Detached.swift`, `drinkpulse/Domain/DrinkTemplate.swift`
- Pattern: Templates and events are separate; editing a template never rewrites past events. Identity is `uuid` with `modifiedDate` LWW (ADR-0010).

**`GuidelineChoice` / `GuidelineLimits`:**
- Purpose: Choose a guideline and derive physical-gram limits per biological sex. `GuidelineLimits` is a value type, never stored.
- Examples: `drinkpulse/Domain/GuidelineChoice.swift`, `GuidelineChoice+Limits.swift`, `GuidelineLimits.swift`
- Pattern: Computed on the fly via `GuidelineChoice.limits(for: BiologicalSex)`.

**`RiskLevel`:**
- Purpose: Single risk classification and over-limit rule with a 0.0005 relative tolerance.
- Examples: `drinkpulse/Domain/RiskLevel.swift`, `drinkpulse/DesignSystem/RiskLevel+Tone.swift`
- Pattern: One palette (`RiskLevel.tone`) for every risk mark; never colour alone.

**Service protocol + adapter:**
- Purpose: Testable platform wrappers (ADR-0008).
- Examples: `drinkpulse/Services/NotificationScheduling.swift` (adapter for `UNUserNotificationCenter`), `drinkpulse/Services/HealthWriting.swift` (`HealthKitAdapter`, `UITestHealthStore`), `drinkpulse/Services/ProtectedDataService.swift`
- Pattern: `@MainActor final class` takes the protocol by initializer injection, defaulting to the real adapter.

**`ContainerLoader`:**
- Purpose: Owns startup state machine and retry policy; never touches store files.
- Examples: `drinkpulse/Features/Shell/ContainerLoader.swift`
- Pattern: `@Observable @MainActor`; decisions live in value-type models so the view is a pure renderer.

## Entry Points

**App launch:**
- Location: `drinkpulse/drinkpulseApp.swift`
- Triggers: System launch, scene phase changes, protected-data signal.
- Responsibilities: Notification delegate, container open, `HealthService` root injection, color scheme.

**Root shell:**
- Location: `drinkpulse/Features/Shell/RootShellView.swift`
- Triggers: `.ready` state.
- Responsibilities: Tab pages, Add Drink sheet, onboarding cover, sensory feedback, notification-driven navigation.

**Notification delegate:**
- Location: `drinkpulse/Services/NotificationActionHandler.swift`
- Triggers: Notification tap or delivery.
- Responsibilities: Route tap to pending flag (cold) or notification (warm). Logs tap kind only.

**UI-test seeding:**
- Location: `drinkpulse/UITestSeed.swift`, `drinkpulse/Features/Shell/ShellStartup.swift`
- Triggers: `-dp_uitest` launch argument (Debug-gated hooks).
- Responsibilities: Deterministic test container and state; never reachable in production.

## Architectural Constraints

- **Threading:** Main-actor UI and view models. SwiftData `ModelContext` is main-actor bound. Chart and colour providers read off-main and must be `@Sendable` or `nonisolated` (`drinkpulse/DesignSystem/Brand.swift`).
- **Global state:** `UITestSeed` and `AppStorage` keys read process-wide; `UserDefaults.standard` used by `NotificationActionHandler.route` and `UITestSeed.resetTransientDefaults()` (`drinkpulse/drinkpulseApp.swift`).
- **Circular imports:** None detected (Swift module, single target).
- **Environment propagation:** Each tab page is its own `UIHostingController`, so it does not inherit the root environment. A new `@Entry` read by tab content must be added to `ShellEnvironment` (`drinkpulse/Features/Shell/ShellEnvironment.swift`).
- **Domain purity:** `drinkpulse/Domain/` must not import SwiftUI or UIKit. Persistence store-open code lives there too, so it is not just models.
- **Outbound network:** None. Only CloudKit (planned) may leave the device. No URL sessions exist in `drinkpulse/`.
- **UIKit allowlist:** Only `Features/Shell/` tab bar, `Features/History/Header/`, and `Features/History/Components/DecoratedCalendar.swift` may import UIKit (ADR-0016).

## Anti-Patterns

### ObservableObject / @Published / @StateObject

**What happens:** Not present in the codebase today (verified by search of `drinkpulse/`).
**Why it's wrong:** Violates ADR-0002 and project stack rules.
**Do this instead:** `@Observable @MainActor final class` view model, `@State` at owner, `@Bindable` for bindings (see `drinkpulse/Features/Dashboard/DashboardViewModel.swift`).

### Persistence inside view models

**What happens:** View models receive `[ConsumptionEvent]` and `UserProfile?` as plain values; they do not hold `ModelContext`.
**Why it's wrong:** Breaks ADR-0004 and makes logic depend on the store.
**Do this instead:** Read with `@Query` in the view, pass values in, mutate through `@Environment(\.modelContext)` or `EventActions`.

### Writing to `dp_onboarding_done` from non-user paths

**What happens:** Only `OnboardingView.onFinish` writes it (`drinkpulse/Features/Shell/RootShellView.swift`).
**Why it's wrong:** A transient empty `@Query` must never mark onboarding done (ADR-0012).
**Do this instead:** Keep the write behind the explicit user action.

## Error Handling

**Strategy:** Typed errors surfaced to the user or handled meaningfully. No empty `catch` blocks.

**Patterns:**
- Store open failures map to `StartupError` and `StoreDiagnosis`; the UI shows `StartupErrorView` with privacy-safe diagnostics (`drinkpulse/Domain/Persistence/StartupError.swift`, `StartupDiagnostics+Text.swift`).
- Import failures are typed (`ImportError`, `drinkpulse/Domain/DataTransfer/ImportError.swift`).
- Health write failures warn only when write is denied or a delete fails (`drinkpulse/Services/HealthService.swift`).
- Delete All Data rolls back on save failure via `drinkpulse/Features/Settings/DeleteAllData.swift`.

## Cross-Cutting Concerns

**Logging:** `os.Logger` with subsystem `com.drinkpulse.app` and per-area categories (`startupLog` in `drinkpulseApp.swift`, `Shell` in `RootShellView.swift`). Values logged are counts, enum cases, durations; no health data.

**Validation:** Domain value types and validators (e.g. `CustomNameSuggestionFilter.swift`, `DrinkTemplate.swift`) reject invalid input; view models gate on them.

**Authentication:** Not applicable. No account. Health authorization through `HealthService` and notification authorization through `ReminderService`.

**Accessibility and motion:** `DPMotion.animation(_:reduceMotion:)` is the single Reduce Motion seam (`drinkpulse/DesignSystem/DPMotion.swift`), ADR-0013.

**Localization:** All user-facing strings via `String(localized:)`, English only.

---

*Architecture analysis: 2026-12-13*
