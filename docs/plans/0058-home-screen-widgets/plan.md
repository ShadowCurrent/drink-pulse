# 0058 — Home Screen Widgets Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development with superpowers:test-driven-development to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Status**: in-progress
**Size**: medium
**Created**: 2027-01-01
**Frozen**: 2027-01-01

**Goal:** A Today widget in three sizes that shows the numbers of the Today screen and opens Add Drink.

**Architecture:** The app builds a `WidgetSummary` for 30 days with the existing `DashboardViewModel` and writes it as one file to an App Group. The widget extension reads the file, makes one timeline entry per day and draws it. The SwiftData store stays in the app container.

**Tech Stack:** Swift 6, SwiftUI, WidgetKit, SwiftData, Swift Charts, Swift Testing (unit), XCTest (UI). iOS 27.0, Xcode 27.3.

**Spec:** [design.md](design.md), approved 2027-01-01. Read it with this plan.

## How to run this plan

- New session. The owner chose the Superpowers workflow of plan 0057 (2027-01-01) and with it the agents: a fresh implementer per task, a fresh reviewer after each, one fresh reviewer for the whole branch at the end. Agents: Opus, effort never above high.
- The tasks depend on each other: one implementer at a time, in the main checkout.
- Create the branch `plan-0058-home-screen-widgets` from `widgets-prototype`, which holds the extension target. Set the status to in-progress, add `Frozen:`, create `execution.md`, update `INDEX.md`.
- The main session writes `execution.md` and `docs/`; agents report their entries. Chat is in Polish, files in English.

## Global Constraints

- `AGENTS.md` wins over this plan and over every skill. Read a source file in full before changing it.
- App Group: `group.com.haniewicz.drinkpulse`, for the summary file only. Widget kind: `TodayWidget`. Link: `drinkpulse://add-drink`.
- The App Group entitlement is added in Task 3 only, never before Task 1 is reviewed and committed.
- No change to `DashboardViewModel`, `AlcoholFreeDayRule`, `RiskLevel`, `AlcoholUnit` or any other calculation. If one seems necessary, stop and ask the owner.
- No change of an `@Model`. No UIKit. No network.
- Apple documentation (Xcode MCP `DocumentationSearch`) before using or changing an Apple API; report source, availability and reason.
- Xcode MCP for builds and tests, iPhone 18 Pro simulator only, never the physical iPhone. Never the full suite; at most one UI class per run.
- Strings: `String(localized:)`, English, in `drinkpulse/Localizable.xcstrings`, which both targets share. Use the keys of Task 5.
- No force-unwraps or `try!` in production code, no file header comments, at most 300 lines per Swift file (`RootShellView.swift` has 296 now), a preview for every view, zero build warnings.
- Log counts and error types only, never an amount or a date.
- Commits are local, start with `[plan-0058]`, no AI attribution. Never push.

## Review Focus

1. **An existing history when the App Group appears.** The store opens at the old path with every drink. Tasks 1 and 3.
2. **The app is not opened over midnight, a week or a month boundary.** The widget shows what Today would show then. Task 2.
3. **Thousands of drinks.** Saving a drink does not become slower for the user. Tasks 2 and 4.
4. **The file is missing, damaged or from another version.** The widget asks to open the app; it never shows 0 as if nothing was logged. Task 3.
5. **A drink is logged and the app is left at once.** The file is up to date. Task 4.

## Files

| File | Responsibility |
|------|----------------|
| `drinkpulse/Domain/Persistence/StoreBootstrap.swift` | opts out of the group container |
| `drinkpulse/Domain/Widget/WidgetSummary.swift` (both targets) | the values of the file, and which day is shown when |
| `drinkpulse/Domain/Widget/WidgetSummaryFile.swift` (both targets) | reading, writing and removing the file |
| `drinkpulse/Domain/Widget/WidgetLink.swift` (both targets) | the Add Drink URL |
| `drinkpulse/Features/Dashboard/WidgetSummaryBuilder.swift` | summary from drinks and profile, through `DashboardViewModel` |
| `drinkpulse/Services/WidgetSummaryService.swift` | writes when something changed, reloads the widget |
| `drinkpulse/Features/Shell/WidgetSummaryRefresh.swift` | the one place that listens |
| `DrinkPulseWidgets/` | provider and views; `SampleState.swift` goes away |

"Both targets" means: added to the exception set `Exceptions for "drinkpulse" folder in "DrinkPulseWidgetsExtension" target` in `project.pbxproj`, like `Domain/RiskLevel.swift`.

