# Architecture

## Overview

DrinkPulse is a SwiftUI + SwiftData iOS app with an iOS 27.0 minimum deployment
for the app and both test targets. All logic runs on-device with no custom
backend. CloudKit sync through SwiftData is planned, not enabled (see
[Sync](#sync)). For the selected Xcode
27/Swift 6.4 evidence environment and exact build/test commands, see
[Phase 08 baseline evidence](../.planning/phases/08-ios-27-baseline-api-inventory/08-BASELINE.md).

## Folder layout

```
drinkpulse/
├── Domain/                   # SwiftData models + pure-Swift domain types; Persistence/ = store open, move, recovery; Widget/ = what the widgets show and count; Calendar+Days.swift = shared day-list helper (Today, Insights); DrinkStatistics/ = figures of Your Drinks; DrinkIdentity = "the same drink"
├── Features/
│   ├── Shell/                # RootShellView, UIKitTabShell + ShellTabBarController + TabSymbolImage + TabReselect/TabReselectScroller + TabBarVisibility (UIKit tab bar, ADR-0014), ShellEnvironment, first-run onboarding cover, haptics
│   ├── Dashboard/            # Today tab (type names stay Dashboard*): hero, tiles, limits, week chart
│   ├── AddDrink/             # Two-step log-a-drink flow: the user's drink list, then the form
│   ├── Templates/            # Drink templates: values, the only writer, form sheet, icon picker (used by Add Drink, History, Settings)
│   ├── History/              # Past events grouped by day; Header/ = UIKit-owned bar, search and push/pop (ADR-0015)
│   ├── ProfileSetup/         # Prompt and short sheet for "drinks but no profile" (Today, Insights, Settings)
│   ├── Recovery/             # Recovered copies: model above the screens, one pushed screen for every state
│   ├── Insights/             # Trends tab: area chart, weekday bars, health metrics; YourDrinks/ = card and pushed statistics screen
│   └── Settings/             # Form: profile, guideline, preferences, drink list, notifications, Health, privacy, data; DrinkList/ = pushed Drink List screen
├── Services/                 # Platform-capability wrappers behind protocols (notifications, …)
├── DesignSystem/             # Tokens, shared components, modifiers
├── Diagnostics/              # Dev-only #if DEBUG instrumentation (view-load timing, …)
└── drinkpulseApp.swift       # App entry point, ModelContainer setup (always shows the shell)

DrinkPulseWidgets/            # Widget extension: providers and views of Today and Drinks by Day, the intent of Drinks by Day; no calculations
```

Each feature folder contains: `*View.swift`, `*ViewModel.swift` (when needed),
and feature-local subviews. Larger views extract sub-views into a `Components/`
subfolder (e.g. `Features/Dashboard/Components/`).

## Design system

Rules for every screen (native UI port, plan 0040; tokens added in plan 0042). Every screen
follows them: the port (steps 2–11, plans 0042–0051) is complete and on `main`.

- **System components first.** `List`, `Form`, `GroupBox`, `NavigationStack`, system toolbar
  and tab bar. Custom views only where no system component fits.
- **No Liquid Glass on content** (HIG Materials). Glass belongs to bars and controls, which the
  system draws. Cards are opaque surfaces.
- **One card style.** Cards are `GroupBox` + `BrandCardStyle` (`DesignSystem/BrandCardStyle.swift`),
  applied by `brandBackground()`. The hero and every card use `CardMetrics.cornerRadius` (24 pt,
  matches the iOS 27 inset-grouped section corner; re-check after each major iOS release) and
  `CardMetrics.padding`.
- **Frost accent** ("Ice" palette, owner decision 2026-12-24; `AccentColor` asset, `Brand.accent`; Light
  `#1F5FC4`, Dark `#76ACFF`) is only for the primary action, selection, amount charts and the title +
  chevron of a tappable card (`NavigationCard`). Never for risk.
- **White on the accent needs another blue in Dark.** `Brand.accentFill` is the `tint` of every
  prominent button, `Button(role: .confirm)` and swipe action (white label >= 4.5:1).
  `Brand.selection` is the tint of system calendars (`DatePicker` with a date, `DecoratedCalendar`),
  which use one colour under white and as text (>= 3:1, large text). White on `Brand.accent` is
  only 2.3:1 in Dark.
- **Tappable cards are `NavigationCard`** (`DesignSystem/NavigationCard.swift`, owner decision
  2026-12-21): a card that opens another screen uses it, never a hand-built `NavigationLink` +
  `GroupBox`. Title and `chevron.forward` (title size) in the accent, the whole card is the hit
  area, `CardPressStyle` darkens it with `.systemFill` while pressed (no scale or offset, so
  nothing for Reduce Motion), one accessibility element. Cards that do not navigate keep the
  plain `CardTitle` in the primary colour, so the accent title alone says "tappable". First
  user: Insights "Your drinks". It takes a destination view or a navigation value. Use the value
  form when the card can go away while its screen is open (`RecoveredDataCard`).
- **One risk palette.** `RiskLevel.tone` (`RiskLow` / `RiskModerate` / `RiskHigh` assets) for
  every risk mark, `RiskLevel.heroTone` for the same marks on the hero mesh. At least 3:1; only
  `exceeded` reaches 4.5:1 and may colour text. Never colour alone: pair it with text or a symbol.
- **Tint on every screen**, sheets too: `brandBackground()` (card screens) or
  `brandListBackground()` + `brandRowBackground()` (List / Form screens). They draw `Brand.page`
  and `Brand.surface`. Increase Contrast switches both to the system backgrounds.
- **Sheets are one step brighter in Dark** (HIG Dark Mode, "elevated" backgrounds): page `#1B1F28`
  and rows `#2B303B`, instead of `#070A10` and `#1B1F28`. The colours read `userInterfaceLevel`
  themselves, so a new sheet needs no extra code. Pinned by `BrandSheetColorsTests` and
  `AddDrinkColorsUITests`.
- **Hero** colours: `Brand.heroMesh(for:)` and `Brand.ink(for:)` (navy on the Light mesh, white on
  the Dark mesh, both >= 7:1).
- **Icons** are coloured, one colour per metric (`MetricColor`), at least 3:1 on a card and never the
  accent or a risk tone. Heavy days are a warning and use `RiskLevel.exceeded.tone`.
- **Rounded SF only on figures, large titles and card titles**: `CardTitle`,
  `brandNavigationTitle(_:)`, and `.fontDesign(.rounded)` + `.monospacedDigit()` inline on
  figures. Everything else is default SF.
- **Every custom colour has Increase Contrast variants** (HIG Color): in the asset, or through
  `Color(light:dark:elevated:lightHigh:darkHigh:)` (`DesignSystem/Color+Adaptive.swift`).
- **Appearance-dependent colours are asset colour sets** (or `@Sendable` providers). SwiftUI and
  Swift Charts resolve colours off the main actor; a `UIColor` provider closure inferred
  `@MainActor` traps there. Colour tokens that are read off-main are `nonisolated`.
- Token values are pinned by `drinkpulseTests/DesignSystem/` (`RiskToneTests`, `BrandTests`, `MetricColorTests`,
  `CardMetricsTests`, `ArcShapeTests`, `DPSemanticColorsTests`), including WCAG contrast checks in both appearances.
- **List / Form text on the tint** (plan 0043): the system grey of section headers, footers and
  picker values is about 3.2–3.4:1 on the Light Frost tint and fails the 4.5:1 audit. Headers,
  hint footers and custom picker values use `Color.dpSecondaryText` (Light 4.96:1 on the tint);
  the guideline row sets it on its `LabeledContent` value.
  Permission-denied footer messages use `Color.dpDeniedText` (asset `DeniedText`, Light #B3261E,
  Dark #FF6961), not system red (about 3:1 on the Light tint); pinned by `DPSemanticColorsTests`.
  Buttons that delete data (Delete Data…, Delete Recovered Data) use the same red through `DestructiveLabel`, which
  keeps the style of the system while the button is disabled.
- **Style modifiers go on the control, not the `Section`.** A conditional modifier
  (`if … else` body) applied to a whole `Section` made the audit report `dynamicType` on every
  picker label in it; the same modifier on each `Picker` does not.
- **Shared card components** (plan 0046, `DesignSystem/`): `MetricTile` (icon + title label,
  rounded value, optional detail, optional one-time bounce; the title keeps its full height,
  because the content below takes all free height) and `TilePair` (side by side,
  stacked at accessibility sizes); `LimitGaugeRow` (`.linearCapacity` `Gauge` tinted by
  `RiskLevel.from(pct:).tone`, title / value text above the gauge, "x over the limit" line,
  `fraction` = 0 when the limit is 0, one accessibility element "title" + "x of y unit, n
  percent", the value built from the catalog key `dashboard.overview.gauge.accessibilityValue`;
  a row passes `accessibilityTitle` when its visible title carries a glyph, as Guideline
  Comparison does for the user's guideline: visible check mark, spoken "<name>, your
  guideline"); `NoDrinksYetView` (`ContentUnavailableView` + bordered Log a Drink, identifier
  `empty.logADrink`; History and Insights); `RiskLevel+Status` (`statusTitle`, `statusSymbol`);
  `numbersCountDown` environment value (direction of `numericText`). `DPPercent`
  (`DesignSystem/DPPercent.swift`) is the one formatter for limit and trend percentages
  (an ABV uses `AlcoholStrength`; round to nearest-even,
  guarded by the shared `RiskLevel` over-limit rule for limit percentages, display only);
  `DPArcProgress`, `LimitGaugeRow`, `ThisWeekCard`, `GuidelineAlertCard` and
  `HealthMetricsCard` call it.
- **No `ViewThatFits` or lazy adaptive grids around text** (plan 0046 Task 7): the audit
  reported `dynamicType` on every text inside them (it measures the alternative that is not
  shown). Adaptive layouts branch on `dynamicTypeSize.isAccessibilitySize` instead (HStack /
  VStack, two-column `Grid` / one column).
- **Keep a text's identity and text style across sizes** (13-13): the audit changes the text size while
  it runs and can report `dynamicType` on a text that is replaced or changes style at the
  accessibility threshold. Prefer `AnyLayout` over an `if`/`else` of two stacks (`HistoryDayHeader`).
- **Charts** (plan 0046): series identity is the slot in the period (`ChartPoint.slot`,
  `Chart { ForEach(data, id: \.slot) }`), so period changes morph the marks. Swift Charts morphs
  only when the mark count is unchanged, so the Insights area chart pads its series to a constant
  slot count (Week 7 / Month 31 / Year 12, `ChartPoint+MorphPadding`) with points past the last
  one, pins the X domain to the real points' bin middles and clips the plot (padding hidden from
  VoiceOver). Insights prev / next / Today animate (`.snappy`, 0.2 s) unless the change follows
  the previous one within 0.2 s, and a Week / Month / Year switch is never animated
  (`InsightsPeriodChangeMotion`): Charts' per-frame mark interpolation hung the main thread on
  rapid taps (Time Profiler, 2026-11-26); amounts use the
  accent, limit-related marks the risk tone; the daily limit is a dashed `Color.secondary`
  `RuleMark` at the effective daily limit, captioned by `LimitRuleCaption` ("Daily limit", or
  "Daily average" when the guideline has no daily limit, e.g. UK, where the rule sits at
  weekly / 7; caption dropped at accessibility sizes; no rule when the limit is 0); axis labels in `dpSecondaryText`; `AxisMarks(values: .automatic(desiredCount:))` 3 (y) /
  2 (x) at accessibility sizes; one accessibility element per mark, Audio Graph descriptors kept.
  Future slots of the current period (after today, or after the current month) stay drawn but are
  hidden from VoiceOver and dropped from the area chart's Audio Graph descriptor
  (`ChartPoint.isFuture` / `spokenPoints`, quick 261206-k7q). Both Insights charts and both
  descriptors speak values through `vm.formattedValue`; descriptor y data and range are in display
  units (grams / divisor, exact) with a unit-aware axis title (`vm.chartValueAxisTitle`); the
  weekday `Chart` is labelled "Average per weekday".
  Insights scrubs with `chartXSelection(value:)` (selected value and date in the hero, no
  callout); the weekday chart does not scrub. A period change on Insights posts
  `AccessibilityNotification.Announcement(vm.periodAnnouncement)` (HIG Charts: changes are not
  conveyed by motion alone).
- **Today and Insights** (plan 0046) are card screens on `brandBackground()` with
  `brandNavigationTitle`; no glass on content. Today: `TodayHeroCard` (mesh, ink, `HeroGauge`,
  `HeroStatusLabel` with the cut-out palette glyph; status = today's level), tiles,
  `GuidelineLimitsCard`, `ThisWeekCard`, `GuidelineAlertCard`; subtitle `date · guideline`.
  Insights: `InsightsPeriodPicker` (menu at accessibility sizes), `InsightsPeriodNavigator`
  (bordered circle buttons, hidden in All), toolbar "Today" off the current period, hero +
  `AlcoholAreaChart`, `HealthMetricsCard`, `WeekdayBarChart`, `GuidelineComparisonCard`, and
  `NoDrinksYetView` when there are no events at all. The hero trend line is `InsightsTrend`
  (one band decision gives the symbol and the text; "No drinks in previous <period>" when the
  compared total is 0 g); `InsightsViewModel+TrendWindows` decides which days are compared
  (the shown period so far against the whole previous period; see domain.md).
- **Your Drinks** (plan 0053): `YourDrinksCard` in Insights pushes `YourDrinksView` (inline title). Both read
  `InsightsViewModel.yourDrinks`, a `YourDrinksReport`: one value with every figure, built from `LoggedDrink` snapshots
  by the types in `Domain/DrinkStatistics/`. A part that is hidden is `nil`, so the views hold no rules. The report is
  cached by event list, profile, period, offset and day (`YourDrinksCache`).
  0 % drinks have their own snapshot list (`LoggedDrink.alcoholFree`), so only `AlcoholFreeDrinks` can count them; with nothing
  else in the period the card shows just their sentence (`YourDrinksReport.showsCard`, plan 0054). Words are in
  `InsightsViewModel+YourDrinksText` and `+YourDrinksComparison`, strings in the catalog under `insights.yourDrinks.*`.
- **No profile** (15-02; rule in `docs/domain.md`, "Without a profile"): `AlcoholDisplay` (`Domain/`) is the single place
  for unit, density and label; build it from `UserProfile?` and never write `?? .standardDrinks` or `?? .who` in a feature.
  Read the profile of a `@Query` through `ifNotRemoved` (`Domain/PersistentModel+Removed.swift`): Delete Data
  removes it while every tab is alive, a view can be rendered before its query has the new result, and SwiftData
  traps at a read of the deleted object.
  View models expose limits, percentages and risk as optionals, and a view leaves out what is `nil`. `ProfilePromptCard`
  (Today, Insights) and `ProfilePromptSection` (Settings) open `ProfileSetupSheet`; `ProfileSetupViewModel` inserts the
  profile only after the user chose a sex, and rolls back and shows an alert if the save fails. The sheet reuses
  `SexChoice` and `OnboardingChoiceRow` from onboarding.
- **Settings** (plan 0043) is the reference `Form` screen: `SettingsView` owns the `@Query` and has one `Form` for both
  states: without a profile, `ProfilePromptSection` replaces the profile and guideline sections, Preferences shows only
  Appearance, and every other section stays;
  each section is a small view in `Features/Settings/Components/` returning
  `Section { } header: { } footer: { }`, with its feature state (`@AppStorage`, services,
  presentation modifiers) inside. Writes to `UserProfile` go through
  `UserProfile.touchingBinding(_:)`, which bumps `modifiedDate` only on a
  real change (LWW). The five Preferences pickers share `PreferencePicker`: the Form default
  (menu) at standard sizes, and Add / Edit Drink's `ServingOptionRow` pushing `ServingOptionList`
  (brand colours) at accessibility sizes. The guideline row is a `NavigationLink` to the app's own list
  (`GuidelineSelectionView`, like Edit Drink's type list): the list a `.navigationLink` picker
  pushes keeps the system greys and does not take the brand background. The Delete Data… row is `DeleteAllDataSection`; the question, the delete and its
  alerts are `DeleteAllDataFlow`, which `.deletesAllData()` puts on the form. An alert of the row could close unseen when the delete made the form shorter, and the app stayed covered.
  An alert asks for a `DeleteAllData.Scope` (`.drinks` keeps the profile and the onboarding flag, `.everything` does not; ADR-0020). Its logic lives in the
  feature-local `DeleteAllData` helper, called by the view with the view's context like
  `EventActions`. The order is a safety property (ADR-0018): suspend the recovery model, pause all
  writes to Apple Health (`HealthService.suspendWrites()`), save earlier changes, Health samples, then one do/catch that deletes drinks, templates and, for `.everything`, every profile per object
  and saves once (rollback on failure). Only after that save come `resetOnboarding` (the flag, `.everything` only), `didSave` (test hook) and the
  removal of the old store from before the move and the folders of interrupted moves (`OldStoreRemoval`, always first, see "Store in the App Group"), the temporary recovery folders, old `drinkpulse-backup-*.json` and `drinkpulse-recovered-*.json`
  files in the temporary folder, `RecoveredStores/` and `PreMigrationBackups/`. The reload of Drinks by Day is the last step. The live store, its state file, the lock file and the marker stay. The outcome says
  whether Health samples or copies remain; one alert names them. Then the recovery model resumes, and for `.everything`
  `\.restartOnboarding` starts onboarding first; a complete `.drinks` ends with a success alert. When the model resumes, `RootShellView` also checks the weekly summary again, so none is
  sent for deleted drinks. While the recovery model is suspended, `RootShellView` covers the app (`DeletingDataCover`) and
  notification actions wait, so nothing can be logged and the alert stays with its screen. The folders have no default values and `save` is a closure, so tests use temporary folders
  and can fail the save (audit M1, quick 261205-fjy; 15-05). Recovered copies have two places here: `RecoveredDataSection` is the first section while a copy is
  unhandled, and handled copies are quiet rows at the end of `DataSection` (see "Recovered data (Phase 15)").
- **Developer sections** (Debug builds only): `DeveloperSection` (plan 0052) and after it `StoreStatusSection` (plan 0059) end
  Settings, compiled under `#if DEBUG` with verbatim (uncatalogued) copy. `StoreStatusSection` shows the place of the store, the receipt of the move, the
  record counts of both stores, the protection classes, the marker, the last wait for the lock, a wrong class that this launch had to repair, and the count of the Drinks by Day reader. "Check on Locked iPhone" (`StoreLockedCheck`) waits 20 seconds, reads the classes of the three files and counts the drinks; on a locked iPhone it also saves a template "Locked Check (delete me)" through the context of the app and deletes it again. It sets no class and touches no drink. A template that stays after a kill is in Settings > Drink List, where the user can delete it. "Replay Onboarding" calls
  `\.replayOnboarding` (an `Equatable` `OnboardingReplayAction` in
  `Features/Shell/OnboardingReplay.swift`, injected by `RootShellView`),
  which switches to Today, resets `firstRunRevealed` and opens the onboarding cover as a
  rehearsal: `OnboardingView(persistsProfile: false)` saves no profile, `dp_onboarding_done`
  is not written, and `HealthStep(isRehearsal: true)` keeps its toggles local (no setting,
  permission or notification change); dismissing the cover replays the first-run entrance.

## MVVM

- **Views** own presentation state (`@State`) and query SwiftData via `@Query`.
  Simple mutations (insert, delete) happen directly through `@Environment(\.modelContext)`.
- **View models** are `@Observable final class` marked `@MainActor`.
  They hold business logic that doesn't fit in a view body — computed aggregates,
  risk calculations, chart data. View models receive `[ConsumptionEvent]` and
  `UserProfile?` as plain injected values; they do not own a `ModelContext`.
- **Domain models** (`@Model final class`) are SwiftData entities only.
  No UI logic or formatting lives there.

## Services layer

`Services/` holds **platform-capability wrappers** — types that mediate a
system framework (notifications, Health, file IO) that is neither domain
data, a view model, nor a view. Each capability is exposed through a narrow
**protocol**; the real framework conformance is a thin adapter, and the
service (`@MainActor final class`) takes the protocol via initializer
injection (defaulting to the real adapter) so it is unit-testable with an
injected fake — no real prompt or scheduled item in tests. Services are
**not** data access (no `ModelContext`; reads stay on `@Query` per ADR-0004).
See [ADR-0008](decisions/0008-services-layer.md). Members: `ReminderService`
(+ `NotificationScheduling`; one `ReminderService.shared` instance serves the shell and Settings. The days
are a `ReminderWeekdays` mask in `@AppStorage`, a missing or invalid mask means every day. All 7 days are one
daily request `dp.daily.log.reminder`; fewer days are one request per weekday, `dp.daily.log.reminder.<1...7>`,
because a calendar trigger takes one weekday. Every schedule and cancel clears all 8 identifiers); `HealthService` (+ `HealthWriting`,
`HKHealthStore` adapter, `UITestHealthStore` stub) for Apple Health write-back —
one shared instance is provided via `@Environment(\.healthService)` at the app
root; the gated write/update/remove hooks live in `HealthWriteHooks` (Add Drink, Edit,
Delete, and Log Again through `EventActions`, plan 0047). `removeAllSamples(of:)` is the bulk
removal used only by Delete Data: it returns the typed `HealthBulkRemoval`, ignores the Write to
Apple Health toggle, never requests authorization, and skips silently when Health is unavailable or
not determined (warns only when write is denied while events carry a Health link, or when a delete
fails; quick 261205-fjy)
([plan-0036](plans/0036-apple-health-write-back/), [ADR-0011](decisions/0011-health-write-back-and-device-local-sample-identity.md)).

- **Route seam**: `NotificationActionHandler` (the `UNUserNotificationCenterDelegate`,
  plain `Sendable`) exposes `static route(identifier:defaults:)`, which sets the
  matching pending flag for a cold launch and posts the matching tap notification
  for a warm app. The delegate's `didReceive` callback calls it, and so does the
  UI-test notification center's `deliverTap`, reached only through the
  `-dp_uitest_warm_weekly_tap` launch flag, which lets tests drive a tap without
  constructing a `UNNotificationResponse`.
- **Delegate assignment** (INT-01, Phase 10): the notification delegate is
  assigned synchronously in `drinkpulseApp.init()` on the main actor, before the first
  frame, because the SDK requires the delegate before launch finishes. An earlier detached
  assignment ran after `init()` returned, and a tap on a killed app landed on
  Dashboard. The center holds the delegate weakly, so `drinkpulseApp` keeps the
  handler as a stored property for the process lifetime. The `didReceive` callback
  logs the tap kind only (`daily`, `weekly` or `other`), and `init()` logs the
  assignment duration in milliseconds; neither line carries user data.
- **Notification cancel epoch** (F3, Phase 10): an opt-out during an in-flight
  schedule wins, and a superseded schedule never removes a later schedule's request.
  No `Task` cancellation or shielding is involved.
  - `WeeklySummaryService` (one request) keeps a lifecycle epoch advanced by every
    schedule and cancel, and a cancel epoch recording the lifecycle value at the latest
    cancel. After `add` returns, it removes its own identifier only when the latest event
    is a cancel issued after it began.
  - `ReminderService` (up to 7 requests) keeps the lifecycle epoch and the identifiers the
    latest event wants pending (none after a cancel). After each `add`, a superseded
    schedule stops and removes the request it just added unless that identifier is wanted.
    When an `add` throws, the schedule removes its own requests (unless a newer event owns
    them) and rethrows, so a partial week never stays pending. The counters belong to one
    instance, hence `ReminderService.shared`.
- **Health remove resolution** (F2, Phase 10): the serialized `HealthService`
  remove resolves the current sample by its `dp_event_uuid` metadata first and uses
  the captured `healthKitUUID` only as a fallback when the lookup finds nothing or
  throws, so an edit followed by a quick delete leaves no orphan sample. Ordering
  through `runSerial`, opt-in, non-blocking behavior and the device-local cache
  semantics are unchanged.

## Home Screen widgets

The extension `DrinkPulseWidgets/` has two widgets. **Today** draws a file that the app writes; **Drinks by Day** counts in the store.

### Today

The Today widget (three sizes on the Home Screen, two on the Lock Screen) shows the numbers of the Today screen and never calculates them (plan 0058; rules of
[ADR-0024](decisions/0024-widget-summary-file-in-an-app-group.md), kept by [ADR-0025](decisions/0025-store-in-the-app-group.md)).

- **Flow:** `WidgetSummaryBuilder` (`Features/Dashboard/`) asks `DashboardViewModel` for today and the next 29 days. `WidgetSummaryService` writes the result as
  `widget-summary.json` to the App Group and reloads the widget, both only when something changed. Becoming active always reloads once: if WidgetKit read the
  file while the iPhone was locked, the widget asks to open the app, and that text must go away. In the background a save is written without the 300 ms delay. In the extension `WidgetEntryPlan` turns the file into one
  entry per day; `TodayProvider` only translates it for WidgetKit.
- **One listener:** `refreshesWidgetSummary()` on the shell reacts to every `ModelContext.didSave`, a new day or time zone, becoming active, the background and the end of
  onboarding. A screen that changes data does not have to know the widget.
- **Speed:** `WidgetSummaryBuilder.relevant` leaves out drinks that cannot change a value, and `DashboardViewModel.reusingDailySums` builds the daily sums once for one
  calculation. They are not kept after it, because an edit changes a drink in place.
- **No file, a damaged one, another version, or the last day is over:** "Open DrinkPulse to update", never 0. Before onboarding is done there is no file.
- **Add Drink link:** `WidgetLink`, handled by `RootShellView.openLink`. The scheme is not registered. The link and a tap on the reminder follow one rule, `AddDrinkRequest`: under a cover
  the request waits; while a form is open in a sheet it is ignored and nothing opens later (owner, 2027-01-01). A new form in a sheet of a screen needs `.countsAsOpenForm()`
  (`OpenForms`), otherwise the shell's Add Drink sheet replaces it and its input is lost.

- **Lock Screen:** the same widget in two more sizes, circular and rectangular (`LockScreenView`, [ADR-0027](decisions/0027-lock-screen-widgets-hide-amounts-until-allowed.md)). "Show Amounts on Lock Screen" in Settings is off at first. The app writes the
  choice into the summary file; when it is off, `WidgetEntryPlan` gives WidgetKit one entry with an Add Drink button and no amount. When it is on, the amounts are `privacySensitive`, so iOS can hide them on a locked iPhone.

### Drinks by Day

A small widget with three choices in Edit Widget: drinks (All, Beer, Wine, Spirits, Mixed), days (Every Day, Weekends, Monday to Thursday) and period (This Month, Last 30 Days, Last 90 Days, This
Year). It shows the number of drinks and the days with at least one of them (plan 0059, [ADR-0025](decisions/0025-store-in-the-app-group.md)). What counts is in `docs/domain.md` ("Drinks by Day widget").

- **Intent:** `DrinksByDayIntent` exists only in the extension and is not discoverable, so the app has no entry in Siri or Shortcuts. Its enums map to `DrinksByDayChoice`. The system stores their raw values with each
  widget, so the values must not change.
- **Reader:** `DrinksByDayReader` checks the marker, takes the shared lock (up to 1 s), checks the marker again and that the main file, `-wal` and `-shm` exist, and then opens the store with `allowsSave: false` and without a
  `MigrationPlan`. It fetches six fields of the drinks of the period in batches of 500, with a new context for each batch, and stops after 10 s. A single fetch is not interrupted. `DrinksByDayTally` adds them up.
  Any doubt ends as `openApp` with a reason, never as a number.
- **A save during the read:** the shared lock does not stop ordinary saves of the app, and a save between two batches could skip or double a drink. `StoreChangeCheck` compares SQLite's `PRAGMA data_version` before and after the
  count. After a change the reader counts once more with a new container; then it gives up with `storeChanged`, and `DrinksByDayLoader` reads once more after a second.
- **Time in the background:** `DrinksByDayLoader` reads inside `ProcessInfo.performExpiringActivity`. When the time is up the read stops, and the block returns only after the store and the lock are free.
- **Timeline:** one entry (`DrinksByDayEntryPlan`). The next read is at midnight, or after 15 minutes when there is no number.
- **Reload from the app:** `StoreWidgetReloadService`, driven by the same listener as Today. A save in the background reloads without a delay, a save in the foreground when the app leaves it. It also reloads when the app becomes
  active and as the last step of Delete Data. There is no file to compare, so every save counts as a change.
- **Large text:** the texts stop growing at XX Large. From the accessibility sizes on, the line with the days goes and the number grows; from 100 drinks on, the word moves to the last line. VoiceOver reads one sentence with all of it.

### Both widgets

- **Locked iPhone:** the extension has no Data Protection entitlement, so WidgetKit uses its default, protection until the first unlock ([ADR-0026](decisions/0026-widgets-keep-their-content-on-a-locked-iphone.md)). A widget that somebody adds to Today View or StandBy can show its amounts on a locked iPhone. Before the
  first unlock after a restart, and when the system redacts, the placeholder shows: no number, level, percent or bars, and not the choice of the user. A stricter class makes WidgetKit drop the content whenever the widget leaves the screen, and the widget is then empty for a moment after each return.
- **Shared code:** the files that the extension needs from the app are in both targets through the exception set of `DrinkPulseWidgetsExtension` in `project.pbxproj`: `Domain/Widget/`, `Domain/Persistence/Shared/`, the models
  and a few domain and design types. None is from `Features/`, and none may use app-only types. The recovery code stays out: it needs `UIApplication.shared`.

## State management

| Situation | Wrapper |
|-----------|---------|
| View-owned local state | `@State private var` |
| Injected `@Observable` VM needing bindings | `@Bindable var` |
| Read-only injected value | `let` |
| Shared app-wide state | `@Observable` class via `@Environment` (none exists today) |

**Never use** `ObservableObject`, `@Published`, `@StateObject`, `@ObservedObject`.

- **Caches in a view model**: `@ObservationIgnored` is safe only for a value whose readers also read an
  observed property that changes with it. A card that reads nothing but an ignored cache is not drawn
  again (Insights total and guidelines, fixed 2026-12-24).
- **Current date and time zone**: a screen that keeps "now" in its state takes it, together with the
  calendar of the phone, from `onCurrentDateChange` (`DesignSystem/CurrentDateRefresh`: app active,
  `NSCalendarDayChanged` or `NSSystemTimeZoneDidChange`). Today, Insights, all of History and
  `TodayToolbarItem` use it. Today and Insights also take new values with every change of the drinks, the
  History calendar a new "now" with every selected day. Tests replace the source through `\.dateSource`.
  A start of day is an instant of one zone, so whatever keeps one has to work it out again: Insights
  rebuilds its amounts per day, and `HistoryCalendarPosition` moves the selected day and the visible month
  (today stays today, another day keeps its year, month and day). `DecoratedCalendar` gets a new identity
  per zone. The sections of the History list and of its search results are identified by `DaySection.calendarDay` (era, year,
  month, day), not by the start of day: another instant would be another section, its rows would lose their state, and a template
  form opened from a row would close and lose what was typed (plan 0057). The zone of the phone is always the one of `Calendar.current` or of the passed calendar, never `TimeZone.current`.
- **Zone in UI tests**: `TZ` in the launch environment sets the zone of the app, and `-dp_uitest_switch_zone <identifier>`
  switches it in the running app when it comes back from the background (`UITestSeed+TimeZone`). Dataset `tomorrow` is a drink
  logged in Kiritimati (dated tomorrow on a phone in Honolulu), `nozone` a drink without a stored zone.
- **The day of a drink** (plan 0055, rules in `docs/domain.md`): group and filter drinks only by
  `ConsumptionEvent.day(in:)`, never by `startOfDay(for: consumptionDate)`. A predicate can only compare instants, so a fetch
  for some days is wider by `Calendar.zoneMargin` (two days) on each side and the result is filtered by `day(in:)` in memory: the History calendar, the
  weekly summary and the logging haptic (`LogFeedback.fetchStart`). Format a day with `inZone(of:)`, and a time in the drink's zone.

## Navigation

- First run (plan 0048): `drinkpulseApp` always shows `RootShellView` in `.ready`. The shell
  presents `OnboardingView` as a `.fullScreenCover(isPresented:onDismiss:)` when
  `@AppStorage("dp_onboarding_done")` is `false` at launch (or a UI test forces it), from the
  first frame. `onboardingDone` is still the **single source of truth** (ADR-0012): it is
  write-only from explicit user action (`OnboardingView.onFinish` sets it, and Delete Drinks and Profile clears
  it after its save, 15-05); a transient or empty `@Query` result never writes to it. The cover itself
  follows the shell's state, so `\.restartOnboarding` shows it again in the same session, with a new view
  model, Today selected and the entrance reset. The shell owns the first-run state: while the cover is
  up, pending notification actions (Add Drink, Insights) wait and the two notification loops skip; `onDismiss` sets
  `\.firstRunRevealed` to `true` (Today's entrance) and runs the waiting actions. A success
  haptic plays when `onboardingDone` turns `true`. `ShellStartup` (UI-test seed and the
  `RecordDeduplicator` sweep) runs from the shell's `onAppear`.
- Before the shell is reachable at all, `drinkpulseApp` gates
  on `ContainerLoadState` (`.loading` / `.ready(ModelContainer)` /
  `.failed(StartupError)`, STARTUP-02/STARTUP-03). Container creation runs
  inside a `.task` after the first frame renders — never in `App.init` or an
  eagerly-evaluated stored property — so the first frame is never blocked on
  disk I/O. `.modelContainer(_:)` attaches only to the `.ready` subtree.
  The state lives in `ContainerLoader` (`Features/Shell/`, `@Observable
  @MainActor`, plan 14-03): a one-shot, single-flight initial open, the D-06
  per-class retry policy (locked: stay `.loading` and re-open on the
  protected-data signal, Unlock variant only while the scene is active; low
  space: re-open on return to the foreground; failed migration: no manual
  Retry; corrupt/cannot-open/unknown: manual Retry only) and the screen events.
  `.failed` shows `StartupErrorView`, a pure renderer of a value-type
  `StartupErrorScreenModel` (title, message, D-09 actions, privacy-safe
  diagnostics from `StartupDiagnosticsText`, `mailto`/App Store URLs from
  `SupportLinks`) that reports `StartupErrorEvent`s back; all screen decisions
  live in the model, so a redesign touches only the view. The loader never
  touches store files.
- `RootShellView` — houses all four main tabs in `UIKitTabShell` and owns the Add Drink sheet
  and the logging haptic. The tab bar is a UIKit `UITabBarController` (`ShellTabBarController`)
  hosted by a `UIViewControllerRepresentable` (`UIKitTabShell`, ADR-0014): the system Liquid
  Glass bar (no injected toolbars, no background wash; plan 0044) with outline icons and a
  filled selected icon, live under the dragged pill. This is one of the three allowed UIKit
  areas (with the History header and `DecoratedCalendar`; AGENTS.md Stack, ADR-0016), and a
  deliberate HIG Tab bars deviation (ADR-0014). The icon style is a product decision.
  - `TabSymbolImage` flattens each SF Symbol into a plain template bitmap (a symbol image
    would get the bar's automatic fill variant): `UITab.image` is the outline,
    `UITab.selectedImage` the flattened `.fill`. Size is Dynamic Type scaled from 21 pt,
    capped at 26 pt; `ShellTabBarController` re-renders on content size category and display
    scale changes only.
  - Selection flows only through `RootShellView.selectedTab`: the delegate writes the binding
    only on a real change and `updateUIViewController` assigns `selectedTab` only when it
    differs, so notification-driven changes (`.insights`, replay `.home`) reach the bar.
    Tab hosts are created lazily from the latest page content through a weak coordinator.
  - Tapping the already-selected tab behaves like a SwiftUI `TabView` (`TabReselect`, called
    from the delegate's `shouldSelectTab`): a pushed screen pops to the tab's root first; on
    the root the page scrolls to the top. UIKit does this only when a tab's root is a
    `UINavigationController`; ours are hosting controllers, so `TabReselect` pops the innermost
    on-screen navigation controller inside (the one behind a `NavigationStack`, or History's,
    ADR-0015). `TabReselectScroller` picks the largest visible vertical scroll view and targets
    the expanded large-title inset, so the title unfolds.
  - The tab bar shows on a tab's root screen and hides while a screen is pushed over it (Edit
    Drink and its type list, the Settings guideline list, and the
    Preferences option lists at accessibility sizes; owner decision, a HIG Tab bars deviation). `hidesBottomBarWhenPushed` has no effect, as each navigation controller is
    nested in the tab's hosting controller, so `TabBarVisibility` derives the state from the
    selected tab's stack and applies `UITabBarController.setTabBarHidden(_:animated:)`. It is
    recomputed, never toggled, on a root screen's `viewWillAppear` / `viewWillDisappear`
    (`HistoryHostingController`; `TabBarVisibilitySync` behind each SwiftUI tab root), on tab
    selection, on `viewIsAppearing` and on `UIScene.willEnterForegroundNotification`. On a pop the
    horizontal bar is shown at once but transparent and not tappable; it fades and slides in over the whole
    transition through `animateAlongsideTransition(in:animation:completion:)` (so a
    swipe back drives it by its progress) and becomes tappable when the pop finishes. A
    cancelled swipe hides it again; Reduce Motion drops the slide. In iPhone Duo's vertical bar
    (`UITraitCollection.verticalBarEdge`, iOS 27.1) the system draws the tabs outside `tabBar`, so
    that animation has no effect on them: there the bar stays hidden while the finger drags and
    comes in with the rest of the pop once it lifts (`notifyWhenInteractionChanges(_:)`), or with
    the whole pop after a tap on Back; a cancelled swipe never shows it. The system animates
    `setTabBarHidden(false, animated: true)` only while the pop is still running; after it the bar
    would appear in one frame. A tab
    reselect therefore only ever reaches a root screen (scroll to top); the pop-to-root path in
    `TabReselect` stays for a bar shown over a pushed screen.
  - Each page is the root of its own `UIHostingController`, which does not inherit this view's
    environment, so `ShellEnvironment` injects what tab content reads (`modelContext`,
    `healthService`, `firstRunRevealed`, `addDrink`, `drinkLogged`, `recoveredData`,
    `restartOnboarding`, Debug `replayOnboarding`) into every page. A new `@Entry` read by tab content must be added there. The root applies
    the same modifier (outside `.sheet`, so the sheet and the onboarding cover see it).
  It provides two environment actions through `ShellEnvironment`:
  - `\.addDrink` (`AddDrinkAction`): presents the Add Drink sheet. Screens that log
    drinks (Today, Insights, History) add `AddDrinkToolbarItem` to their own
    `.toolbar`: `ToolbarItem(.primaryAction)`, `Button` "Add Drink" + `plus`,
    `.glassProminent`, identifier `addDrink.button`. Settings has no `+`. The
    reminder-notification tap still opens the sheet from the shell on any tab.
  - `\.drinkLogged` (`DrinkLoggedAction`): called with the inserted event by the two
    user log paths only (Add Drink `save()`, History context-menu / accessibility
    Duplicate). The shell fetches today's events and the profile (the fetch sees the
    unsaved insert) and plays one `.sensoryFeedback`: `.warning` when that drink
    takes today from `<= 1` to `> 1` of the daily limit (`LogFeedback`, which reads
    `DashboardViewModel.todayPct`, so no limit formula is duplicated), `.success`
    otherwise. Imports, the Health backfill and UI-test seeding insert without it,
    so they play no haptic. Opening the sheet plays none.
- Per-tab: `NavigationStack`, except History (ADR-0015): its navigation controller is UIKit, and
  rows and Edit Drink push and pop through the `historyNavigation` environment value
  (`HistoryDestination`: `.editEvent(EditEventRoute)` for a row, `.typeList` for Edit's type list).
  The tab bar hides while any screen is pushed (see Shell, `TabBarVisibility`).
  Value-based `NavigationLink(value:)` + `.navigationDestination(for:)` is used by the AddDrink
  flow (`AddDrinkRoute`: `.preset`, `.recent`, `.searchedName` and `.template` open step 2, `.typeChoice` opens the
  type choice of a searched name).
  Today and Settings use it for recovered copies (`RecoveredDataRoute`).
- Add Drink (plan 0047): step 1 `DrinkTypeListView` is a `List` with Recent (newest 50 events,
  `RecentDrinks.make`, at most 3 distinct drinks, hidden while searching), the user's templates and the four family
  sections of `DrinkTypeSections` (`DrinkTypeGroup`; one explicit `Section` per group, never a
  `ForEach` of sections), and a `Button(role: .cancel)`. The search field is always visible:
  `.searchable(.navigationBarDrawer(displayMode: .always))` with an inline title (with a large title
  it opens collapsed on iOS 27.3), without autocorrection, because its text can become a drink's name.
  While searching, `AddDrinkSearchResults` is the content of the list: the matching templates, "From your history", the matching
  types, then the offer below. "From your history" lists past drinks whose own name matches, from the whole
  history (`HistorySearchFilter`, scope `.named`). `HistoryDrinkMatches.make` groups them by category, trimmed
  name ignoring case, and exact strength; a row shows its most frequent volume (the most recently
  used one on a tie). Rows named exactly like the phrase come first, then the others, each part newest
  first, at most 10 in all. In every search result row (templates, types, "From your
  history", History List search) the first match in the name is bold: `AttributedString(_:emphasizing:)`
  (`DesignSystem/`). Every name search (templates, types, "From your history", History List search, the
  custom-name suggestions in Edit Drink) and the bold part use one match, `SearchTextMatcher`
  (`Domain/`, quick 261220-umx): first `localizedStandardRange(of:)` (case, diacritics, locale),
  then text and query folded by the ICU `de-ASCII` transform, so a spelled-out umlaut matches
  ("koest" finds "Köstritzer", "weiss" finds "Weiß") and so do letters with no decomposition
  ("lomza" finds "Łomża"). The bold range maps back to the name's own spelling; a folded hit must
  start at a character's start ("e" does not match the "oe" of "ö"). A SwiftData predicate cannot
  call the matcher, so `HistorySearchFilter.predicate` narrows by scope only (a text query fetches
  named events) and `HistorySearchFilter.apply(to:)` matches the text in memory.
- Drink List and templates in step 1 (plan 0057): `DrinkListContent.make` turns the recent events, the templates and
  `DrinkListSettings` (from the profile: hidden types, layout, Recent) into the rows of the list; `AddDrinkListSections` draws them. A template
  stands in My Templates, or directly after the row of its type. `DrinkIdentity` (`Domain/`) is the one rule for "the same drink"; Recent leaves out a drink that
  equals a visible template, the search one that equals any listed template. The search ignores what is hidden and lists templates first. `AllHiddenHint` stands in when no type and no template is visible.
- Templates travel as the value `TemplateValues`, never as the model. Query results are read only through `TemplateValues.all(_:)`:
  a list can still hold a deleted template for one render, and reading it crashes. `TemplateActions` is the only writer of a template from the UI; it saves
  earlier edits first, so a rollback undoes only its own change.
- Template form and Settings > Drink List (plan 0057): `TemplateFormSheet` (`Features/Templates/`) is the one form for new and saved templates, always a sheet
  opened with `.sheet(item:)` and a `TemplateFormStart` (`.empty`, `.drink`, `.template`). `TemplateFormValues` holds what is entered and decides what follows
  a type change: the icon while it is the type's own, volume and strength only while the form filled them in. `TemplateFormViewModel` saves and deletes once,
  so a double tap creates one template. `DrinkListView` (`Features/Settings/DrinkList/`) writes the layout and Recent through `touchingBinding` and the
  type switches through `UserProfile.shownBinding(for:)`; without a profile it shows only My Templates.
- Templates in step 2 (plan 0057): a template fills the form with all its values, price and notes included. In `AddDrinkDraft` what a template brings never leaves
  its form; only a price or note the user changed there follows to other forms, and price and currency are one pick. `DrinkFormSave` stores the drink with the icon
  of its source and the link to the template; with the switch Save as Template (`SaveAsTemplateSection`) it also calls `TemplateActions.addOrShow` and saves both at once.
  When the template or that save fails, nothing is rolled back, so the drink stays in the context, and an alert says that the template may be missing; its OK closes
  the sheet. A saved template opens here and in the template form with the same values (`TemplateContent.usable`). Without the switch Add Drink has no save of its own: autosave stores the drink, with
  Apple Health on also the save of `HealthWriteHooks`, and a failure is not noticed.
- Save as Template from a logged drink (plan 0057): the row actions of History (list, search results and calendar day) and a toolbar button of Edit Drink
  (`EditEventView+Template`) open `TemplateFormSheet` with `TemplateFormStart.drink`. This is a value, so the sheet does not need the drink any more. In History the
  modifier of the row (`historyRowActions`) owns the sheet and fetches the profile on the tap, because a query in every row would be costly. In the
  list and the search results, a row whose section gets another identity closes its open form. In the calendar day the form stayed open when a zone change moved the row out
  of the selected day. Edit Drink passes the values on the screen, saved or not, and neither saves nor changes the drink. `SaveAsTemplateLook` holds
  the symbol and the swipe colour, so that Log Again keeps the only accent of the row.
- Known limit: a drink without a stored time zone follows the zone of the phone (`docs/domain.md`), so a zone change can move it to another day. Its row then belongs to
  another section, and a template form opened from it closes. In the list and the search results `calendarDay` covers all other cases.
- Log a drink under a searched name (plan 0056): `AddDrinkSearchOffer.make` decides from the trimmed phrase and
  all matching names, of types, templates and past drinks, what comes after the results. Nothing matches:
  `LogAsTypeSection`, all types under "Log “…” as".
  Something matches, but nothing exactly: `AddSearchedNameRow`, "Add “…”…", which pushes `DrinkTypeChoiceView`
  with the same section. An exact match or a blank search: no offer. Exact means that the whole name is the phrase
  by the rules of the name search (`SearchTextMatcher.isWholeMatch`: "zywiec" is "Żywiec", "Weis" is not "Weiß"). One
  `@Query` feeds the rows and the offer, so the offer also knows the names past the 10 listed rows.
- Step 2 is `DrinkDetailInputView(preset:source:dismissSheet:)`. `DrinkFormSource` says what the form starts from:
  `.type` (the type's defaults), `.searchedName` (the same defaults with the phrase as the name), `.pastDrink` (volume,
  strength and name of a Recent or history row, `DrinkPrefill`) or `.template` (the same plus price and notes, `TemplateValues`). `DrinkFormValues.start` builds the starting values.
- Stored strength (owner decision 2026-12-18): the stored ABV is the truth and is never rounded; the
  precision setting only decides which other values the wheels offer. On step 2 (from a past drink or a template) and in
  Edit Drink the exact starting value is selected and stays an option until save or leave, also after
  another pick or a precision change (`DrinkServingOptions.abvValues(keeping:)`). `AlcoholStrength`
  (`Domain/`) is the only formatter (full value, at least one decimal, at most six, which drops
  floating-point noise) and gives the key that compares two strengths.
- Unsaved changes (quick 261220-o00): both forms describe themselves as `DrinkFormValues`, and "changed" means that Save
  would store something else (`isUnchanged(from:)`): trimmed name and notes, parsed price (`DrinkPrice`), the currency only with a
  price, the date by minute, the strength by `AlcoholStrength.comparisonKey`. A change that is put back is no change. Both forms
  save through the same `saved…` values, so the comparison and Save cannot drift apart.
- Add Drink draft: `AddDrinkView` owns `AddDrinkDraft` (`@Observable`, in memory only) until the sheet closes; the list and step 2
  read it from the environment. Going back to the list never asks. The same type, the same type with the same searched name, or the
  same Recent / history row or template again shows everything as it was; another type takes its own defaults plus every field the user changed;
  a row wins with its volume, strength and name, but only on its own form: Beer at 12 %, then a row, then Beer shows 12 % again.
  While the draft remembers any change, also one the open form does not show, the close button asks.
  In these rules a template counts as a row; what is different for its price and notes stands under "Templates in step 2".
- Names in the draft: at most one for all plain types, one per searched phrase and one per Recent / history row, newest last. A plain type shows
  the newest, and a name changed there replaces those of the types and rows. A row's name put back, cleared or given only a space leaves
  the names typed elsewhere. The form of a searched name shows the phrase, or the name the user corrected it to for that phrase; a name typed
  elsewhere stays in the draft and still asks. An untouched phrase is no change: it does not follow to a plain type, and the sheet
  closes without a question.
- Volume and strength in the draft: at most one pick each for all types and searched names and one per row, newest last. A type or
  searched name shows the newest, and a change there replaces all. One put back on a row brings back the pick from before. The strength
  that a second tap on a "Low or No Alcohol" capsule restores belongs to its strength pick.
- Guards: with changes, Add's close button (`DrinkTypeListView`) and Edit's Back button (`UnsavedEditGuard`) show an anchored
  `confirmationDialog` with the one action "Discard Changes"; a tap outside cancels. The swipe down (`blocksSwipeToClose`,
  `interactiveDismissDisabled`) and the swipes back (`navigationBarBackButtonHidden`) are blocked without a question. The HIG
  (Sheets) wants a question there; this is a deliberate deviation, because SwiftUI does not report a blocked swipe. Without changes
  everything closes at once. Edit's guard clears the focus first, because at AX5 the question does not fit above the keyboard.
- Edit Drink's type, volume and strength live in `EditDrinkServing`, a value type. A type change changes only
  the type and icon; a volume the new type lacks is offered as "Current". The row of the stored type brings back the stored
  category, icon and volume option ("Brandy & Cognac" stays Cognac for a Cognac event). Save (`DrinkFormValues.write(to:)`) writes
  strength, date, price, name and notes only when they changed, so an untouched field keeps its exact stored value (seconds, a
  price longer than its text). Step 2 and Edit share `DrinkServingSection` (wheels; at accessibility sizes
  `ServingOptionRow`s that push a `ServingOptionList`, value in `Color.dpSecondaryText`, 13-13), `DrinkServingOptions` (servings, kept "Current" volume, strength grid, counts 1 to 20 plus a larger stored one)
  and `PureAlcoholRow` (display-unit figure, numeric-text roll, none under Reduce Motion).
  Both confirm with `Button(role: .confirm)` (identifier `drinkForm.confirm`); there is no
  custom sheet-action bar (`SheetActionsModifier` is gone). Row labels use explicit primary
  ink and drop the decorative emoji at accessibility sizes (audit, plan 0047 Task 6).
- Low or No Alcohol (plan 0054): `DrinkServingSection` ends with `LowAlcoholRow`, two capsules whose state is derived from the
  strength (`LowAlcoholChoice`, Domain). `LowAlcoholToggle`, a value type owned by both forms outside the section that a type
  change rebuilds, remembers the last strength above 0.5 % for the second tap. Wheel, accessibility rows and capsules change the
  strength through one setter, which animates only when the capsule changes. History rows show `LowAlcoholMarker`, hidden from
  VoiceOver because the row already speaks the strength; the row identifier is `history.row.zero` or `history.row.low`.
- In-tab controls: Insights keeps its period picker as the first content row, the navigator
  under it, and a "Today" toolbar button (`.topBarLeading`) off the current period (plan 0046). "Today" here and in
  the History calendar is the shared `TodayToolbarItem`: the word in a horizontal bar; in iPhone Duo's
  vertical bar (`EnvironmentValues.toolbarVerticalEdge`, iOS 27.1) today's weekday and day number, drawn
  as an image (`TodayDateImage`), because a text item stays out of that bar and covers the large title. History
  puts its List / Calendar control in the bar (inline title, `+` stays) and switches modes with a
  plain state change (no slide). Since quick 261129-ggr (ADR-0015) the control is a
  `UISegmentedControl` in `navigationItem.titleView` of a UIKit navigation controller whose root is
  `HistoryHostingController` (a `UIHostingController` subclass), and the swap is immediate (no delay,
  no mirror state): `HistoryHeaderState` is written by the bar items and read by the page. The
  control is fixed at 44 pt: the default 48 pt overhangs the bar, and an interactive pop clips bar
  content to the bar, which cut its top edge mid-swipe (`HistorySegmentBarFitUITests`). History
  List search is a native `UISearchController` with the All / Named / Unnamed scope bar and a
  results controller shown only while a filter is active; it is attached only on List with at
  least one event. The calendar mode has no search. The no-results state is top-anchored and
  scrollable; at accessibility sizes it drops the icon and the query from the title, so the
  description stays above the keyboard (13-13).
  Edit Drink is pushed on History's stack (plan 0047): rows push `EditEventRoute(uuid:)`
  (the event's stable `uuid`; a fresh event's `persistentModelID` is temporary and changes on
  save), resolved by `EditEventDestination` with a live `@Query` on the `uuid` ("Drink
  Deleted" placeholder if it is gone). Edit has Back (the system button without changes, its own
  asking button with changes), Save as Template, a confirm button, Log Again (logs
  the stored drink, discards unsaved edits) and Delete Drink (`confirmationDialog`), and pushes
  its type list through the History navigator (a UIKit push; Save, Log Again and Delete pop).
- History container (plan 0045): an inset-grouped `List` with one `Section` per day; the header
  (`HistoryDayHeader`) shows the day title and "N drinks · total" (Σ `quantity`, display-unit
  mass) in an `AnyLayout`, stacked at accessibility sizes (13-13). The list pages by count: its `@Query`
  uses a `FetchDescriptor` with `fetchLimit` = page limit + 1 (newest first), and each sentinel
  load grows the limit by `HistoryViewModel.listPageSize` (50). When more events exist, every day that an
  unfetched drink can still belong to, in any zone, is held back until the next page (`HistoryViewModel.listPage`), so
  no shown day is partial. Accepted exception: when that would hold back the whole page, only the day of the oldest fetched drink is
  hidden, and a shown day can lack a drink from a zone further east until the next page loads. Rows (`HistoryEventRow`) are `Button`s that ask the UIKit navigator to push Edit, with
  `historyRowActions`: leading swipe Log Again, then Template (no full swipe), trailing swipe Delete (full swipe,
  no confirmation, removes the Health sample), context menu Log Again, Save as Template + confirmed Delete, and the
  same three VoiceOver actions. Log Again and Delete run through `EventActions` (shared with
  Edit Drink; Log Again also writes the copy to Apple Health, plan 0047). Both modes use `brandListBackground()` / `brandRowBackground()` and
  an explicit soft top scroll edge effect (also on the search results): the automatic style blurs only the status bar while the
  header holds nothing but glass controls, and a hard one leaves a stuck band under the bar. The calendar mode is `DecoratedCalendar`, a
  `UIViewRepresentable` over `UICalendarView` (the one allowed UIKit wrapper on this screen,
  because SwiftUI's graphical `DatePicker` cannot mark dates), with `RiskLevel` decorations
  (`HistoryCalendarMarks`: small dot / medium dot / exclamation symbol) and the selected day's
  section below it. UIKit raises an exception for a day outside of `availableDateRange`, so `DecoratedCalendar` keeps the visible and the
  selected day inside it. The range ends after the last shown day (`HistoryViewModel.calendarRange`), and its last day is the last one that
  can be selected. `HistoryView` returns to today when the range no longer holds the shown position
  (`HistoryCalendarPosition.isInside`): after the oldest drink or a drink dated tomorrow was deleted, and after a flight west
  back over the start of the month.
- Modals: `.sheet(isPresented:)` for "create new" flows;
  `.sheet(item:)` for model-driven sheets.
- Sheets own their dismiss via `@Environment(\.dismiss)`.
  When a pushed destination inside a sheet needs to dismiss the whole sheet,
  read `dismiss` at the sheet root (outside the sheet's `NavigationStack`) and pass
  the `DismissAction` down explicitly (`AddDrinkView` -> `DrinkTypeListView` ->
  `DrinkDetailInputView`); the former `\.dismissSheet` custom `@Entry` was removed
  in Phase 09 (plan 09-02).

## Dependency injection

Lightweight manual DI through SwiftUI environment values:
- SwiftData `ModelContext` via `@Environment(\.modelContext)` (provided by `.modelContainer()`).
- Custom closures or services injected via `@Entry` custom environment keys when a child
  view needs to trigger an action owned by an ancestor (`\.addDrink`, `\.drinkLogged`; see
  Navigation). (AddDrink's sheet dismissal is no
  longer one of these: it passes a `DismissAction` explicitly, see Navigation above.)
- No third-party DI framework.

## Accessibility and motion

Decided in [ADR-0013](decisions/0013-accessibility-motion-and-adaptive-layout.md) (Phase 11).
- `DesignSystem/DPMotion.swift` is the single Reduce Motion decision seam: animations go through
  `DPMotion.animation(_:reduceMotion:)`, fed by `accessibilityReduceMotion`. Unit tested by `DPMotionTests`.
- `DesignSystem/WithMotion.swift`: `withMotion(reduceMotion:_:)` is the single helper for animated
  store mutations (Add Drink insert, History duplicate / delete): `withAnimation(.snappy)`, or no
  animation when `DPMotion` says Reduce Motion (plan 0044; replaced `animatedHistoryChange`).
- `DesignSystem/FirstRunReveal.swift` (plan 0048): `\.firstRunRevealed` (`@Entry`, default `true`)
  and `firstRunReveal(_ order:)`: opacity 0→1 and offset 24→0 with a 70 ms stagger; under Reduce
  Motion a 0.25 s fade, no offset, no stagger (`FirstRunRevealMotion`, unit tested). Only the
  shell sets it to `false`, while the first-run cover is up; `DPArcProgress` draws its track from
  zero when it turns `true`. Every other screen keeps the default.
- `DPMotionProbe` elements and the `-dp_uitest_reduce_motion` override are test only and exist only under `-dp_uitest`
  (`UITestSeed.isActive`); they never reach a production path.
- **UI-test hooks are Debug only** (plan 0052): the real `UITestSeed` and `UITestSeed+Fixtures`
  compile under `#if DEBUG`; Release gets a stub with the same API where every flag is `false`
  and every hook a no-op, so production call sites build unchanged. The fakes
  (`UITestHealthStore`, `UITestNotificationCenter`) still compile in Release but are unreachable.
- `DesignSystem/KeyboardDismissButton.swift` (quick 261127-phg): `keyboardDismissButton(_:)` takes a
  `FocusState<Bool>.Binding` and adds a `.keyboard` toolbar item with an icon-only Hide Keyboard
  button (identifier `keyboard.hide`) only while that field is focused. Each text field owns its
  own `FocusState` (a form-level focus did not reach fields inside `Section`s). Used by
  `CustomNameSuggestionSection`, `EditNotesSection` and `PriceCurrencySection`, so Add Drink and
  Edit Drink both get it; both forms also set `.scrollDismissesKeyboard(.interactively)`.
- `DesignSystem/DPAdaptiveStack.swift` and the `DynamicTypeSize.isAccessibilitySize` rule: side by side at regular
  sizes, stacked at accessibility sizes (`AnyLayout`), `ScaledMetric` for fixed sizes, wrapping instead of one-line
  limits, never a `dynamicTypeSize` range cap.
- UI-test launch helper (Phase 13, UIT-03): every UI test launches through `XCUIApplication.dpMake(locale:)`
  (`drinkpulseUITests/Features/Shell/UITestLaunch.swift`), which pins one `-AppleLanguages` / `-AppleLocale` pair,
  English US by default (`UITestLocale.english`); `dpSetLocale(_:)` replaces the pair, never adds a second one. The
  helper adds no appearance argument. Runner-side date math uses `UITestCalendar.app` (gregorian, `en_US`, Sunday
  week start), never `Calendar.current`. `PolishLocaleUITests` runs a small suite under `UITestLocale.polish`
  (`(pl)` / `pl_PL`); system UI (save panel, alerts) is matched by identifier or position, never by a localized label.
- Audit tests: ungated per-screen classes (`*AccessibilityAuditUITests`) and the gated full class
  `AccessibilityAuditUITests` (`DP_RUN_A11Y_AUDIT`, opt-in).
- Audit policy for the native UI port (plan 0040, round 21, owner 2026-11-20):
  - The audit is rebuilt on the new UI, screen by screen: each port step leaves the audit class
    of the screen it ports green. Failures that exist only in the old UI are not fixed; they are
    tracked as a baseline in `.claude/context/open-questions.md`, and any failure not in the
    baseline is a regression.
  - Bar controls (toolbar buttons, tab bar, `.principal` picker, search scopes): their
    `dynamicType` / `textClipped` findings are exempted per call, keyed by element (prefer
    accessibility identifiers), under the system Large Content Viewer. The helper is
    `AuditBarControls` (UI-test target, plan 0044), passed as `exemptElementKeys` to the AX5
    calls of the screens that carry the bar control; it holds `addDrink.button` only (no tab-bar
    finding reported so far). Only those two audit types are exempted.
  - Native search field placeholder: `textClipped` on `UISearchBarTextField` is exempted per call
    (`HistoryAuditSystemControls` on History, `AuditSearchField` on Add Drink, plan 0047) and
    recorded as a warning; no other type on the search field is exempt.
  - Segmented controls in content get an accessibility-size alternative (menu picker or choice
    rows), never an exemption.
  - Closure exemptions (`exemptSystemControl`) log each finding as a warning and attach the count per
    audit call, also when it is zero (13-14).
  - Single-method exemptions (Phase 13, owner): D13-04 (replaces D0043-4), element-less `textClipped`
    in the `SettingsDynamicTypeUITests` AX5 audit (`SettingsAuditExemptions`); D13-05, `dynamicType` and
    `textClipped` on `Volume` in the Edit Drink AX5 audit; plan 0054 (owner to confirm), `dynamicType` on
    "Low or No Alcohol" in the Edit Drink standard and dark audits (pushed off the screen by the growing text).
  - Element-less `contrast` with the tab bar shown (D11-31, `ignoreTabBarElementlessContrast`) is ignored
    only on the History list, Insights standard and dark, Today dark over limit (D13-02: there the
    source is app content, a known gap), Settings AX5 (D13-01) and Today without a profile (15-02, same
    known gap, owner to confirm). History calendar and search do not use it (D13-06).
  - `NoProfileUITests` (15-02): `contrast` on `profile.setUp` is recorded under the 15-UI-SPEC rule for bordered accent
    labels.
  - The History calendar standard audit checks `dynamicType` in a second pass, with the day's rows
    scrolled to the top: otherwise the growing calendar pushes the row off the screen and the audit
    reports texts that do scale (13-14).

## Concurrency

Swift 6 strict concurrency is enabled, enforced via `SWIFT_VERSION = 6.0` on
the app target in `project.pbxproj` as of Phase 2 of v1.2 (previously only
the test targets carried it).
- All `@Observable` view models are `@MainActor`.
- Async work uses structured concurrency (`async let`, `TaskGroup`).
- The app uses the live store on the main actor via `ModelContext`. Recovered copies are read off the main actor, and the widget
  reads the store on a background queue of the system (`DrinksByDayLoader`).
  Heavy queries can move to a `@ModelActor` when needed.

## Persistence bootstrap

`Domain/Persistence/StoreBootstrap.swift` owns the `ModelContainer` creation:

- **The store is in the App Group**, at the explicit URL `Store/default.store` in `group.com.haniewicz.drinkpulse` ([ADR-0025](decisions/0025-store-in-the-app-group.md)).
  `productionConfiguration(schema:url:)` takes the URL from `StorePlacement`. Never leave the place to `groupContainer: .automatic`: SwiftData would pick it by entitlement and could open an empty store.
  See "Store in the App Group" below.
- **Versioned schema + migration plan**: the container is governed by an explicit
  `MigrationPlan` (`SchemaMigrationPlan`, `schemas = [SchemaV1, SchemaV2, SchemaV3, SchemaV4, SchemaV5, SchemaV6, SchemaV7]`,
  `stages = [v1ToV2, v2ToV3, v3ToV4, v4ToV5, v5ToV6, v6ToV7]`) under `Domain/Persistence/`.
  **SchemaV1 to SchemaV6 are frozen self-contained snapshots**
  (nested `@Model` copies): V1 = pre-0023 shape (`name`, `@Attribute(.unique)`,
  no `uuid`/`modifiedDate`); V2 = CloudKit-ready shape (identity + LWW, field
  `timestamp`, no `creationDate`); V3 = the shipped `consumptionDate` and
  `creationDate` shape; V4 = the shipped shape with `healthKitUUID` and the
  date of birth (removed in V5); V5 = the shape without the time zone of a drink;
  V6 = the shape before the drink list settings and the price and notes of a template.
  **`SchemaV7` is the live top-level-model shape** (plan 0057).
  `MigrationPlan.self` is passed wherever the app opens a store with records of the user: `StoreBootstrap.openContainer`,
  `RecoveredCopyReader` and the in-memory store of `UITestSeed`. `CurrentSchemaDigest` needs none for its empty scratch store. The widget opens the store without it,
  and only when the ready marker names its own schema, so a new schema also changes `StoreSchemaName.current`. See
  [ADR-0009](decisions/0009-versioned-schema-and-migration-plan.md) and
  [ADR-0010](decisions/0010-cloudkit-ready-identity-and-lww.md).
- **Custom stages**: `v1ToV2` backfills a distinct `uuid` + `modifiedDate` per row
  (fetching the **`SchemaV2` snapshot types** — the stage destination); `v2ToV3`
  backfills `creationDate` from `consumptionDate` (the `timestamp`→`consumptionDate`
  rename itself is handled by `@Attribute(originalName: "timestamp")`). `v3ToV4`
  is the lightweight stage from the frozen V3 snapshot to the frozen V4 shape
  (adds `healthKitUUID`). `v4ToV5` is lightweight and
  removed the date-of-birth attribute (quick 261127-l7y). `v5ToV6` is lightweight too: SwiftData fills every existing drink with the
  default of the property, `Europe/Berlin`. Apple does not document that, so `MigrationV5ToV6Tests` pins it
  ([ADR-0022](decisions/0022-drinks-keep-their-time-zone.md)). It is one-way: an older build cannot open a V6 store.
  `v6ToV7` (plan 0057) is lightweight and one-way as well: it adds the drink list settings and the price, currency and notes of a template, removes
  `isFavorite` and `colorHex`, and makes `DrinkTemplate.events` optional ([ADR-0023](decisions/0023-drink-list-and-templates.md)). `MigrationV6ToV7Tests` pins that every link and default survives.
- **Snapshot-on-divergence rule** (ADR-0009): **a shape change must bump the
  version and freeze the prior shape — never edit a shipped `VersionedSchema` in
  place.** Doing so keeps the version number but changes the schema hash, so an
  already-migrated store reports "unknown model version". Before Phase 14 that
  store was moved aside; since Phase 14 the blocking screen reports it and nothing moves. This bit us once between the first V2 and the
  rename/`creationDate` change; the fix was to freeze the shipped V2 and add V3 +
  `v2ToV3`. For the next divergence, freeze V7, add `SchemaV8`, and add a
  `v7ToV8` `MigrationStage`; do not edit any shipped snapshot in place.
- **Store-open safety net**: `StoreOpenPipeline` runs `StoreOpenCoordinator` at the place it decided; see "Store-open safety
  net (Phase 14)" below and [ADR-0017](decisions/0017-store-recovery-safety-net.md).
- `clearRecoveredStores(root:)` and `clearPreMigrationBackups(root:)` are called by Delete Data only
  after the delete was saved, so a failed delete never discards a copy. Each returns `false` when the
  folder may still be there; a missing folder counts as removed. A state file that names a removed backup
  is no problem: the store opens, and the next migration makes a new backup.
- `drinkpulseApp.swift` builds a `ContainerLoader` whose open closure delegates to
  `StoreOpenPipeline.production(...).open()`; `loader.loadIfNeeded()` runs from a
  `.task` after the first frame renders — not eagerly at `App.init` (STARTUP-02) — and
  `onChange(of: scenePhase)` forwards to `loader.scenePhaseDidChange`.

### Store in the App Group

The widget is a second process, so the store is in the App Group and the app moves it there by itself (plan 0059,
[ADR-0025](decisions/0025-store-in-the-app-group.md)). `Domain/Persistence/Move/` is in the app only, `Shared/` in the app and the widget.

| Place | Files |
|---|---|
| App Group | `Store/default.store` with `-wal` and `-shm`, the state file next to it, `store.lock`, `store-ready.json`; during a move `Store.incoming-<id>` |
| Application Support of the app | `store-move.json` (the receipt), `PreMigrationBackups/`, `RecoveredStores/`, and the old `default.store` until it is removed |

**One open** (`StoreOpenPipeline`): placement, lock, coordinator, marker, follow-up of the move, protection class, in this order. Every open runs in a background task that begins before the wait for the lock and ends after its release.

**How a launch decides** (`StorePlacement`; the first row that fits). The rule behind it: never open an empty or an older store while another one may exist.

| Found | What happens |
|---|---|
| Protected data is not available | locked screen; nothing is decided |
| No App Group | the old store; blocking screen if a receipt or a state file without a store says that one existed |
| `Store/` with its main file | this store; leftovers of an interrupted move are removed |
| `Store/` without a main file, its state file has a journal | this place; the coordinator goes on with the rollback, or blocks |
| `Store/` without a main file, with any other content or not readable | blocking screen |
| No store in the group, but a receipt | blocking screen: the store was there and is lost |
| The old place has a state file without a main file | a rollback goes on there; with a journal or a failure marker the coordinator blocks; otherwise blocking screen |
| No store anywhere, but an incoming folder with a main file | blocking screen: it may be the last copy |
| `Store/` is empty (a first launch was cut off) | removed under the lock, then decided again |
| An old store with a journal, a failure marker or an unreadable state file | the old store for this launch; it moves at a later one |
| A settled old store | the move |
| Nothing | a new store in the group |

If a container was already tried in this process, nothing is moved or removed: a failed container may still have the files open.

**The move** (`StoreMover`) needs free space for 2 x the store size, at least 50 MB. It copies the main file, the `-wal` and the state file into `Store.incoming-<id>`, compares them byte by byte, sets the protection class, forces them to
disk and renames the folder to `Store`. The rename is the only switch. The old store is only read. A move that cannot be done (no lock after 2 s, no space, a failed copy) never blocks: the app opens the old store and tries again in
the next process.

**The lock** (`StoreLock`, `flock` on `store.lock`): the app takes it exclusively (`ExclusiveStoreAccess`) for the move, the first store, and whenever `needsExclusiveAccess()` says that the open may change files: a journal, a failure
marker, a pending migration or an unreadable state file. One hold covers the move and a migration after it. An ordinary launch takes none, and a launch that stays at the old place needs none, because no widget reads there. After a failed move it still holds the lock until the open ends. The coordinator and `StoreRollback` refuse a backup, a migration, a restore and a rollback
without it. While the old store can be opened instead, the app waits 2 s for the lock; otherwise 5 s, and then it shows "Your history is in use" with Try Again. It also tries again when it returns to the foreground. The wait does not block the main thread. End a hold
with `release()` in a `defer`, and never delete `store.lock`: two processes could then lock two different files.

**The marker** (`StoreReadyMarker`) says "ready, schema N". The app removes it under the lock before it changes files, and writes it after a successful open if it does not already say the same. Without it Drinks by Day asks to open the app.

**The receipt** (`StoreMoveReceipt`) says that the store is in the group, as `moved` or `created`, and what happened to the old one. It is written only after the store is safely on disk, because a receipt without a store blocks the app.
An unreadable one counts as existing and is never replaced.

**The end of the old store** (`StoreMoveFollowUp`, rule in `OldStoreRetention`):
- Before the first open the old and the new files are compared byte by byte, and after it the numbers of drinks, templates and profiles. Equal numbers confirm the move.
- The app removes the old store 3 days after the confirmation, once two later launches have opened the new store, if the old files did not change (`StoreFingerprint`: size and modification time).
- A changed old store becomes a recovered copy. An older build can change it; restoring an iPhone backup can change the file times, which gives a copy without need. Without a confirmation the old store stays until Delete Data.
- Each way first writes its intent to the receipt, so the next launch finishes what a kill cut off. Delete Data uses the same intent (`OldStoreRemoval`) and removes the old store also without a confirmation, but only when the open
  store is the one in the group. A process that ends between the save of the delete and that first step leaves the old store without the intent (accepted).

**Protection class:** every open in the group ends with `FileProtection.apply`: the store folder, all store files, the state file, the lock and the marker get `completeUntilFirstUserAuthentication`. It is the last step,
because an atomic write makes a new file. Before the repair it reads the classes and logs each wrong one; `RollbackGate.wrongClasses` keeps them in memory for the Developer part of Settings. The Simulator does not report classes, so only an iPhone can prove this.

**Background tasks** (`BackgroundTaskProviding` in `Services/`): iOS ends a suspended app that holds a file lock in an App Group (`0xdead10cc`). Besides the open, a task covers the first work of the shell, and one the time from `.inactive` until
2 s after the app is in the background (`SceneBackgroundTask`), for the automatic save of SwiftData and the refresh of the widgets.

**UI tests:** `-dp_uitest_store_move <seed|keep|busy>` runs the real placement and pipeline over files in the temporary folder.

### Store-open safety net (Phase 14)

Phase 14 replaced the automatic move-aside with a pipeline that diagnoses but never sets the
store aside ([ADR-0017](decisions/0017-store-recovery-safety-net.md), decisions 1, 3 and 6 amended by ADR-0025; REC-01 to REC-06, REC-11,
REC-15, REC-16). All types live in `Domain/Persistence/` unless noted.

- **Pipeline** (`StoreOpenCoordinator`, every seam injected through `StoreOpenEnvironment`;
  `production(...)` wires the system, tests pass private roots and scripted seams):
  1. Protected-data check: while protected data is unavailable nothing is read or written
     (`locked`).
  2. State load: one atomic JSON file next to the store (`StoreStateFile`, `StoreState`): schema
     marker (`appSchema` from `MigrationPlan.schemas.last` plus the `Z_METADATA` digest),
     migration journal, failure marker. An unreadable state file with no live store, while a backup
     or recovery folder still holds files, stops here as `unknown`: the file may have named an
     unfinished rollback, and an open would show an empty app. No file is touched. A journal or a failure marker
     without a live store, outside a rollback, stops as `unknown` too, but only after the block checks of step 4: a `migrationFailed`
     marker of the same build gives `cannotOpenWithThisVersion` without Try Again, and a used `outOfSpace` retry gives `lowSpace`.
  3. A `rollingBack` journal left by an earlier process is finished first (restore, then report).
  4. Block checks: a `migrationFailed` marker blocks the same build without any file action; an
     `outOfSpace` marker allows one retry per build. Builds are told apart by `BuildIdentity`
     (`CFBundleVersion` plus the executable's modification time).
  5. Pending check (`StoreState.pendingReason`, digest read by `QuiescentStoreReader`): no
     marker, another schema name, another digest, or unreadable metadata means a migration may
     run. A false positive costs one extra backup.
  6. Free-space preflight (`StoragePreflight`): max(4.5 x store size, 50 MB) free, read through
     `StorageCapacityService`; an unreadable value proceeds.
  7. Verified backup (`PreMigrationBackup`): copy the file set into `PreMigrationBackups/.incoming-*`,
     check sizes and a read-only `quick_check`, rename to `<fromSchema>/`, then remove the older
     folder (single latest copy, D-18). While the state file is unreadable no existing backup is
     replaced or removed: an identical one is reused, otherwise the copy gets its own folder. The
     next migration with a readable state goes back to one copy, so until then the disk use can be
     above the REC-16 bound. A failed copy stops before the open (`lowSpace`, `locked`
     when protected data went away, a corrupt source, otherwise `unknown`).
  8. Journal write, then the plain `openContainer` (`ModelContainer` with `MigrationPlan`).
- **A process killed inside a migration** ([ADR-0021](decisions/0021-process-killed-inside-a-migration.md),
  `StoreOpenCoordinator+Killed`): a leftover `opening` journal of the same build, with a store that carries neither the schema it
  started from nor the current one, restores the backup before the first open of the process. The half-migrated files become
  evidence, no failure marker is written, and the launch goes on with step 5. The journal field `processWasKilled` lets a later
  launch finish a restore that was itself cut off. Any other leftover `opening` journal opens the store without a new backup.
- **Success** writes the schema marker, clears the journal and any failure marker in one save,
  then prunes evidence from other builds (`RecoveryRetention`).
- **Failure without a journal** is classified only (`StoreDiagnosis` over read-only `StoreProbe`
  reports, protected data read before and after the probes): locked, corrupt (header, quick-check
  or truncation evidence), cannot open with this version, or unknown. No file is touched.
- **Failure with a journal** is decided from the files, never from the thrown error (every
  failed open and failed migration stage surfaces as `loadIssueModelContainer`, 12-ERROR-SHAPES):
  - A live set byte-identical to the backup is never moved: a newer store is only reported; any
    other error writes a failure marker (`migrationFailed`, or `outOfSpace` when free space after
    the attempt is below the preflight bound).
  - A changed set is rolled back by `StoreRollback`: older evidence removed, the live set moved
    into `RecoveredStores/<name>/` with manifest `evidence`, journal `rollingBack`, marker
    written. The restore of the backup waits for the next process (a failed container may still
    hold SQLite handles). Every step is resumable after a kill, and at most one restructuring runs
    per process (`RollbackGate`).
  - Completed-migration guard: a store whose digest already equals the current schema digest
    (`CurrentSchemaDigest`, from a scratch store) is not rolled back, unless the plan's last stage
    is `.custom`: its `didMigrate` runs after the metadata names the new schema (measured on
    iOS 27.2, plan 14-05), so a throw there must still be rolled back
    (`StoreOpenEnvironment.lastStageIsCustom`).
- **Errors and retry policy**: the coordinator throws only the typed `StartupError` (variant,
  privacy-safe `StartupDiagnostics`, store URL for Save a copy). Per class (D-06):

  | Class | Automatic retry | Manual Retry |
  |---|---|---|
  | Locked | when protected data becomes available | yes |
  | Low space | on return to the foreground | yes |
  | Store in use (the lock is not free) | on return to the foreground | yes |
  | Failed migration | never in the same build; on the first launch of a new build | no |
  | Proven corrupt | no | yes |
  | Cannot open with this version | no | yes |
  | Unknown | no | yes |

- **Screen**: `ContainerLoader` (`Features/Shell/`) maps the error to `StartupErrorScreenModel`;
  `StartupErrorView` is a pure renderer of that model, so its later visual redesign touches
  nothing else. The screen is functional only for now (visual design deferred by the owner).
  Corrupt stores offer Save a copy to Files (`StoreCopyExport`); Share Diagnostic Details is on every
  screen except the locked one, which has only Try Again. Email the Developer is on the screens for a corrupt store, a store that this version
  cannot open and an unknown error, not on those for low space and a store in use. Check for update appears once an App Store ID constant
  is set. The screen does not show the diagnostics text itself (open, see `.planning/codebase/CONCERNS.md`).
- **Blocked before the open**: a launch that stops in the placement or at the lock shows the same screen as `unknown`, except for a lock in use and a locked iPhone, which have their own; only the line `blocked-step` of the diagnostics names the step
  (`StartupDiagnostics.BlockedStep`).
- **Services adapters** (protocol plus `@MainActor` type in `Services/`): `ProtectedDataService`
  (`UIApplication.isProtectedDataAvailable` and the protected-data-available message),
  `StorageCapacityService` (`volumeAvailableCapacityForImportantUsage`), `PasteboardService`
  (`UIPasteboard` for Copy address).
- **Retention (REC-11 rule)**: each recovery folder has a `manifest.json` with kind `evidence` or
  `snapshot`; a folder without one is a pending `snapshot`. Evidence is not user data: only the
  latest is kept and it is deleted after the first successful open on another build. A snapshot is
  never deleted automatically before the user has handled it. A restore, a complete export and
  Dismiss each write `handledAt` again; the copy is deleted at the first successful open after 30
  days from the last one. There is no count-based trim.
- **Disk bound (REC-16)**: `StoreDiskUsageTests` measures on real files that peak extra disk use
  during a migration and repeated new-build retries stays within 4.5 x the store size, and
  persistent extra use within 3 x (one backup plus one evidence folder, which holds the migrated
  store with its `-wal`). While the old store of the move still exists, the bounds are 5.5 x and 4 x (owner, 2027-01-01; measured 5.4 x and 3.6 x), so a change
  that adds a copy has to measure again. The free-space check before a migration stays at 4.5 x, because it runs after the move. The meter counts files under the store directory only, sampled every
  2 ms and after every file operation; files written elsewhere (the container `tmp/`, SQLite temp
  files) and growth shorter than one sample are not counted. The bounds hold for a store that is
  closed when a launch starts and when its files move. SwiftData may close it a little later, so the
  tests wait for that (`StoreHandles`). A store that starts with a filled `-wal` (after the app was
  killed), or that is still open when a failed migration is moved away, can use about 1 x more.
- **Late close during a rollback**: the app moves the files of a failed migration at once, also when
  SQLite still has them open. `StoreOpenDuringRollbackTests` holds the store open on purpose and checks
  that the evidence, the backup and the restored store keep every drink. This covers connections of the
  app's own process only; `StoreLock` keeps the widget away from the files.

### Recovered data (Phase 15)

A copy in `RecoveredStores/` that an older version set aside can be read, compared, restored,
exported, dismissed and deleted ([ADR-0018](decisions/0018-restore-policy-and-missing-profile.md),
REC-07 to REC-10). The original files are never opened: reading works on a scratch copy.

- **Reading** (`Domain/Persistence/Recovery/`):
  - `RecoveredCopyCatalog` lists the copies from folder names, manifests and the existence of the
    main file. It leaves out evidence. It also marks a copy as handled and deletes one. A path is
    built only from a listed id.
  - `RecoveredCopyReader` copies the file set into a `RecoveredScratch` folder in `tmp/`, opens the
    copy with the production migration plan, reads all records and removes the folder.
    `RecoveredScratch.sweep` removes the folders of ended processes at launch.
  - `RecoveredCopyLoader` writes a `RecoveredReadMarker` before a read and clears it after. A
    marker that is still there at the next launch means that the read ended the process, so the
    copy is shown as unreadable and not read again. When the user ended the app during a read this
    is a false positive; Try Again reads the copy and clears the marker.
- **Values** (`Domain/DataTransfer/`): `RecoveredRecords` holds the drinks, templates and profile
  of a copy without any store detail. Rows without a usable stored `uuid` get one derived from their
  content: a store of the first schema, and rows that share one `uuid` and clock
  ([ADR-0019](decisions/0019-shared-uuid-in-a-recovered-copy.md)). A JSON file gives the same value (`init(bundle:)`), so the
  comparison, the restore and the screen do not depend on the source.
- **Restore**: `MergePlan.make(records:current:)` is the one function behind the preview and the
  restore. `RestoreMerge.apply` makes the plan again on freshly fetched data, inserts only what is
  missing, saves once and rolls back on an error, all without a suspension point. It never changes
  a current record. `DataImporter` keeps its other rule (`docs/domain.md`, "Restore rule").
- **Model**: `RecoveredDataModel` (`Features/Recovery/`, `@MainActor @Observable`) holds the state
  of every copy. `RootShellView` creates it, starts it from a `.task` after the first frame and
  passes it on as `\.recoveredData` through `ShellEnvironment`. It reads the copies one after
  another off the main actor and keeps the records in memory only. It owns a running restore, so
  leaving the screen does not stop it. While one operation of a copy runs, it refuses every other
  one. `suspend()` stops it for Delete Data: nothing new starts, and it returns when nothing runs
  any more. A running read or restore ends first, and a running Health write ends at the next drink.
  `resume(dataWasDeleted:)` goes on afterwards; after a delete it forgets the old copies and lists what
  is left. While it is suspended, the screen of a copy is disabled.
- **Screen**: `RecoveredDataView(id:)` connects the model with views that take plain values:
  `RecoveredDataForm` (preview or summary, actions) and `RecoveredUnreadableView`.
- **Ways to the screen**: `RecoveredDataSection` in Settings and `RecoveredDataCard`, the first card on
  Today. The card shows while a copy is unhandled, with or without a profile. It opens the copy, or
  `RecoveredDataListView` when there are several.
- **Navigation**: rows and card push a `RecoveredDataRoute` value (`copy(id)` or `list`), and the route
  maps the value to its screen. Rule: the `navigationDestination(for:)` stands outside the row or the
  card, on the `Form` of Settings and on the `ScrollView` of Today. Handling a copy removes the row or
  the card, and the pushed screen must stay. The list closes itself when every copy is handled, the
  list is on the screen and no copy screen is open (`visibleScreens`), so a cancelled swipe back keeps
  the last summary.
- **Apple Health after a restore**: `RecoveredHealthSection` asks under the summary
  (`RecoveredHealthState`, `RecoveredDataModel+Health`). It asks only when Write to Apple Health is on,
  the permission exists and the restore added a drink with alcohol. Nothing is written before the tap;
  Not Now and leaving the screen are a no. A change of the tab is not leaving: the question stays until a
  new screen of the copy opens. The state holds uuids only, and the write reads the drinks
  again. It goes through `HealthService.backfill`, which reuses an existing sample of the same drink, so
  Try Again makes no duplicate. A running write survives the end of the screen. Delete Recovered Data
  waits for it, and Delete Data stops it at the next drink.
- **UI tests**: `-dp_uitest_recovery` builds synthetic copies in a temporary folder. Under
  `-dp_uitest` the model and Delete Data always use that folder, never the one of the app.
  `-dp_uitest_recovery_health_failure YES` lets the first write of the UI-test Health store fail.

### Record identity, singleton, de-dup (plan-0023 Phase A)

CloudKit forbids `@Attribute(.unique)` and can deliver a logical record twice, so
identity and uniqueness moved into app code:

- `ConsumptionEvent` / `DrinkTemplate` carry a stable `uuid` (not unique) and a
  `modifiedDate` LWW clock; `UserProfile` carries `modifiedDate` (its identity is
  the singleton `id`).
- `UserProfileStore` (`Domain/Persistence/`) enforces the single-profile invariant
  the dropped `.unique` used to: it only removes duplicates, keeping the newest
  `modifiedDate`. It never creates a profile (15 D-15): no profile is a valid state.
- `RecordDeduplicator` runs a launch (Phase A) / post-sync (Phase B) **sweep**:
  group by `uuid`, keep newest `modifiedDate`, delete the rest; plus an insert-time
  `ensureUniqueIdentity` guard. Two or more rows with one `uuid` and the 1970 default clock come from an interrupted
  first migration: each gets its own `uuid` and clock and none is deleted (ADR-0021).
- The sweep, the insert-time guard and the profile de-dup read through `PersistenceFetch`
  (`Domain/Persistence/`). A failed fetch is logged once at error level (model type, error
  domain and error code only, never record values) and treated as an empty result. Equal
  `modifiedDate` stamps keep the first record the store returns, which is not a deterministic
  cross-device tie-break; clock skew between devices is accepted per ADR-0010.
- Import is an identity-based **upsert** with LWW (events/templates); the profile
  is restored unconditionally on manual import. Export/import carry `uuid` +
  `modifiedDate` (optional, back-compatible) and now include `DrinkTemplate`.
- **CloudKit itself stays OFF** (Phase B: provision container + entitlements +
  `cloudKitDatabase: .private(…)` — one-way, separately approved). See
  [ADR-0010](decisions/0010-cloudkit-ready-identity-and-lww.md).

### Persistence test foundation (Phase 12)

`drinkpulseTests/Domain/Persistence/` holds the test foundation that the store
recovery (Phase 14) and every new schema version rely on. All of it lives in the
test target, except `StoreMetadataReader`; no production file changed in Phase 12.

- **Store-failure fixtures**: `StoreFailureFixture.with(_:_:)` builds a store for each
  of eight `StoreFailureCategory` cases (garbage, empty, truncated, unreadable,
  readOnlyDirectory, unknownModelVersion, storeNewerThanApp, mainWithoutWal) in its own
  temporary directory and removes it afterwards, also when the test body throws (file
  permissions are restored first). Phase 14 classifier tests reuse it.
  `StoreMetadataReader` is a read-only `SQLite3` probe (`SQLITE_OPEN_READONLY`, return
  codes only) and a `Z_METADATA` reader. Phase 14 moved it into
  `Domain/Persistence/`; its tests stay here.
- **Error-shape tripwires**: `StoreErrorShapeTests` hard-pins the open outcome of every
  fixture category (the `SwiftDataError` case, domain, code, empty `userInfo`, no
  underlying error, or the opened event count), and `StoreProbeCharacterizationTests`
  pins the read-only probe return codes. A changed shape after an iOS update fails with
  a message that points at the Phase 14 classifier. The measured values are mirrored
  for planners in
  [12-ERROR-SHAPES.md](../.planning/phases/12-test-foundation-and-error-characterization/12-ERROR-SHAPES.md).
  The tests are the source of truth; update the table together with them. The table is
  deliberately not copied here, so it cannot drift.
- **Golden schema table**: `GoldenSchemaTable` holds two fingerprints for every shipped
  schema in `MigrationPlan.schemas`: a canonical structural text built from the public
  SwiftData `Schema` API, and the `Z_METADATA` entity hashes plus digest of a fresh
  store. A structural difference fails as "you AMENDED a shipped schema"; a hash-only
  difference with an unchanged structure fails as an OS/SwiftData hash change. Rows are
  Swift constants pasted by hand from a failure message. Never regenerate a row because
  the structure changed: a structural change needs a new schema version. `SchemaV7` is
  pinned against the live model classes until the next version (planned: `SchemaV8`, the index of
  Phase 17) freezes it as a nested snapshot.
- **Per-property migration coverage**: `MigrationPropertyCoverage` registers a
  disposition (preserved, renamed or dropped) for every stored property of every
  shipped version, and names the properties that a stage fills with a default. A seeded store from each of
  SchemaV1 to SchemaV7 migrates under the
  production `MigrationPlan`, and every live stored property is asserted. The guard
  fails on an unregistered property, a registry entry the schema lacks, a disposition
  the live schema contradicts, a seed equal to its default, or a property no test
  checked. A new `SchemaV8` must add its own registry entry.
- **No Core Data (D-01)**: tests use only `SQLite3` and the public SwiftData `Schema`
  API, the same tools the Phase 14 classifier will use. No Core Data type is used in
  production or in tests.

## Data transfer (backup / restore)

`Domain/DataTransfer/` contains the manual JSON backup/restore layer:

- `ExportBundle` — versioned container (`version: Int`). **v1**: events only.
  **v2**: events + optional `ProfileRecord` + optional `[TemplateRecord]`. Import must support both versions;
  future unknown versions throw `ImportError.unsupportedVersion`.
- `ExportRecord` — one drink. Carries its time zone under the optional key `timeZone` (plan 0055). `importData`, `importCSV` and
  `RestoreMerge.apply` have a last parameter `zone`, the zone of the phone by default, for records without one; the rules are in
  `docs/domain.md` ("Version compatibility", "Restore rule").
- `TemplateRecord` — one template, hidden or not, with price, currency and notes as optional keys (plan 0057). The link of a drink to its
  template is not exported.
- `ProfileRecord` — `Codable` mirror of `UserProfile`'s stored fields (no SwiftData
  dependency). Deserialized and applied to the live profile via `apply(to:)`.
- `BackupExport` — snapshot of events + templates + optional profile. Mapping to value
  records is cheap and eager; the JSON encode is deferred to `encoded()`. `init(records:)` makes
  the backup file of a recovered copy, with its own file name (`drinkpulse-recovered-…`).
- `BackupDocument` — `FileDocument` wrapping a `BackupExport`, used by the
  Settings export row via SwiftUI's `.fileExporter`. `fileWrapper` calls
  `encoded()` and SwiftUI runs it **off the main actor** when the user picks a
  save destination, so the export tap never blocks the UI and full history hits
  disk only on an actual save. `.fileExporter`'s `onCompletion` gives a real
  success/failure result, which drives the "Export complete" confirmation
  (`ShareLink` offers no such callback). Pure SwiftUI — no UIKit.
- `DataImporter` — decodes v1 or v2 bundles, deduplicates events and templates, and upserts the
  profile (overwrite-in-place if one exists, insert if none). Typed `ImportError`
  cases are propagated to the UI — no silent swallowing.
- `ImportValidation` — the limits both importers check before storing a value
  (`docs/domain.md`, "Import limits"). A rejected drink or template counts as failed in the result alert.
- `RecoveredRecords`, `CurrentData`, `MergePlan`, `RestoreMerge` — the restore of a recovered copy;
  see "Recovered data (Phase 15)".

## Sync

CloudKit sync is planned and not enabled. The app has no iCloud/CloudKit
entitlement (`drinkpulse.entitlements` carries only the HealthKit keys and the App Group) and no
provisioned container, so all data stays in the on-device SwiftData store.

The schema and app-level identity are already CloudKit-ready (see "Record
identity, singleton, de-dup" above and
[ADR-0010](decisions/0010-cloudkit-ready-identity-and-lww.md)). Enabling sync
is Phase B: provision the container and entitlements, then select it in the
production `ModelConfiguration`. That step is one-way and needs separate owner
approval. When enabled it will use SwiftData's built-in CloudKit integration
only, with no custom sync code. Conflict resolution is planned to be left to
SwiftData's default last-write-wins.

`StoreBootstrap.productionConfiguration` sets `cloudKitDatabase: .automatic`, the
default, which per the SwiftData documentation
(`ModelConfiguration.CloudKitDatabase.automatic`) enables managed CloudKit sync
using the primary container from the app's entitlements, so sync stays off only
because the entitlements file has no CloudKit container.
