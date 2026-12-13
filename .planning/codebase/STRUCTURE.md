---
last_mapped_commit: 3780b441dadd1183feb5032d3ef2bd22a62637c9
last_mapped_at: 2026-12-13
---
# Codebase Structure

**Analysis Date:** 2026-12-13

## Directory Layout

```
drinkpulse/                          # repo root
├── drinkpulse/                      # app target (250 Swift files, none over 300 lines)
│   ├── drinkpulseApp.swift          # @main entry, startup gate, delegate assignment
│   ├── UITestSeed*.swift            # UI-test seeding (Debug / -dp_uitest only)
│   ├── AppIcon.icon/                # app icon asset
│   ├── Assets.xcassets/             # colour and image assets (incl. RiskLow/Moderate/High, AccentColor)
│   ├── Preview Content/             # excluded from the size check
│   ├── Domain/                      # models, pure calculations, persistence, data transfer
│   ├── Features/                    # one folder per screen area
│   ├── Services/                    # platform-capability wrappers behind protocols
│   ├── DesignSystem/                # tokens, cards, motion, formatters
│   └── Diagnostics/                 # #if DEBUG instrumentation
├── drinkpulseTests/                 # unit tests, mirror app folders
├── drinkpulseUITests/               # XCUITest, Features/<X>/ mirror
├── docs/                            # architecture.md, domain.md, DEVLOG.md, plans/, decisions/
├── .planning/                       # GSD planning: PROJECT.md, ROADMAP.md, phases/, codebase/
├── .claude/                         # agent context (current-focus.md, open-questions.md), worktrees
└── drinkpulse.xcodeproj             # Xcode project (synchronized folder groups)
```

## Directory Purposes

**`drinkpulse/Domain/`:**
- Purpose: Persistent entities and pure business logic. No SwiftUI or UIKit.
- Contains: `@Model` entities (`ConsumptionEvent.swift`, `DrinkTemplate.swift`, `UserProfile.swift`), unit and density rules (`AlcoholUnit.swift`, `UnitSystem*.swift`), guideline types (`GuidelineChoice*.swift`, `GuidelineLimits.swift`), risk (`RiskLevel.swift`), weekly summary (`WeeklySummaryCalculator.swift`), alcohol-free-day rules (`AlcoholFreeDayRule.swift`, `AlcoholFreeDayStatus.swift`), `Calendar+Days.swift`.
- Key files: `drinkpulse/Domain/AlcoholUnit.swift`, `drinkpulse/Domain/GuidelineChoice+Limits.swift`, `drinkpulse/Domain/ConsumptionEvent+Detached.swift`.

**`drinkpulse/Domain/Persistence/`:**
- Purpose: Store open, migration, recovery, startup diagnostics.
- Contains: `StoreBootstrap.swift`, `StoreOpenCoordinator*.swift`, `StoreProbe.swift`, `StoreRollback.swift`, `StoreFileSet.swift`, `PreMigrationBackup.swift`, `RecoveryManifest.swift`, `RecoveryRetention.swift`, `StoragePreflight.swift`, `FileProtection.swift`, `RecordDeduplicator.swift`, `UserProfileStore.swift`, `ContainerLoadState.swift`, `StartupError.swift`, `StartupDiagnostics*.swift`.
- `Schemas/`: `SchemaV1.swift` … `SchemaV5.swift`. `MigrationPlan.swift` lists them. Shipped versions are frozen.

**`drinkpulse/Domain/DataTransfer/`:**
- Purpose: Backup export and import.
- Contains: `BackupExport.swift`, `BackupDocument.swift`, `DataImporter.swift`, `DrinkControlImporter.swift`, record types (`*Record.swift`), `ImportError.swift`, `ImportResult.swift`.

