---
last_mapped_commit: e8c676a0e51bc7398fe339dec5c2a73cb865fe92
last_mapped_at: 2026-12-22
---
# Codebase Structure

**Analysis Date:** 2026-12-22

## Directory Layout

```
drinkpulse/                         # repo root
├── drinkpulse/                     # app target (file-system synchronized group)
│   ├── drinkpulseApp.swift         # @main
│   ├── UITestSeed*.swift           # UI-test hooks and fixtures
│   ├── Domain/                     # models, calculations, pure types
│   │   ├── DrinkStatistics/        # figures for Your Drinks
│   │   ├── DataTransfer/           # JSON backup, DrinkControl CSV import
│   │   └── Persistence/            # store open, recovery, dedup, migration
│   │       └── Schemas/            # SchemaV1...SchemaV5
│   ├── Features/
│   │   ├── Shell/                  # tabs, launch gate, error screen
│   │   │   └── Components/         # shared toolbar items
│   │   ├── Dashboard/              # Today tab
│   │   │   └── Components/
│   │   ├── Insights/               # Insights tab
│   │   │   ├── Components/
│   │   │   └── YourDrinks/
│   │   ├── History/                # History tab and Edit Drink
│   │   │   ├── Components/
│   │   │   └── Header/             # UIKit-owned bar, search, push/pop
│   │   ├── AddDrink/               # log-a-drink sheet
│   │   │   └── Components/
│   │   ├── Settings/
│   │   │   └── Components/
│   │   └── Onboarding/
│   │       └── Components/
│   ├── Services/                   # framework wrappers behind protocols
│   ├── DesignSystem/               # tokens, shared views, modifiers
│   ├── Diagnostics/                # Debug instrumentation
│   ├── Assets.xcassets             # colour sets and assets
│   ├── AppIcon.icon                # app icon
│   ├── Localizable.xcstrings       # all strings (en)
│   ├── Info.plist
│   ├── PrivacyInfo.xcprivacy
│   └── drinkpulse.entitlements     # HealthKit only
├── drinkpulseTests/                # unit tests, mirrors the app tree
├── drinkpulseUITests/Features/     # UI tests per feature
├── drinkpulse.xcodeproj/           # shared scheme `drinkpulse`
├── docs/                           # architecture, domain, ADRs, plans, DEVLOG
├── .planning/                      # GSD project, roadmap, codebase maps
├── build/                          # derived data (ignored)
└── graphify-out/                   # generated graph (ignored)
```

## Directory Purposes

**`drinkpulse/Domain/`:**
- Contains: `@Model` classes, enums with `+Aspect` extensions, calculators
- Key files: `ConsumptionEvent.swift`, `UserProfile.swift`, `DrinkTemplate.swift`, `AlcoholUnit.swift`, `GuidelineChoice+Limits.swift`, `RiskLevel.swift`, `AlcoholFreeDayRule.swift`, `LowAlcoholChoice.swift`, `AlcoholStrength.swift`, `SearchTextMatcher.swift`, `WeeklySummaryCalculator.swift`, `Calendar+Days.swift`, `UnitSystem+Volume.swift`

**`drinkpulse/Domain/DrinkStatistics/`:**
- Contains: one `nonisolated` value type per figure
- Key files: `LoggedDrink.swift` (input snapshot), `DrinkRanking.swift`, `DrinkTypeSplit.swift`, `DrinkTypesByMonth.swift`, `DrinkingHabits.swift`, `WeekendShare.swift`, `ConsumptionChange.swift`, `AlcoholFreeTime.swift`, `AlcoholFreeDrinks.swift`, `MonthExtremes.swift`, `WalkEquivalent.swift`, `GlassContents.swift`

**`drinkpulse/Domain/Persistence/`:**
- Key files: `StoreBootstrap.swift`, `StoreOpenCoordinator.swift` (+`Preflight`, +`Failure`), `StoreOpenEnvironment.swift`, `PreMigrationBackup.swift`, `StoreRollback.swift`, `StoreDiagnosis.swift`, `StoreProbe.swift`, `StoreState.swift`, `StoreStateFile.swift`, `MigrationPlan.swift`, `RecordDeduplicator.swift`, `UserProfileStore.swift`, `StartupError.swift`, `StartupDiagnostics.swift`

**`drinkpulse/Domain/DataTransfer/`:**
- Key files: `ExportBundle.swift`, `ExportRecord.swift`, `ProfileRecord.swift`, `TemplateRecord.swift`, `BackupExport.swift`, `BackupDocument.swift`, `DataImporter.swift`, `DrinkControlImporter.swift`