---

### Task 1: The store stays in the app container

**Files:**
- Modify: `drinkpulse/Domain/Persistence/StoreBootstrap.swift` (`productionConfiguration`)
- Test: `drinkpulseTests/Domain/Persistence/StoreBootstrapTests+Location.swift` (create)

**Interfaces — produces:** `StoreBootstrap.productionConfiguration(schema:)`, unchanged signature, now with `groupContainer: .none`. `cloudKitDatabase` is not touched.

- [ ] **Step 1: Write the tests.**

```swift
@Test func productionStore_isInApplicationSupport() {
    let configuration = StoreBootstrap.productionConfiguration(schema: MigrationFixtures.liveSchema())
    #expect(configuration.url.standardizedFileURL
        == URL.applicationSupportDirectory.appending(path: "default.store").standardizedFileURL)
}
@Test func productionStore_usesNoAppGroup() {
    let configuration = StoreBootstrap.productionConfiguration(schema: MigrationFixtures.liveSchema())
    #expect(configuration.groupAppContainerIdentifier == nil)
}
```

- [ ] **Step 2: Run them on the unchanged code.** Expected: both pass. They record the location of today; no entitlement exists yet. If the first fails, stop: the path in this plan is wrong.
- [ ] **Step 3: Add `groupContainer: .none`**, with a comment that says why it must stay.
- [ ] **Step 4: Prove that the tests can fail.** In a throwaway git worktree, with `xcodebuild` and a new iPhone 18 Pro simulator: add the App Group entitlement to the app and remove `.none`. Expected: at least one of the two tests fails. Put `.none` back there: both pass. Delete the worktree and that simulator. If neither test fails, stop and report: the protection is unproven.
- [ ] **Step 5: Run** `StoreBootstrapTests`, `RecoveredCopyCatalogTests`, `StoreOpenCoordinatorTests`, `StoreOpenCoordinatorEndToEndTests`. Expected: all pass.
- [ ] **Step 6: Commit** `[plan-0058] keep the store out of app groups`. The review of this task is about data safety only.

---

### Task 2: Summary and builder

**Files:**
- Create: `drinkpulse/Domain/Widget/WidgetSummary.swift`, `drinkpulse/Features/Dashboard/WidgetSummaryBuilder.swift`
- Test: `drinkpulseTests/Domain/Widget/WidgetSummaryTests.swift`, `drinkpulseTests/Features/Dashboard/WidgetSummaryBuilderTests.swift`

**Interfaces — produces:**

```swift
nonisolated struct WidgetSummary: Codable, Equatable, Sendable {
    static let currentVersion = 1
    static let dayCount = 30
    var version: Int
    var days: [Day]                      // ascending, one per calendar day

    struct Amount: Codable, Equatable, Sendable {
        var text: String                 // "20 g", formatted by the app
        var limitText: String?           // "24 g"; nil without a profile
        var fraction: Double?            // of the limit, exact; nil without a profile
    }
    struct Bar: Codable, Equatable, Sendable {
        var label: String                // very short weekday, "M"
        var height: Double               // 0...1 of the chart's top
        var fraction: Double?            // of the daily limit
        var hasAlcohol: Bool
        var isFuture: Bool
    }
    struct Day: Codable, Equatable, Sendable {
        var start: Date                  // start of the day
        var end: Date                    // start of the next day
        var today: Amount
        var sevenDays: Amount
        var week: [Bar]                  // always 7
        var limitHeight: Double?         // 0...1, the dashed line
        var streakDays: Int
        var alcoholFreeDaysThisMonth: Int
    }

    /// The days to show from `now` on; empty when the last day is over.
    func days(from now: Date) -> [Day]
}

@MainActor enum WidgetSummaryBuilder {
    static func summary(events: [ConsumptionEvent], profile: UserProfile?, now: Date, calendar: Calendar) -> WidgetSummary
    /// The drinks that can change a value of the 30 days.
    static func relevant(_ events: [ConsumptionEvent], now: Date, calendar: Calendar) -> [ConsumptionEvent]
}
```

- Sources in `DashboardViewModel`: today `todayGrams` / `effectiveDailyLimitGrams`, seven days `sevenDayGrams` / `weeklyLimitGrams`, text `formattedAlcohol`, bars `weekBarData` and `weekChartMax`, streak `currentStreakDays`, month `soberDaysThisMonth`. The first day uses `now`, every later day its own start.
- `relevant` exists because the view model walks all drinks several times per day. It keeps: drinks from 45 days before today on; the earliest drink and all within `Calendar.zoneMargin` after it (they set the first counted day); the last drink with alcohol before the 45 days and all within `Calendar.zoneMargin` before it (they end the streak). `summary` calls it first.

