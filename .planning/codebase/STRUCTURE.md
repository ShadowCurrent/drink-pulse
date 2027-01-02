---
last_mapped_commit: a0527f75b958c60e50f06b7512ea32a703991bc7
last_mapped_at: 2026-12-25
---
# Codebase Structure

**Analysis Date:** 2026-12-25

## Directory Layout

```
drinkpulse/                          # repository root
├── drinkpulse/                      # app target
│   ├── drinkpulseApp.swift          # @main
│   ├── UITestSeed*.swift            # UI-test hooks (Debug only, stub in Release)
│   ├── Domain/                      # models, calculations, shared rules
│   │   ├── DataTransfer/            # export, import, restore values and merge
│   │   ├── DrinkStatistics/         # figures of the Your Drinks screen
│   │   ├── Widget/                  # summary of Today, reader and count of Drinks by Day, link (also in the widget target)
│   │   └── Persistence/             # store open, backup, rollback, diagnosis
│   │       ├── Move/                # move into the App Group, receipt, end of the old store
│   │       ├── Recovery/            # listing and reading recovered copies
│   │       ├── Shared/              # place, lock, marker, schema name (also in the widget target)
│   │       └── Schemas/             # SchemaV1 to SchemaV7
│   ├── Features/
│   │   ├── Shell/                   # tabs, container loader, startup error screen
│   │   ├── Dashboard/               # Today tab
│   │   ├── Insights/                # trends tab; YourDrinks/ statistics screen
│   │   ├── History/                 # list, calendar, search, edit; Header/ in UIKit
│   │   ├── AddDrink/                # two-step sheet
│   │   ├── Templates/               # drink templates: values, actions, form sheet
│   │   ├── Onboarding/              # first run
│   │   ├── ProfileSetup/            # prompt and sheet when no profile exists
│   │   ├── Recovery/                # screens and model of recovered copies
│   │   └── Settings/                # form sections, Delete Data; DrinkList/ screen
│   ├── Services/                    # system capabilities behind protocols
│   ├── DesignSystem/                # tokens, shared views, modifiers
│   ├── Diagnostics/                 # view-load timing
│   ├── Assets.xcassets, AppIcon.icon
│   ├── Localizable.xcstrings        # string catalog
│   ├── Info.plist, PrivacyInfo.xcprivacy, drinkpulse.entitlements
├── DrinkPulseWidgets/               # widget extension: providers, intent, views, own entitlements
├── drinkpulseTests/                 # unit tests, mirror the app tree
├── drinkpulseUITests/               # UI tests by feature
├── drinkpulse.xcodeproj/            # one project, shared scheme `drinkpulse`
├── docs/                            # architecture, domain rules, ADRs, plans, DEVLOG
├── .planning/                       # GSD roadmap, phases, this codebase map
├── .claude/                         # agent context and settings
├── AGENTS.md                        # project rules (imported by CLAUDE.md)
└── README.md
```

## Directory Purposes

**`drinkpulse/Domain/`:**
- Purpose: SwiftData models and rules without UI
- Contains: `@Model` classes, enums, value types, `Type+Topic.swift` extensions
- Key files: `ConsumptionEvent.swift`, `ConsumptionEvent+Day.swift`, `Calendar+Days.swift`, `UserProfile.swift`, `UserProfile+DrinkList.swift`, `TemplateLayout.swift`, `DrinkTemplate.swift`, `DrinkIdentity.swift`, `AlcoholUnit.swift`, `AlcoholDisplay.swift`, `GuidelineChoice+Limits.swift`, `RiskLevel.swift`

**`drinkpulse/Domain/Persistence/`:**
- Purpose: open the store safely and keep the data when that fails
- Key files: `StoreBootstrap.swift`, `StoreOpenPipeline.swift`, `StoreOpenCoordinator.swift` with `+Preflight`, `+Access`, `+Failure` and `+Killed`, `StoreOpenEnvironment.swift`, `StoreState.swift`, `StoreStateFile.swift`, `MigrationPlan.swift`, `PreMigrationBackup.swift`, `StoreRollback.swift`, `StoreDiagnosis.swift`, `StartupError.swift`, `RecoveryRetention.swift`, `RecordDeduplicator.swift`