**`drinkpulse/Features/Shell/`:**
- Purpose: Root container, tabs, onboarding cover, startup, notification routing.
- Key files: `RootShellView.swift`, `ContainerLoader.swift`, `UIKitTabShell.swift`, `ShellTabBarController.swift`, `ShellEnvironment.swift`, `AppTab.swift`, `TabBarVisibility.swift`, `TabReselect.swift`, `TabSymbolImage.swift`, `LogFeedback.swift`, `ShellStartup.swift`, `StartupErrorView.swift`, `StartupErrorScreenModel.swift`, `SupportLinks.swift`.
- `Components/`: one file (shell subviews).

**`drinkpulse/Features/Dashboard/`:**
- Purpose: Today tab. Type names keep the `Dashboard` prefix.
- Key files: `DashboardView.swift`, `DashboardViewModel.swift`, `DashboardView+Previews.swift`.
- `Components/`: hero, tiles, limits card, week chart, alert card.

**`drinkpulse/Features/AddDrink/`:**
- Purpose: Log-a-drink flow.
- Key files: `AddDrinkView.swift`, `DrinkTypeListView.swift`, `DrinkDetailInputView.swift`, `DrinkDetailInputView+Logic.swift`, `DrinkServingOptions.swift`, `DrinkTypeGroup.swift`, `DrinkTypePreset.swift`, `DrinkTypePreset+{Fermented,Mixed,Spirit}Presets.swift`, `RecentDrinks.swift`, `AddDrinkRoute.swift`.
- `Components/`: serving and strength rows, input subviews.

**`drinkpulse/Features/History/`:**
- Purpose: Past events by day, list and calendar, edit, delete.
- Key files: `HistoryView.swift`, `HistoryViewModel.swift`, `HistoryViewModel+Pagination.swift`, `HistoryListQueryView.swift`, `HistoryCalendarQueryView.swift`, `HistorySearchFilter.swift`, `HistorySearchScope.swift`, `EditEventView.swift`, `EditEventView+Actions.swift`, `EditEventDestination.swift`, `EditEventRoute.swift`, `EventActions.swift`, `DrinkTypeSelection.swift`.
- `Header/`: UIKit-owned bar (`HistoryHostingController.swift`, `HistoryHostingController+Search.swift`, `HistoryHeader.swift`, `HistoryHeaderState.swift`).
- `Components/`: `DecoratedCalendar.swift` (UIKit), history rows and day header.

**`drinkpulse/Features/Insights/`:**
- Purpose: Trends tab.
- Key files: `InsightsView.swift`, `InsightsViewModel.swift`, `InsightsViewModel+{Charts,Formatting,HealthMetrics,TrendWindows,Announcement}.swift`, `InsightsPeriod.swift`, `InsightsTrend.swift`, `InsightsChartModels.swift`, `ChartPoint+{Future,MorphPadding}.swift`, `InsightsDataGenerator.swift`, `InsightsPeriodChangeMotion.swift`.
- `Components/`: area chart, weekday bars, period picker and navigator, health metrics card.

**`drinkpulse/Features/Settings/`:**
- Purpose: Form screen for profile, guideline, preferences, notifications, Health, privacy, data.
- Key files: `SettingsView.swift`, `DeleteAllData.swift`, `UserProfile+TouchingBinding.swift`, `AppVersionInfo.swift`.
- `Components/`: one file per section (`DataSection.swift`, `DeleteAllDataSection.swift`, `DeveloperSection.swift` under `#if DEBUG`, and others).

**`drinkpulse/Features/Onboarding/`:**
- Purpose: First-run flow.
- Key files: `OnboardingView.swift`, `OnboardingViewModel.swift`.
- `Components/`: onboarding steps (including `HealthStep`).