- [ ] **Step 1: Write the failing tests.** Fixed dates and zones from `TestZone`, in-memory container as in `DashboardViewModelTests`.

```swift
// WidgetSummaryTests
days_startWithTheDayThatContainsNow          // 30 days, now = day 3 at 12:00 → 28 days, first is day 3
days_atMidnight_startWithTheNewDay           // now == days[1].start → first is days[1]
days_afterTheLastDay_areEmpty                // now == days[29].end → []
days_beforeTheFirstDay_areEmpty              // the clock was set back
encodingAndDecoding_keepsEveryValue

// WidgetSummaryBuilderTests
summary_hasThirtyConsecutiveDays             // days[i].end == days[i + 1].start
summary_everyDay_matchesTheTodayScreen       // for each day: a DashboardViewModel with all drinks and that `now` gives the same texts, fractions, streak and month
summary_dayAfterADrink_startsAtZero          // 20 g today: days[0].today.text == "20 g", days[1].today.text == "0 g", days[1].streakDays == 0, days[2].streakDays == 1
summary_drinkLeavesTheSevenDays              // days[6].sevenDays.text == "20 g", days[7].sevenDays.text == "0 g"
summary_newWeek_hasEmptyBars
summary_newMonth_countsTheMonthAgain
summary_withoutProfile_hasNoLimits           // limitText, fraction and limitHeight nil; text in g
summary_standardDrinksAndUKUnits_useTheAppText // parameterized: text == vm.formattedAlcohol(...)
summary_drinkDatedTomorrow_countsAsInTheApp  // sevenDays at once, bar and today from tomorrow on
summary_acrossSpringDST_hasNoGapAndNoDouble  // Europe/Warsaw and America/Santiago
summary_overLimit_keepsTheExactFraction      // 44 g of 24 g
summary_withoutDrinks_isZeroEverywhere
relevant_givesTheSameSummaryAsAllDrinks      // drinks 400 and 399 days ago (one 0 %), the last alcohol 90 days ago, several this week; compared with the view model on all drinks
relevant_dropsOldDrinks                      // 5000 drinks over 5 years → fewer than 400
```

- [ ] **Step 2: Run** both classes. Expected: they fail, because the types do not exist.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** both classes and the `DashboardViewModelTests`. Expected: all pass.
- [ ] **Step 5: Measure** `summary` with 5000 drinks over 5 years in the simulator (Debug) and report the time. Above 100 ms: stop and report; do not move the work to another actor without a decision, because the models belong to the main actor.
- [ ] **Step 6: Commit** `[plan-0058] build the widget summary from the Today numbers`.

---

### Task 3: App Group and summary file

**Files:**
- Create: `drinkpulse/Domain/Widget/WidgetSummaryFile.swift`, `DrinkPulseWidgets/DrinkPulseWidgets.entitlements`
- Modify: `drinkpulse/drinkpulse.entitlements`, `drinkpulse.xcodeproj/project.pbxproj` (`CODE_SIGN_ENTITLEMENTS` of the extension; exception set)
- Test: `drinkpulseTests/Domain/Widget/WidgetSummaryFileTests.swift`

**Interfaces — produces:**

```swift
nonisolated struct WidgetSummaryFile: Sendable {
    static let appGroupID = "group.com.haniewicz.drinkpulse"
    enum ReadResult: Equatable { case summary(WidgetSummary), missing, unreadable }
    let url: URL
    init(url: URL)
    /// Nil when the App Group container is not available.
    static func shared() -> WidgetSummaryFile?      // <container>/widget-summary.json
    func read() -> ReadResult                       // damaged or another version: .missing; cannot be opened: .unreadable
    func write(_ summary: WidgetSummary) throws     // .atomic + .completeFileProtection, excluded from backup
    func remove() throws                            // no error when there is no file
}
```

- Entitlements: both targets get `com.apple.security.application-groups` with this one group. Only the extension gets `com.apple.developer.default-data-protection` = `NSFileProtectionComplete`.

- [ ] **Step 1: Confirm that Task 1 is committed and reviewed.**
- [ ] **Step 2: Write the failing tests**, in a temporary folder.