**`drinkpulse/Features/Shell/`:**
- Key files: `RootShellView.swift`, `UIKitTabShell.swift`, `ShellTabBarController.swift`, `TabBarVisibility.swift`, `TabReselect.swift`, `TabReselectScroller.swift`, `TabSymbolImage.swift`, `ShellEnvironment.swift`, `ContainerLoader.swift`, `StartupErrorView.swift`, `StartupErrorScreenModel.swift`, `LogFeedback.swift`, `AddDrinkAction.swift`, `DrinkLoggedAction.swift`
- `Components/`: `AddDrinkToolbarItem.swift`, `TodayToolbarItem.swift`

**`drinkpulse/Features/AddDrink/`:**
- Key files: `AddDrinkView.swift`, `DrinkTypeListView.swift`, `DrinkDetailInputView.swift` (+`Logic`), `AddDrinkDraft.swift`, `AddDrinkRoute.swift`, `DrinkFormValues.swift`, `DrinkTypePreset.swift` (+`FermentedPresets`, +`SpiritPresets`, +`MixedPresets`), `DrinkServingOptions.swift`, `RecentDrinks.swift`, `HistoryDrinkMatches.swift`, `LowAlcoholToggle.swift`
- `Components/`: `DrinkServingSection.swift`, `DrinkTypeSections.swift`, `HistoryMatchesSection.swift`, `ServingOptionRow.swift`, `ServingOptionList.swift`, `LowAlcoholRow.swift`, `PureAlcoholRow.swift`

**`drinkpulse/Features/History/`:**
- Key files: `HistoryView.swift`, `HistoryViewModel.swift` (+`Pagination`), `HistoryListQueryView.swift`, `HistoryCalendarQueryView.swift`, `HistoryCalendarList.swift`, `HistorySearchResultsQueryView.swift`, `HistorySearchFilter.swift`, `EditEventView.swift` (+`Actions`), `EditEventDestination.swift`, `EditDrinkServing.swift`, `UnsavedEditGuard.swift`, `EventActions.swift`
- `Components/`: rows (`HistoryEventRow.swift`, `EventRow.swift`, `HistoryRowActions.swift`, `HistoryDayHeader.swift`), `DecoratedCalendar.swift`, form sections shared with Add Drink (`CustomNameSuggestionSection.swift`, `EditNotesSection.swift`, `PriceCurrencySection.swift`)
- `Header/`: `HistoryHeader.swift`, `HistoryHostingController.swift` (+`Search`), `HistoryHeaderState.swift`, `HistoryNavigation.swift`, `HistoryPages.swift`, `HistorySearchResultsPage.swift`, `HistoryAccessibilityID.swift`

**`drinkpulse/Features/Insights/`:**
- Key files: `InsightsView.swift`, `InsightsViewModel.swift` (+`Charts`, +`Formatting`, +`HealthMetrics`, +`TrendWindows`, +`Announcement`), `InsightsPeriod.swift`, `InsightsTrend.swift`, `InsightsChartModels.swift`
- `YourDrinks/`: `YourDrinksReport.swift`, `InsightsViewModel+YourDrinks.swift` (+`Text`, +`Comparison`), `YourDrinksCard.swift`, `YourDrinksView.swift`, section views (`WhatYouDrinkSection.swift`, `HowYouDrinkSection.swift`, `HowItsGoingSection.swift`, `FunFactsSection.swift`), charts (`TypesByMonthChart.swift`, `ChangeByTypeChart.swift`, `DrinksPerDayChart.swift`), `YourDrinksParts.swift`, `GlassView.swift`

**`drinkpulse/Features/Settings/`:**
- Key files: `SettingsView.swift`, `DeleteAllData.swift`, `AppVersionInfo.swift`; one `Components/*Section.swift` per Form section

**`drinkpulse/DesignSystem/`:**
- Style: `Brand.swift`, `BrandBackground.swift`, `BrandCardStyle.swift`, `BrandTypography.swift`, `DPSemanticColors.swift`
- Components: `NavigationCard.swift`, `MetricTile.swift`, `TilePair.swift`, `LimitGaugeRow.swift`, `DPArcProgress.swift`, `NoDrinksYetView.swift`
- Behaviour: `DPMotion.swift`, `WithMotion.swift`, `FirstRunReveal.swift`, `DPAdaptiveStack.swift`, `KeyboardDismissButton.swift`
- Shared values: `AppStorageKeys.swift`, `DPPercent.swift`, `RiskLevel+Tone.swift`, `RiskLevel+Status.swift`

**`drinkpulse/Services/`:**
- Health: `HealthService.swift`, `HealthWriting.swift`, `HealthKitAdapter.swift`, `HealthWriteHooks.swift`, `HealthBulkRemoval.swift`, `HealthServiceEnvironment.swift`
- Notifications: `ReminderService.swift`, `WeeklySummaryService.swift`, `NotificationScheduling.swift`, `NotificationActionHandler.swift`
- System: `ProtectedDataService.swift`, `StorageCapacityService.swift`, `PasteboardService.swift`
- Test stubs: `UITestHealthStore.swift`, `UITestNotificationCenter.swift`