**`drinkpulse/Services/`:**
- Purpose: Platform capability wrappers with protocol seams (ADR-0008).
- Key files: `ReminderService.swift`, `NotificationScheduling.swift`, `WeeklySummaryService.swift`, `HealthService.swift`, `HealthWriting.swift`, `HealthKitAdapter.swift`, `HealthServiceEnvironment.swift`, `HealthWriteHooks.swift`, `HealthBulkRemoval.swift`, `NotificationActionHandler.swift`, `ProtectedDataService.swift`, `StorageCapacityService.swift`, `PasteboardService.swift`, `UITestHealthStore.swift`, `UITestNotificationCenter.swift`.

**`drinkpulse/DesignSystem/`:**
- Purpose: Shared tokens, cards, motion, formatters, risk palette.
- Key files: `Brand.swift`, `BrandCardStyle.swift`, `BrandBackground.swift`, `BrandTypography.swift`, `DPSemanticColors.swift`, `DPMotion.swift`, `WithMotion.swift`, `FirstRunReveal.swift`, `DPPercent.swift`, `RiskLevel+Tone.swift`, `RiskLevel+Status.swift`, `MetricTile.swift`, `TilePair.swift`, `LimitGaugeRow.swift`, `DPArcProgress.swift`, `NoDrinksYetView.swift`, `AppStorageKeys.swift`.

**`drinkpulse/Diagnostics/`:**
- Purpose: Dev-only instrumentation under `#if DEBUG`. Not in production paths.

**`drinkpulseTests/`:**
- Purpose: Unit tests. Mirrors app folders: `Domain/` (incl. `Domain/DataTransfer/`, `Domain/Persistence/`), `Features/<X>/`, `Services/`, `DesignSystem/`, `Diagnostics/`, `Performance/`.
- Shared fakes: `Services/Fake*.swift` (e.g. `FakeHealthStore.swift`, `FakeProtectedData.swift`), `Services/SlowNotificationCenter.swift`.
- Fixtures: `Domain/DataTransfer/Fixtures/`.

**`drinkpulseUITests/`:**
- Purpose: XCUITest end-to-end flows, one folder per feature under `Features/`: AddDrink, Dashboard, History, Insights, Onboarding, Settings, Shell.

**`docs/`:**
- Purpose: Living and history docs. `architecture.md`, `domain.md`, `DEVLOG.md` (append-only), `plans/NNNN-*` (plans, execution, retrospectives), `decisions/NNNN-*.md` (ADRs 0001–0016), `superpowers/`.

**`.planning/`:**
- Purpose: GSD planning state: `PROJECT.md`, `ROADMAP.md`, `REQUIREMENTS.md`, `phases/`, `milestones/`, `codebase/` (this map), `research/`, `todos/`.

## Key File Locations

**Entry Points:**
- `drinkpulse/drinkpulseApp.swift`: `@main`, startup gate.
- `drinkpulse/Features/Shell/RootShellView.swift`: tab shell.

**Configuration and constants:**
- `drinkpulse/DesignSystem/AppStorageKeys.swift`: `@AppStorage` key names.
- `drinkpulse/Domain/Persistence/MigrationPlan.swift`: schema list.
- `drinkpulse/Domain/Persistence/StoreBootstrap.swift`: production store configuration.

**Core Logic:**
- `drinkpulse/Domain/AlcoholUnit.swift`, `drinkpulse/Domain/ConsumptionEvent.swift`, `drinkpulse/Domain/GuidelineChoice+Limits.swift`, `drinkpulse/Domain/RiskLevel.swift`.

**Testing:**
- `drinkpulseTests/Domain/`, `drinkpulseTests/Services/`, `drinkpulseUITests/Features/`.

## Naming Conventions

**Files:**
- Type-per-file, named after the type: `DashboardViewModel.swift`, `HealthService.swift`.
- Extensions split by concern with `Type+Concern.swift`: `ConsumptionEvent+Detached.swift`, `InsightsViewModel+Charts.swift`, `DrinkDetailInputView+Logic.swift`, `ChartPoint+MorphPadding.swift`.
- Schema snapshots: `SchemaVN.swift`.
- Previews: `*+Previews.swift` when longer than about 30 lines, otherwise inline.
- Tests: `<Subject>Tests.swift`; UI tests: `<Area>UITests.swift`.