```swift
writeThenRead_returnsTheSummary
write_replacesTheOldFile
write_excludesTheFileFromBackup_alsoTheSecondTime   // an atomic write makes a new file
write_intoAMissingFolder_throws
read_withoutAFile_isMissing
read_damagedFile_isMissing                          // "{" and an empty file
read_otherVersion_isMissing                         // version 2
read_fileThatCannotBeOpened_isUnreadable            // permissions 000
remove_deletesTheFile_andIsFineWithoutOne
file_holdsNoNamesNotesPricesOrDrinkTimes            // drink with name, note and price → none of them in the JSON text
shared_isInTheAppGroup                              // proves the entitlement of the app
```

- [ ] **Step 3: Run** the class. Expected: it fails, because the type does not exist.
- [ ] **Step 4: Implement, and add the entitlements.**
- [ ] **Step 5: Run** the class and `StoreBootstrapTests` with `+Location`. Expected: all pass, now **with** the entitlement.
- [ ] **Step 6: Check an existing history.** On a new iPhone 18 Pro simulator: install the build of Task 2, finish onboarding, log two drinks. Install the build of this task over it. Expected: both drinks are there, `default.store` is in Application Support of the app, and the App Group folder holds no `.store` file. Record the `find` output in `execution.md`. Otherwise stop. Delete the simulator.
- [ ] **Step 7: Commit** `[plan-0058] add the app group and the summary file`.

---

### Task 4: Keep the file up to date

**Files:**
- Create: `drinkpulse/Services/WidgetSummaryService.swift`, `drinkpulse/Features/Shell/WidgetSummaryRefresh.swift`
- Modify: `drinkpulse/Features/Shell/RootShellView.swift` (one modifier)
- Test: `drinkpulseTests/Services/WidgetSummaryServiceTests.swift`, `drinkpulseTests/Services/FakeWidgetReloader.swift`

**Interfaces — consumes:** Tasks 2 and 3. **Produces:**

```swift
@MainActor protocol WidgetReloading { func reload() }
struct SystemWidgetReloader: WidgetReloading { }    // WidgetCenter.shared.reloadTimelines(ofKind: "TodayWidget")

@MainActor final class WidgetSummaryService {
    init(file: WidgetSummaryFile?, reloader: any WidgetReloading, delay: Duration = .milliseconds(300))
    /// Under `UITestSeed.isActive` without a file, so a UI test never changes the widget of the simulator.
    static func live() -> WidgetSummaryService
    /// Coalesces calls: one `refresh` after `delay`.
    func scheduleRefresh(context: ModelContext, onboardingDone: @escaping () -> Bool, dates: DateSource)
    /// At once; cancels a scheduled one. Not onboarded: removes the file.
    func refresh(context: ModelContext, onboardingDone: Bool, dates: DateSource)
}

extension View { func refreshesWidgetSummary() -> some View }
```

- `refresh` compares with the last summary written by this service, or with the file on the first call. Equal: no write, no reload. After a failed write or fetch: log the error type, keep the old file, try again with the next call.
- Triggers in `WidgetSummaryRefresh`: appearing (after `ShellStartup.run`), `ModelContext.didSave` (any context), `onCurrentDateChange`, and a change of `AppStorageKeys.onboardingDone` call `scheduleRefresh`; `scenePhase` `.background` calls `refresh` at once, because the app may be suspended before the delay ends.
- Source: `ModelContext.didSave` is posted when a context finishes processing inserts, changes and deletes; autosave calls `save()` (Apple, SwiftData, checked 2027-01-01).

- [ ] **Step 1: Write the failing tests.**

```swift
refresh_writesTheFile_andReloadsOnce
refresh_unchanged_neitherWritesNorReloads
refresh_unchangedAfterALaunch_doesNotReload          // new service, same file
refresh_afterADrink_writesTheNewAmount               // "0 g" → "20 g"
refresh_afterADeletedDrink_writesTheNewAmount
refresh_afterAUnitChange_writesTheNewText
refresh_onTheNextDay_movesTheFirstDay
refresh_notOnboarded_removesTheFile_andReloads
refresh_notOnboarded_withoutAFile_doesNotReload
refresh_afterDeletingOnlyTheDrinks_writesZeroWithTheLimits
refresh_failedWrite_doesNotReload_andTriesAgain
refresh_withoutAnAppGroup_doesNothing
scheduleRefresh_threeTimes_writesOnce
refresh_cancelsAScheduledOne
didSave_isPosted_forASaveAndForADeleteOfTheMainContext   // pins the Apple behaviour this task relies on
```