**`drinkpulse/Domain/Persistence/Recovery/`:**
- Purpose: list and read recovered copies without touching the originals
- Key files: `RecoveredCopyCatalog.swift`, `RecoveredCopyLoader.swift`, `RecoveredCopyReader.swift`, `RecoveredReadMarker.swift`, `RecoveredScratch.swift`

**`drinkpulse/Domain/DataTransfer/`:**
- Purpose: plain records, JSON and CSV import, export, restore
- Key files: `ExportBundle.swift`, `ExportRecord.swift`, `TemplateRecord.swift`, `ProfileRecord.swift`, `DataImporter.swift`, `DrinkControlImporter.swift`, `BackupExport.swift`, `RecoveredRecords.swift`, `CurrentData.swift`, `MergePlan.swift`, `RestoreMerge.swift`, `ImportValidation.swift`

**`drinkpulse/Features/Shell/`:**
- Purpose: everything around the tabs
- Key files: `ContainerLoader.swift`, `RootShellView.swift`, `ShellEnvironment.swift`, `ShellStartup.swift`, `UIKitTabShell.swift`, `ShellTabBarController.swift`, `StartupErrorView.swift`, `StartupErrorScreenModel.swift`

**`drinkpulse/Features/Recovery/`:**
- Purpose: show, restore, export, dismiss and delete a recovered copy
- Key files: `RecoveredDataModel.swift` with `+Actions`, `+Files`, `+Health`, `+Live` and `+Environment`, `RecoveredDataView.swift`, `RecoveredDataListView.swift`, `RecoveredDataCard.swift`, `RecoveredDataRoute.swift`, `RecoveredCopyState.swift`, `RecoveredPreview.swift`, `RecoveredDataText.swift`

**`drinkpulse/Features/ProfileSetup/`:**
- Purpose: create a profile when drinks exist without one
- Key files: `ProfilePromptCard.swift`, `ProfileSetupSheet.swift`, `ProfileSetupViewModel.swift`, `Components/ProfileSetupChoices.swift`

**`drinkpulse/Features/History/`:**
- Purpose: past drinks as list and calendar, search, Edit Drink
- Key files: `HistoryView.swift`, `HistoryViewModel.swift`, `HistoryListQueryView.swift`, `HistoryCalendarQueryView.swift`, `EditEventView.swift`, `EditEventView+Template.swift`, `EventActions.swift`, `Components/HistoryRowActions.swift`, `Header/HistoryHostingController.swift`, `Components/DecoratedCalendar.swift`

**`drinkpulse/Features/AddDrink/`:**
- Purpose: log a drink; also holds form parts and presets used by Edit Drink
- Key files: `AddDrinkView.swift`, `DrinkTypeListView.swift`, `DrinkListContent.swift`, `DrinkListSettings.swift`, `DrinkDetailInputView.swift`, `DrinkFormSource.swift`, `DrinkFormValues.swift`, `DrinkFormSave.swift`, `AddDrinkDraft.swift`, `DrinkTypePreset.swift`, `Components/SaveAsTemplateSection.swift`

**`drinkpulse/Features/Templates/`:**
- Purpose: everything about drink templates that Add Drink, History and Settings share
- Key files: `TemplateValues.swift`, `TemplateContent.swift`, `TemplateActions.swift`, `TemplateFormSheet.swift`, `TemplateFormStart.swift`, `TemplateFormValues.swift`, `TemplateFormViewModel.swift`, `TemplateIconPicker.swift`, `TemplateText.swift`

**`drinkpulse/Features/Insights/`:**
- Purpose: charts and statistics
- Key files: `InsightsView.swift`, `InsightsViewModel.swift` and its extensions, `InsightsPeriod.swift`, `YourDrinks/YourDrinksView.swift`, `YourDrinks/YourDrinksReport.swift`