**Directories:**
- Feature folders use PascalCase nouns: `AddDrink`, `History`, `Insights`.
- `Components/` for feature-local subviews; `Header/` for the UIKit History bar.

**Types and identifiers:**
- Dashboard types keep the `Dashboard*` prefix though the tab is "Today".
- View models: `<Feature>ViewModel`. Services: `<Capability>Service` with `<Capability>Scheduling` or `<Capability>Writing` protocols.
- Accessibility identifiers are dotted lowercase: `addDrink.button`, `drinkForm.confirm`, `empty.logADrink`.
- AppStorage keys are prefixed `dp_`: `dp_onboarding_done`.

## Where to Add New Code

**New screen or feature:**
- Implementation: `drinkpulse/Features/<Feature>/<Feature>View.swift` and `<Feature>ViewModel.swift`; subviews in `drinkpulse/Features/<Feature>/Components/`.
- Tests: `drinkpulseTests/Features/<Feature>/<Feature>ViewModelTests.swift`.
- UI tests (mandatory for user-facing work): `drinkpulseUITests/Features/<Feature>/<Feature>UITests.swift`.
- Navigation context must be decided first (AGENTS.md "What to ask before assuming").

**New domain rule or calculation:**
- Implementation: `drinkpulse/Domain/<Concept>.swift` (pure Swift, no UI imports).
- Tests: `drinkpulseTests/Domain/<Concept>Tests.swift` (100% coverage target).

**New SwiftData field or model:**
- Add a new `SchemaVN+1` and a `MigrationStage` in `drinkpulse/Domain/Persistence/MigrationPlan.swift`. Do not amend `SchemaV5.swift` once shipped (ADR-0009). Keep CloudKit-safe shape (ADR-0010).

**New platform capability:**
- Protocol plus adapter plus service in `drinkpulse/Services/<Capability>Service.swift`, fake in `drinkpulseTests/Services/Fake<Capability>.swift`, tests in `drinkpulseTests/Services/`.

**New shared UI component:**
- `drinkpulse/DesignSystem/<Component>.swift`; used by two or more features. Otherwise keep it in the feature's `Components/`.

**New tab-content environment value:**
- Add an `@Entry` and inject it in `drinkpulse/Features/Shell/ShellEnvironment.swift`.

**Utilities / shared helpers:**
- Domain helpers: `drinkpulse/Domain/Calendar+Days.swift` pattern. UI formatting: `drinkpulse/DesignSystem/DPPercent.swift` pattern.

## Special Directories

**`drinkpulse/AppIcon.icon/`:**
- Purpose: App icon source bundle.
- Generated: No. Committed: Yes.

**`drinkpulse/Assets.xcassets/`:**
- Purpose: Colour sets (`AccentColor`, `DeniedText`, `RiskLow/Moderate/High`) and images. Appearance-dependent colours belong here, not in code.
- Generated: No. Committed: Yes.

**`drinkpulse/Preview Content/`:**
- Purpose: Xcode preview assets. Excluded from the 300-line check.

**`build/` (derived data, `-derivedDataPath build/`):**
- Purpose: Build and test output including `.xcresult` bundles.
- Generated: Yes. Committed: No.

**`.claude/worktrees/`:**
- Purpose: Agent git worktrees. Build inside each worktree with `xcodebuild`.
- Generated: Yes. Committed: No.

**Structure notes for maintainers:**
- `docs/architecture.md` lists the Services members but omits `ProtectedDataService`, `StorageCapacityService`, `PasteboardService`, `WeeklySummaryService`, and `UITestNotificationCenter`; it also does not describe the store-open code under `Domain/Persistence/`. Update the living doc when these change (AGENTS.md living-docs rule).

---

*Structure analysis: 2026-12-13*