- [ ] **Step 2: Run** the class. Expected: it fails.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** the class, `DeleteAllDataTests` and `HealthWriteHooksTests`. Expected: all pass.
- [ ] **Step 5: Check in the simulator**, reading `widget-summary.json` in the App Group folder after each: log a drink and go Home at once; edit it; delete it; change the unit; change the weekly goal; Delete Data with "drinks"; Delete Data with "everything" (no file). Record the results in `execution.md`.
- [ ] **Step 6: Commit** `[plan-0058] update the widget summary after every change`.

---

### Task 5: The widget shows the real numbers

**Files:**
- Create: `DrinkPulseWidgets/TodayProvider.swift`, `drinkpulse/Domain/Widget/WidgetSummary+Sample.swift` (both targets)
- Modify: `DrinkPulseWidgets/TodayWidget.swift`, `DrinkPulseWidgets/WidgetParts.swift`, `drinkpulse/Localizable.xcstrings`
- Delete: `DrinkPulseWidgets/SampleState.swift`
- Test: `drinkpulseTests/Domain/Widget/WidgetEntryPlanTests.swift`

**Interfaces — consumes:** Tasks 2 and 3. **Produces:**

```swift
// WidgetSummary.swift
nonisolated enum WidgetContent: Equatable, Sendable { case day(WidgetSummary.Day), outdated, placeholder }
nonisolated struct WidgetEntryPlan: Equatable, Sendable {
    struct Entry: Equatable, Sendable { var date: Date; var content: WidgetContent }
    var entries: [Entry]                 // never empty
    var retryAfter: Date?                // nil: wait for the app
    init(_ result: WidgetSummaryFile.ReadResult, now: Date)
}
```

- `StaticConfiguration`, same kind and same three families. The provider maps `WidgetEntryPlan` to a `Timeline`; policy `.after(retryAfter)`, otherwise `.never`, because the app reloads the widget.
- `.summary`: one entry per day, the first at `now`, the others at `start`, then `.outdated` at the `end` of the last day. `.missing`: `.outdated`. `.unreadable`: `.outdated` with `retryAfter` = `now` + 15 minutes.
- In the gallery (`context.isPreview`) the snapshot uses the sample. `placeholder(in:)` uses `.placeholder`: empty track of the ring, no percent, no bars, redacted texts, because it stands for the content on a locked iPhone.
- The views keep the look of the prototype and take their texts from `Amount`. The chart uses the index of the bar as x and `label` as the axis label: "T" and "S" appear twice.
- Last row of the large size: `dashboard.streak.current` with `streakDays`; while that is 0, `dashboard.streak.soberThisMonth` with `alcoholFreeDaysThisMonth`.
- VoiceOver: each amount reads title, amount, limit and percent as one element; the chart has one label with its title and the number of days over the daily limit, when there is a limit; Add Drink is a link.
- Strings. Reuse: `dashboard.section.today`, `dashboard.overview.days7`, `dashboard.streak.current`, `dashboard.streak.soberThisMonth`, `addDrink.title`, `^[%lld day](inflect: true)`. New:

| Key | English |
|-----|---------|
| `widget.today.description` | Your alcohol today and in the last 7 days. |
| `widget.limit` | of %@ limit |
| `widget.pureAlcohol` | pure alcohol |
| `widget.outdated` | Open DrinkPulse to update |
| `widget.week.accessibilityLabel` | This week |
| `widget.week.accessibilityValue` | ^[%lld day](inflect: true) over the daily limit |

- Remove the four keys that Xcode added for the prototype in `f00aaa51`: `%@ g`, `^[%@ day](inflect: true)`, `Open DrinkPulse to update`, `Today`. Check the catalog again after the last build.

- [ ] **Step 1: Write the failing tests.**

```swift
plan_summary_hasOneEntryPerDay_thenOutdated          // 30 days → 31 entries, last at days[29].end
plan_summary_firstEntryIsNow_othersAtMidnight
plan_oldSummary_startsWithTheCurrentDay
plan_finishedSummary_isOutdatedOnly
plan_missing_isOutdated_withoutRetry
plan_unreadable_isOutdated_andRetriesIn15Minutes
sample_hasThirtyDays_andLimits
```