**`drinkpulse/Features/Settings/`:**
- Purpose: one `Form`, one file per section in `Components/`; `DrinkList/` holds the pushed Drink List screen and its row in the form
- Key files: `SettingsView.swift`, `DrinkList/DrinkListView.swift`, `DeleteAllData.swift`, `Components/DataSection.swift`, `Components/RecoveredDataSection.swift`

**`drinkpulse/Services/`:**
- Purpose: adapters for HealthKit, notifications, protected data, disk space, pasteboard, background time, widget reloads
- Key files: `HealthService.swift`, `HealthWriting.swift`, `HealthWriteHooks.swift`, `ReminderService.swift`, `WeeklySummaryService.swift`, `NotificationActionHandler.swift`, `BackgroundTaskService.swift`, `WidgetSummaryService.swift`, `StoreWidgetReloadService.swift`

**`drinkpulseTests/`:**
- Purpose: unit tests in the same tree as the app
- Contains: test files, helpers and fakes next to the tests that use them
- Key files: `TestZone.swift`, `Domain/Persistence/StoreOpenHarness.swift`, `Domain/Persistence/MigrationFixtures.swift`, `Features/Recovery/RecoveredDataHarness.swift`, `Services/FakeHealthStore.swift`

**`drinkpulseUITests/`:**
- Purpose: real user flows and accessibility audits
- Contains: one folder per feature under `Features/`; shared helpers in `Features/Shell/`
- Key files: `Features/Shell/UITestLaunch.swift`, `Features/Shell/UITestCalendar.swift`, `Features/Recovery/RecoveryUITestCase.swift`

**`docs/`:**
- Purpose: living docs, decisions and plans
- Key files: `docs/architecture.md`, `docs/domain.md`, `docs/DEVLOG.md`, `docs/decisions/` (ADR 0001 to 0023), `docs/plans/INDEX.md`

## Key File Locations

**Entry Points:**
- `drinkpulse/drinkpulseApp.swift`: process start and load gate
- `drinkpulse/Features/Shell/RootShellView.swift`: root of the UI
- `drinkpulse/Services/NotificationActionHandler.swift`: notification taps

**Configuration:**
- `drinkpulse.xcodeproj/project.pbxproj`: targets and build settings
- `drinkpulse/Info.plist`, `drinkpulse/drinkpulse.entitlements` (HealthKit, App Group), `DrinkPulseWidgets/DrinkPulseWidgets.entitlements` (App Group, Data Protection), `drinkpulse/PrivacyInfo.xcprivacy`
- `drinkpulse/DesignSystem/AppStorageKeys.swift`: all `UserDefaults` keys of the app settings
- `.mcp.json`, `.claude/settings.json`: agent tools

**Core Logic:**
- `drinkpulse/Domain/ConsumptionEvent.swift`: drink and mass formula
- `drinkpulse/Domain/ConsumptionEvent+Day.swift`, `drinkpulse/Domain/Calendar+Days.swift`: day of a drink
- `drinkpulse/Domain/GuidelineChoice+Limits.swift`: limits
- `drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift`: store open
- `drinkpulse/Domain/DataTransfer/MergePlan.swift`: restore rule

**Testing:**
- `drinkpulseTests/`: unit tests
- `drinkpulseUITests/Features/`: UI tests
- `drinkpulseTests/Domain/DataTransfer/Fixtures/`: sanitized JSON backups
- `drinkpulse/UITestSeed+*.swift`: launch arguments and datasets for UI tests

## Naming Conventions

**Files:**
- One main type per file, named after it: `MergePlan.swift`
- Extensions by topic: `InsightsViewModel+Charts.swift`, `RecoveredDataModel+Health.swift`
- Long previews: `DashboardView+Previews.swift`
- Screens end in `View`, view models in `ViewModel`, settings sections in `Section`, cards in `Card`
- The Today tab keeps the type prefix `Dashboard`
- Unit tests: `<Type>Tests.swift`, split as `<Type>Tests+<Topic>.swift`; UI tests: `<Area>UITests.swift`
- Fakes: `Fake<Capability>.swift`
- Schemas: `SchemaV<N>.swift`; migration tests: `MigrationV<N>ToV<N+1>Tests.swift`