## Key File Locations

**Entry Points:**
- `drinkpulse/drinkpulseApp.swift`: app scene
- `drinkpulse/Features/Shell/RootShellView.swift`: main UI root

**Configuration:**
- `drinkpulse.xcodeproj/project.pbxproj`: build settings (change through Xcode tooling)
- `drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme`: shared scheme
- `drinkpulse/Info.plist`, `drinkpulse/drinkpulse.entitlements`, `drinkpulse/PrivacyInfo.xcprivacy`
- `drinkpulse/DesignSystem/AppStorageKeys.swift`: every `UserDefaults` key

**Core Logic:**
- `drinkpulse/Domain/`: calculations and rules
- `drinkpulse/Features/*/…ViewModel*.swift`: screen aggregates

**Testing:**
- `drinkpulseTests/Domain/`, `drinkpulseTests/Features/`, `drinkpulseTests/Services/`, `drinkpulseTests/DesignSystem/`, `drinkpulseTests/Diagnostics/`, `drinkpulseTests/Performance/`
- `drinkpulseTests/Domain/Persistence/`: migration, golden schema and store-failure fixtures
- `drinkpulseTests/Services/Fake*.swift`: service fakes
- `drinkpulseUITests/Features/Shell/UITestLaunch.swift`: launch helper; audit helpers are beside it

## Naming Conventions

**Files:**
- One type per file, named after it: `DrinkRanking.swift`
- Extensions: `Type+Aspect.swift`: `InsightsViewModel+Charts.swift`
- Views: `*View`, `*Section`, `*Card`, `*Row`, `*Step`, `*Chart`
- Query-owning views: `*QueryView`
- Models and logic: `*ViewModel`, `*Calculator`, `*Filter`, `*Service`, `*Store`
- Previews: inline, or `Type+Previews.swift` when long
- Tests: `TypeTests.swift`, split as `TypeTests+Aspect.swift`; UI tests `*UITests.swift`

**Prefixes:**
- `Brand*` and `DP*` for design system types
- `dp_` for defaults keys and launch arguments; `dp.` for notification identifiers
- "Dashboard" is the code name of the Today tab; "Event" is the code name of a logged drink (`EditEventView` is Edit Drink)

**Directories:**
- PascalCase; one folder per feature; `Components/` for feature-local subviews

## Where to Add New Code

**New Feature:**
- Primary code: `drinkpulse/Features/<Name>/` with `<Name>View.swift`, optional `<Name>ViewModel.swift`, `Components/`
- Tests: `drinkpulseTests/Features/<Name>/` and `drinkpulseUITests/Features/<Name>/`

**New screen in an existing tab:**
- Today, Insights, Settings: push with `NavigationLink` (cards use `NavigationCard`)
- History: add a case to `HistoryDestination` and handle it in `HistoryHostingController.push`

**New calculation or rule:**
- `drinkpulse/Domain/`; test in `drinkpulseTests/Domain/` (100% coverage)

**New Your Drinks figure:**
- Value type in `Domain/DrinkStatistics/`, property in `YourDrinksReport.swift`, wording in `InsightsViewModel+YourDrinksText.swift`, view in the matching section file

**New drink type or serving:**
- `Domain/DrinkCategory.swift`, `Domain/DrinkTypeGroup.swift`, `Features/AddDrink/DrinkTypePreset+*Presets.swift`, `DrinkTypeGroup+Presets.swift`

**New form field on a drink:**
- `DrinkFormValues.swift`, `AddDrinkDraft.swift`, `DrinkDetailInputView.swift`, `History/EditEventView.swift`, `History/DrinkFormValues+Event.swift`; a model change also needs a schema version and `DataTransfer/ExportRecord.swift`

**New platform capability:**
- Protocol and adapter in `drinkpulse/Services/`; fake in `drinkpulseTests/Services/`

**New shared view or token:**
- `drinkpulse/DesignSystem/`

**New environment value read by tabs:**
- `@Entry` next to its type, then `Features/Shell/ShellEnvironment.swift`

**Schema change:**
- Freeze the current shape as a snapshot, add `Domain/Persistence/Schemas/SchemaV6.swift`, add a stage in `MigrationPlan.swift`, extend the golden and property-coverage tests

## Special Directories

**`drinkpulse/`, `drinkpulseTests/`, `drinkpulseUITests/`:**
- Purpose: synchronized root groups; a new file joins its target with no project edit
- Generated: No
- Committed: Yes

**`build/`:**
- Purpose: derived data
- Generated: Yes
- Committed: No

**`graphify-out/`:**
- Purpose: generated knowledge graph
- Generated: Yes
- Committed: No

**Repo-root data files (`drinkcontrol.csv`, `drinkpulse-backup-*.json`):**
- Purpose: personal health data; never read, quote or commit
- Generated: No
- Committed: No

---

*Structure analysis: 2026-12-22*