- [ ] **Step 2: Run** the class. Expected: it fails.
- [ ] **Step 3: Implement**, with previews of each size for: within the limit, over the limit, alcohol-free streak, no profile, outdated, placeholder.
- [ ] **Step 4: Run** the class and build. Expected: pass, zero warnings.
- [ ] **Step 5: Render** every preview in Light and Dark, and each size at AX5 with the longest texts (`standardDrinks`, over the limit). Nothing is cut off or overlaps.
- [ ] **Step 6: Check on the Home Screen** of the iPhone 18 Pro simulator: the numbers equal Today in all three sizes; log a drink, the widget follows; tinted and clear Home Screen stay readable; Add Drink works from each size. Screenshots for the owner.
- [ ] **Step 7: Commit** `[plan-0058] show the real numbers in the widget`.

---

### Task 6: The Add Drink link

**Files:**
- Create: `drinkpulse/Domain/Widget/WidgetLink.swift` (both targets)
- Modify: `drinkpulse/Features/Shell/RootShellView.swift`, `DrinkPulseWidgets/WidgetParts.swift`
- Test: `drinkpulseTests/Domain/Widget/WidgetLinkTests.swift`, `drinkpulseUITests/Features/Shell/WidgetLinkUITests.swift`

**Interfaces — produces:**

```swift
nonisolated enum WidgetLink {
    static let addDrinkURL: URL?                     // drinkpulse://add-drink
    static func isAddDrink(_ url: URL) -> Bool
}
```

- The scheme is not registered in `Info.plist`: the widget opens its containing app without it, and no other app or web page can open Add Drink.
- `RootShellView` replaces the prototype's check with `isAddDrink` and drops the word "Prototype". An open Add Drink sheet with unsaved input stays as it is.

- [ ] **Step 1: Write the failing unit tests.** `isAddDrink` is true for the URL; false for `drinkpulse://other`, `https://add-drink`, `drinkpulse:add-drink`, `drinkpulse://add-drink.example`.
- [ ] **Step 2: Write the UI tests** in XCTest: `launch()` with `-dp_uitest` arguments, then `XCUIApplication.open(_:)`.

```swift
test_link_opensAddDrink
test_link_duringOnboarding_waits_andOpensAddDrinkAfterwards
test_link_withOpenAddDrink_keepsTheTypedValues
test_unknownLink_opensNothing
```

- If `open(_:)` cannot deliver an unregistered scheme, add the launch argument `-dp_uitest_open_url <url>` in a new `UITestSeed+WidgetLink.swift`, which hands the URL to the same handler, and record that in `execution.md`. Do not register the scheme for a test.
- [ ] **Step 3: Run.** Expected: the unit tests fail; the first UI test may already pass through the prototype code.
- [ ] **Step 4: Implement.**
- [ ] **Step 5: Run** both classes and `OnboardingFlowUITests` (one UI class per run). Expected: all pass; the log shows that the new tests ran.
- [ ] **Step 6: Commit** `[plan-0058] open Add Drink from the widget`.

---

### Task 7: Docs and final review

- [ ] **Step 1: ADR 0024** "Widget summary file in an App Group": the decision, approach B and why not, `.none`, the entitlement only on the extension.
- [ ] **Step 2: Living docs.** `AGENTS.md` (Privacy: the summary file in the App Group is the one exception; new SwiftData configurations of the app keep `.none`), `docs/architecture.md`, `README.md`, `.planning/PROJECT.md` (backlog entry), the outdated parts of `.planning/codebase/`, `.claude/context/current-focus.md`.
- [ ] **Step 3: All unit tests** (`drinkpulseTests`), coverage of the new files against `AGENTS.md`, the 300-line check, zero warnings.
- [ ] **Step 4: A fresh reviewer** for the whole branch with `design.md` and "Review Focus" (superpowers:requesting-code-review). Fix the findings, each bug with a test first.
- [ ] **Step 5: Close.** `execution.md`, `retrospective.md`, `INDEX.md`, `docs/DEVLOG.md`. Propose the full suite to the owner; recommended, because the location of the store and shared code are affected.
- [ ] **Step 6: Commit**, then superpowers:finishing-a-development-branch. Nothing is pushed or merged without the owner.

## Owner hand-check

The simulator does not enforce file protection, so these need the iPhone. First export a backup in Settings. The first device build registers the App Group in the owner's Apple developer account through automatic signing.

1. The drinks and the profile are complete after the update.
2. With the iPhone locked: no amount, ring level or bar in Today View and in StandBy.
3. After unlocking, the numbers are back.
4. The next morning, without opening the app, the widget shows the new day.
5. Log a drink and lock the iPhone at once; after unlocking, the widget shows it.