**Directories:**
- UpperCamelCase by feature or concern: `ProfileSetup/`, `DataTransfer/`
- `Components/` for subviews of one feature
- Plans: `docs/plans/NNNN-kebab-title/`; ADRs: `docs/decisions/NNNN-kebab-title.md`

## Where to Add New Code

**New Feature:**
- Primary code: `drinkpulse/Features/<Name>/` with `<Name>View.swift`, `<Name>ViewModel.swift` if it has logic, and `Components/`
- Tests: `drinkpulseTests/Features/<Name>/` and `drinkpulseUITests/Features/<Name>/`
- New tab: `drinkpulse/Features/Shell/AppTab.swift` and `RootShellView.swift`

**New Component/Module:**
- Used by one feature: `drinkpulse/Features/<Name>/Components/`
- Used by several features: `drinkpulse/DesignSystem/`
- New Settings section: `drinkpulse/Features/Settings/Components/`, then add it to `SettingsView.swift`

**New calculation or rule:**
- Implementation: `drinkpulse/Domain/`; statistics in `drinkpulse/Domain/DrinkStatistics/`
- Tests: the same path under `drinkpulseTests/Domain/`
- Calculation changes need the owner's approval (`AGENTS.md`)

**New stored property or model change:**
- Freeze the live shape in `drinkpulse/Domain/Persistence/Schemas/SchemaV7.swift`, add `SchemaV8.swift`, extend `MigrationPlan.swift`
- Update `ExportRecord`, `TemplateRecord` or `ProfileRecord`, plus `DataImporter` and `RestoreMerge`, so backups keep the value
- Tests: `drinkpulseTests/Domain/Persistence/` (migration, property coverage, golden schema table) and `drinkpulseTests/Domain/DataTransfer/`

**New system capability:**
- Protocol and adapter: `drinkpulse/Services/`
- Fake and tests: `drinkpulseTests/Services/`

**New action or value for tab content:**
- `@Entry` next to its type, and add it to `drinkpulse/Features/Shell/ShellEnvironment.swift`

**New UI-test dataset or launch flag:**
- `drinkpulse/UITestSeed+<Topic>.swift`, with a matching stub for Release where production code calls it

**Utilities:**
- Shared helpers without UI: `drinkpulse/Domain/`
- Shared view helpers: `drinkpulse/DesignSystem/`

All four targets are file-system-synchronized: a new file in the right folder needs no edit of `project.pbxproj`. Only a file that the widget needs too goes into the exception set of `DrinkPulseWidgetsExtension`. Keep Swift files at or under 300 lines.

## Special Directories

**`build/`:**
- Purpose: local derived data
- Generated: Yes
- Committed: No

**`graphify-out/`:**
- Purpose: generated knowledge graph
- Generated: Yes
- Committed: No

**`.gsd/`:**
- Purpose: local GSD runtime state
- Generated: Yes
- Committed: No

**`.planning/`:**
- Purpose: roadmap, phases, milestones, codebase map
- Generated: Partly, by GSD commands
- Committed: Yes, except files listed in `.gitignore` (for example `.planning/config.json`)

**Personal data files in the root:**
- Purpose: `drinkcontrol.csv` and `drinkpulse-backup-*.json` hold a real consumption history. Never read, quote or commit them; use the sanitized fixtures.
- Generated: Yes, by exports
- Committed: No (`.gitignore`)

**On the device, in Application Support (not in the repository):**
- `RecoveredStores/`: recovered copies and evidence of failed migrations
- `PreMigrationBackups/`: normally one verified backup from before a migration
- `store-move.json`: the receipt of the move into the App Group; the old `default.store` until it is removed
- The store itself is in the App Group (`INTEGRATIONS.md`, "App Group")

---

*Structure analysis: 2026-12-25*
