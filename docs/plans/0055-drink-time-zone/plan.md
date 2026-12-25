# 0055 — Drinks Keep Their Time Zone Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task (decided: a fresh implementer per task, then a review). Steps use checkbox (`- [ ]`) syntax for tracking.

**Status**: in-progress
**Size**: large
**Created**: 2026-12-25
**Frozen**: 2026-12-25

**Goal:** Screens stay right after a change of the phone's time zone, and every drink stays on the day and time of the zone it was logged in.

**Architecture:** Part 1 extends the shared date refresh to zone changes and passes the current calendar with it. Part 2 adds one optional stored property in `SchemaV6`. One Domain function maps a drink to its own calendar day, expressed as a start of day in the phone's calendar, and every grouping uses it. Queries by instant are widened by two days and filtered in memory.

**Tech Stack:** Swift 6, SwiftUI, SwiftData, UIKit (existing areas only), Swift Testing (unit), XCTest (UI). iOS 27.0.

**Spec:** [design.md](design.md), approved 2026-12-25. Read it with this plan.

## Summary

Part 1 (Tasks 1 and 2) fixes the stale screens after a zone change and can ship alone. Part 2 (Tasks 3 to 8) stores the zone, moves every
day calculation to the drink's own day, and handles a drink that is dated tomorrow.

## Context

The owner travels. Measured on 2026-12-24: after a zone change Insights shows 0 instead of 19.725 g, Today keeps the old calendar, and the
History calendar moves off today. A stored instant alone also moves an evening drink to another day.

## Scope

**In:** everything in the design. **Out:** a zone row in the forms, BAC, any change of gram, limit or calorie formulas, the
`consumptionDate` index of Phase 17, CloudKit.

## Global Constraints

- `AGENTS.md` wins over this plan and over every skill. Read it first.
- Xcode MCP first. Call `XcodeListWorkspaces` and pass the `workspaceIdentifier` of the entry whose path ends with `drinkpulse.xcodeproj`. Never write the identifier into a file. If Xcode is closed, stop and ask.
- Only the **iPhone 18 Pro simulator**. Check the active run destination before every test run and confirm it in the xcresult. Never run or install on a physical iPhone: a V6 store cannot be opened by an older build.
- Never run `RunAllTests` or an unscoped `xcodebuild test`. Run named classes, at most **one UI test class per run**.
- Never edit a committed `VersionedSchema`. The only allowed change is freezing `SchemaV5` as a snapshot of its unchanged shape (Task 3).
- Swift files have at most 300 lines, one concept per file. No file header comments. No force-unwraps in production code. Strings use `String(localized:)`, English only. Docs and comments in English.
- Unit tests use Swift Testing, UI tests XCTest. The app's own text is safe to match in UI tests, system UI is not.
- The phone's zone is always `Calendar.current.timeZone` (or the injected calendar's), never `TimeZone.current`: the two can differ when `NSTimeZone.default` is set.
- Commits are local, start with `[plan-0055]`, and carry no AI attribution and no session link. Never push.
- Drinks move between days, so this touches calculations: the owner checks the list at the end by hand. Do not change a gram, limit or calorie formula.
- Append deviations and discoveries to `docs/plans/0055-drink-time-zone/execution.md` (Task 1 creates it).

**How to run tests.** "Run: A, B" means `RunSomeTests` with target `drinkpulseTests` and those classes; UI classes name `drinkpulseUITests`.
A CLI run is allowed only for a named capability that MCP lacks.

## Review Focus

1. **The last drink dated tomorrow is deleted while its day or next period is on screen.** The History calendar must return to today without a UIKit exception, and Insights to the current period. Tests in Tasks 6 and 7.
2. **A stored drink with a wrong far-future date** (imported before `ImportValidation`). Averages and the calendar must not stretch to that year. Test in Task 4.
3. **Zone change and midnight at the same time** (phone off during a flight). "Today" selected before stays "Today" after. Test in Task 2.
4. **Old and new drinks on both sides of a page cut with different zones.** No day header may show a part of a day while the day looks complete. Test in Task 7.
5. **The DatePicker in Edit for a drink from another zone, saved without a change of the time.** The instant and the zone stay exactly as stored. Tests in Task 7.

## Decisions of this plan

| # | Decision | Reason |
|---|----------|--------|
| P1 | V5 to V6 is a **lightweight** stage. `ConsumptionEvent.timeZoneIdentifier: String?` has the property default `"Europe/Berlin"`; `init` always assigns the zone. | The fill arrives with the column. See "Migration choice". |
| P2 | Wire key in the backup: `timeZone`, optional; bundle version stays 2. | Older builds ignore unknown keys. |
| P3 | A day is a start of day in the phone's calendar. | Existing maps, marks and period ranges already use that key. |
| P4 | Fetch margin: 2 days on each side. | Zones reach from UTC−12 to UTC+14, so a day differs by at most 26 hours. |
| P5 | Rows inside a day keep the order by instant. | One rule for list and search. Displayed times of two zones may then look unsorted within a day. |
| P6 | `HKMetadataKeyTimeZone` is not written. | HealthKit makes it optional and recommends it for sleep; the sample keeps the instant. |

### Migration choice

Measured on macOS 27.3 (a scratch package, not the app, not a simulator):

- V5 to V6 lightweight with the default: all existing rows held `Europe/Berlin` in SQLite; an explicit `Europe/Istanbul` and an explicit `nil` in new rows stayed as written.
- 150,000 rows, 60 runs killed with SIGKILL at evenly spread moments: 33 stores were still V5, 27 were V6 with no empty zone. No other state. Every store then opened with all rows and all zones filled.

| Option | Result |
|--------|--------|
| **Lightweight with default (chosen)** | A killed step leaves the old or the finished store. `lastStageIsCustom` stays `false`, so the coordinator of ADR 0021 needs no change. |
| Custom stage, fill in `didMigrate` | Rejected. After a kill the metadata already names V6 while the zones are empty. ADR 0021 cannot tell this from a finished migration when the last stage is custom. |
| Lightweight, fill at launch | Rejected. Needs a marker, and an empty zone would have two meanings. |

Only rows that existed before V6 can get the default, because every new row passes through `init`. Apple's documentation does not promise that a
default fills existing rows, so tests pin it. **Task 3 proves this in the app first. If the test fails, stop and ask the owner.** Later, before
CloudKit is enabled: a record without the field would read as Berlin (recorded in ADR 0022).

## Apple API sources

Read with Xcode `DocumentationSearch` on 2026-12-25 for the iOS 27 SDK. Paths are under `developer.apple.com/documentation/`.

| API | Source | What we take from it |
|-----|--------|----------------------|
| `NSSystemTimeZoneDidChange` | `Foundation/NSNotification/Name-swift.struct/NSSystemTimeZoneDidChange` | Posted when the system zone changes. |
| Its CF counterpart | `CoreFoundation/CFNotificationName/cfTimeZoneSystemTimeZoneDidChange` | Observers have no promised order, so we also read the calendar when the app becomes active. |
| `TimeZone.SystemTimeZoneDidChangeMessage` | same framework | Not used: the page showed no availability, and the modifier already uses notifications. |
| `Calendar.current`, `.autoupdatingCurrent` | `Foundation/Calendar/autoupdatingCurrent`, `Foundation/NSCalendar/autoupdatingCurrent` | Values cached from a calendar are not updated for us. We store a fresh `Calendar.current` and rebuild the maps. |
| `NSTimeZone.system`, `.local`, `.default`, `resetSystemTimeZone()` | `Foundation/NSTimeZone/…` | The system zone is cached until the reset. Unit tests inject a calendar and do not set the global default. |
| `Date.FormatStyle.timeZone` | `Foundation/Date/FormatStyle/timeZone` | Settable. The default is the system zone, not a passed calendar. |
| `DatePicker`, `EnvironmentValues.timeZone` and `.calendar` | `SwiftUI/DatePicker`, `SwiftUI/EnvironmentValues/timeZone`, `…/calendar` | Views use these values for dates; the `MultiDatePicker` page shows them set through `environment`. |
| `UICalendarView` | `UIKit/UICalendarView` (`calendar`, `timeZone`, `availableDateRange`, `reloadDecorations(forDateComponents:animated:)`) | Visible and selected dates must lie in the available range. |
| `MigrationStage.lightweight(fromVersion:toVersion:)` | `SwiftData/MigrationStage` | Used for V5 to V6. |
| `HKMetadataKeyTimeZone` | `HealthKit/HKMetadataKeyTimeZone` | Optional. Not used (P6). |
| `XCUIApplication.launchEnvironment` | the search gave no page | To be proven, see "How a UI test sets a zone". |

**Measured, not documented (macOS):** `TZ` in the launch environment sets `TimeZone.current`, `Calendar.current`, `DateFormatter` and `Date.formatted`.
In a running process, `setenv("TZ", …)` alone changes nothing; followed by `NSTimeZone.resetSystemTimeZone()` it changes all of them, while a stored
`Calendar` keeps its zone. `-AppleLocale en_US@fw=wed` makes Wednesday the first weekday of `Calendar.current`.

### How a UI test sets a zone

- **At launch:** `app.launchEnvironment["TZ"] = "Pacific/Honolulu"`.
- **While running:** launch arguments `-dp_uitest YES -dp_uitest_switch_zone Europe/Warsaw`. When the app next becomes active after the background, a Debug hook calls `setenv`, `resetSystemTimeZone()` and posts `NSSystemTimeZoneDidChange`.
- **Tomorrow, at any hour of the day:** phone `Pacific/Honolulu` (UTC−10), drink zone `Pacific/Kiritimati` (UTC+14). The difference is exactly 24 hours and neither zone has daylight saving time.
- **Next week, on any weekday:** the same pair, with the first weekday set to Honolulu's tomorrow through `fw`.
- Task 2 first proves the mechanism on the simulator. If it does not work there, stop and report; do not weaken the test.

## Inventory

| File (`drinkpulse/…`) | Today | Change |
|---|---|---|
| `DesignSystem/CurrentDateRefresh` | Active, `NSCalendarDayChanged` | T1: also zone change; passes the calendar |
| `Domain/Calendar+Days` | Lists days, handles days without midnight | T1/T4: new functions, `days(in:)` unchanged |
| `Domain/ConsumptionEvent` | Instant only | T3: property, `init`. T4: `day(in:)`, `timeZone(in:)`. `duplicated()` gets the phone's zone through `init`, never the source's |
| `Domain/AlcoholFreeDayRule` | Counts first day to today | None: tomorrow is already "not counted". Callers pass the first own *day* (T5, T6) |
| `Dashboard/DashboardViewModel` | Calendar captured once; `consumptionDate >= start` without an end; weekday label and subtitle in the system zone | T1: calendar, formats. T5: own day; Today is `== today`, 7 and 30 days stay open at the end |
| `Dashboard/DashboardView` | Sets `now` | T1 |
| `Insights/InsightsViewModel` | `Calendar.current` on each read, day map built only with new events; ends at `now`; offset ≤ 0 | T1: stored calendar, map rebuilt. T6: own day, `lastDay`, next period |
| `Insights/InsightsPeriod` | Wrong text for +1 ("-1 weeks ago"); formats in the system zone | T1: zone. T6: "Next week / month / year" |
| `…+Charts`, `…+TrendWindows` | Weekday averages and trend end at `now` | T6: `lastDay` |
| `…+HealthMetrics` | Spend filtered by instant | T6: own day |
| `…+Announcement`, `…+Formatting` | Use the labels, no dates | None |
| `Insights/Components/InsightsHeroCard`, `AlcoholAreaChart`, `ChartPoint+Future` | Days after `now` hidden from VoiceOver | T6: the card passes `lastDay`; the chart is unchanged |
| `Insights/Components/InsightsPeriodNavigator` | Forward disabled at the current period | T6: disabled at `maxAllowedOffset` |
| `Insights/YourDrinks/InsightsViewModel+YourDrinks` | Window ends today | T6: `lastDay`, also in the cache key |
| `YourDrinksReport`, `Domain/DrinkStatistics/*` | Use `.day`; finished months use `today` | T6: only `LoggedDrink.day`. Finished months keep `today`. "Latest log" ties keep the instant |
| `History/HistoryView` | `selectedDay` and `visibleMonth` are instants of the old zone; first drink by instant | T2: move with the zone. T7: range from own days |
| `History/HistoryViewModel` | Groups by phone day; titles in the system zone; range ends today | T2: title zone. T7: own day, range end |
| `History/HistoryViewModel+Pagination` | Holds back the day of the oldest fetched drink | T7: see its rule |
| `History/HistoryCalendarQueryView` | Exact predicate for month and day | T7: widened, then filtered by own day |
| `History/HistoryCalendarMarks` | Phone day | T7 |
| `History/HistoryCalendarList` | `isDateInToday(selectedDay)`; `selectedDay` is a phone-calendar day | None: every value it gets is a phone day |
| `History/Components/DecoratedCalendar` | Calendar set once; `date <= .now` selectable; marks reload only when they change; clamps to the exclusive range end | T2: new identity per zone. T7: selectable and clamped to the range |
| `History/HistoryListQueryView`, `HistorySearchResultsQueryView` | Listen to the day change on their own | T2: `onCurrentDateChange` |
| `History/HistoryDrinkMatches`, `HistoryMatchesSection`, `HistorySearchFilter`, `DrinkTypeListView` | Sort by instant or by text | None |
| `History/Components/EventRowStrings` | Time in the system zone, also for VoiceOver | T7: own zone |
| `History/EditEventView`, `AddDrink/DrinkFormValues+Event` | Picker in the phone's zone, up to now; date written only if the minute changed | T7: picker in the drink's zone. The limit is an instant and stays. The zone is never written |
| `AddDrink/DrinkDetailInputView`, `AddDrinkDraft` | Instant, phone's zone | None: `init` assigns the zone |
| `Shell/RootShellView`, `LogFeedback` | Fetches from the phone's midnight | T5: widened fetch, then `DashboardViewModel` |
| `Shell/Components/TodayToolbarItem` | Day change only | T2 |
| `Services/WeeklySummaryService` | Three fetches by instant | T5: own days. The trigger has no zone and follows the phone |
| `Services/HealthService` | Writes the instant and grams | None (P6) |
| `DataTransfer/ExportRecord`, `DataImporter`, `RestoreMerge` | No zone | T4 |
| `DataTransfer/DrinkControlImporter` | Parses in the default zone | T4: one phone zone for parsing and for the drink |
| `DataTransfer/MergePlan`, `CurrentData` | Compare the instant and the amounts | None: the same instant is the same drink |
| `DataTransfer/RecoveredRecords`, `+Identity` | Frozen SHA-256 formula (ADR 0018) | None in the formula; the record carries the zone (Q1) |
| `Recovery/RecoveredCopyReader` | Opens a copy through `MigrationPlan` | None: V1 to V5 copies get Berlin; T3 has a test |
| `Recovery/RecoveredDataText` | Date range of a copy in the phone's zone | None (Q6) |
| `DataTransfer/ImportValidation` | Accepts up to one day after now | None: a check of the instant |
| `Persistence/RecordDeduplicator` | Newest record wins as a whole | None: the zone goes with its record; T3 has a test |
| `UITestSeed*` | `ConsumptionEvent.init` | T2: hook. T6: dataset `tomorrow` |
| `HealthSection`, `DataSection`, `RecentDrinks`, `ReminderRows`, `AppVersionInfo`, `BackupExport.fileName` | Sort, or dates that are not a drink's day | None |

---

## Part 1: refresh after a zone change

### Task 1: Zone change reaches Today and Insights

**Files:**
- Modify: `drinkpulse/DesignSystem/CurrentDateRefresh.swift`, `drinkpulse/Domain/Calendar+Days.swift`, `drinkpulse/Features/Dashboard/DashboardViewModel.swift`, `DashboardView.swift`, `drinkpulse/Features/Insights/InsightsViewModel.swift`, `InsightsPeriod.swift`, `InsightsView.swift`, `drinkpulse/Features/History/HistoryView.swift` (call site only)
- Create: `drinkpulse/DesignSystem/FormatStyle+Zone.swift`, `drinkpulseTests/TestZone.swift`, `docs/plans/0055-drink-time-zone/execution.md`
- Test: create `drinkpulseTests/Domain/CalendarZoneTests.swift`, `drinkpulseTests/Features/Insights/InsightsZoneChangeTests.swift`, `drinkpulseTests/Features/Dashboard/DashboardZoneChangeTests.swift`; modify `drinkpulseTests/DesignSystem/CurrentDateRefreshTests.swift`

**Interfaces (produces):**
- `DateSource.calendar: @MainActor () -> Calendar`, default `{ .current }`, declared after `now`
- `View.onCurrentDateChange(_ update: @escaping (Date, Calendar) -> Void)` replaces the one-value form
- `nonisolated` `Calendar.day(of instant: Date, in zone: TimeZone) -> Date`: start of day in `self` with the year, month and day that `instant` has in `zone`
- `nonisolated` `Calendar.with(zone: TimeZone) -> Calendar`
- `Date.FormatStyle.inZone(of calendar: Calendar) -> Date.FormatStyle`
- `InsightsViewModel.calendar: Calendar` (settable, rebuilds the map only when it differs); `cal` returns it
- Test helper `TestZone.calendar(_ id: String, firstWeekday: Int = 2) -> Calendar` (Gregorian, `en_US_POSIX`) and `TestZone.date(_ id: String, _ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0) -> Date`

- [ ] **Step 1: Write the failing tests**

```swift
// CalendarZoneTests
@Test(arguments: [
    ("Europe/Warsaw", 2026, 12, 24, 23, 30, "Europe/Istanbul"),
    ("Europe/Istanbul", 2026, 12, 25, 0, 30, "Europe/Warsaw"),
    ("America/New_York", 2026, 12, 24, 20, 0, "Europe/Warsaw"),
    ("Europe/Warsaw", 2026, 12, 25, 3, 0, "America/New_York"),
    ("Europe/Warsaw", 2026, 9, 6, 12, 0, "America/Santiago"),   // no midnight there that day
    ("America/Santiago", 2026, 9, 6, 1, 30, "Europe/Warsaw"),
    ("Africa/Cairo", 2026, 4, 24, 1, 15, "Europe/Warsaw"),
    ("Pacific/Kiritimati", 2027, 1, 1, 0, 30, "Pacific/Pago_Pago"),
])
func day_keepsYearMonthAndDay(zone: String, y: Int, m: Int, d: Int, h: Int, min: Int, phone: String) throws {
    let calendar = TestZone.calendar(phone)
    let day = calendar.day(of: TestZone.date(zone, y, m, d, h, min), in: try #require(TimeZone(identifier: zone)))
    #expect(calendar.dateComponents([.year, .month, .day], from: day) == DateComponents(year: y, month: m, day: d))
    #expect(calendar.startOfDay(for: day) == day)
}

// InsightsZoneChangeTests: one beer, 500 ml at 5 %, 2026-12-23 12:00 Warsaw, grams mode, now 2026-12-24 12:00 Warsaw
@Test(arguments: InsightsPeriod.allCases, [("Europe/Warsaw", "Europe/Istanbul"), ("Europe/Istanbul", "Europe/Warsaw")])
func total_staysAfterAZoneChange(period: InsightsPeriod, zones: (String, String)) {
    let vm = viewModel(in: zones.0, period: period)
    #expect(abs(vm.periodTotalGrams - 19.725) < 1e-9)
    vm.calendar = TestZone.calendar(zones.1)
    #expect(abs(vm.periodTotalGrams - 19.725) < 1e-9)
}

// DashboardZoneChangeTests: beer at 2026-12-24 23:30 Warsaw, now 23:45 Warsaw
@Test func today_followsTheNewCalendar() {
    let vm = viewModel(in: "Europe/Istanbul")
    #expect(vm.weekBarData.first(where: \.isToday)?.day == TestZone.date("Europe/Istanbul", 2026, 12, 25, 0))
    vm.calendar = TestZone.calendar("Europe/Warsaw")
    #expect(vm.weekBarData.first(where: \.isToday)?.day == TestZone.date("Europe/Warsaw", 2026, 12, 24, 0))
}
@Test func subtitleAndBarLabels_useTheCalendarsZone() {
    let vm = viewModel(in: "Asia/Tokyo")   // 07:45 on Friday 25 December
    #expect(vm.subtitle.contains("25"))
    #expect(vm.weekBarData.first?.label == "Mon")
}
```

In `CurrentDateRefreshTests`, give `Clock` a `calendar` and record received pairs. Add `zoneChange_givesTheNewDateAndCalendar`, which posts
`.NSSystemTimeZoneDidChange` and expects the clock's new calendar. Extend `screen_readsTheDateAgain_whenTheDayChanges` with a second argument for the
notification name, so all three screens are checked for both.

- [ ] **Step 2: Run and see them fail.** Run: CalendarZoneTests, InsightsZoneChangeTests, DashboardZoneChangeTests, CurrentDateRefreshTests. Expected: compile errors for `day(of:in:)`, `InsightsViewModel.calendar` and the two-value closure. To record the real defect, first add only `InsightsViewModel.calendar` without a rebuild: `total_staysAfterAZoneChange` must report 0 instead of 19.725.
- [ ] **Step 3: Implement the day function.** Same UTC offset at the instant means the same day; otherwise noon avoids days without midnight:

```swift
func day(of instant: Date, in zone: TimeZone) -> Date {
    if zone.secondsFromGMT(for: instant) == timeZone.secondsFromGMT(for: instant) { return startOfDay(for: instant) }
    var parts = with(zone: zone).dateComponents([.era, .year, .month, .day], from: instant)
    parts.hour = 12
    return date(from: parts).map(startOfDay(for:)) ?? startOfDay(for: instant)
}
```

- [ ] **Step 4: Implement the refresh and both screens.** The modifier also receives `.NSSystemTimeZoneDidChange` and always reads `dateSource.now()` and `dateSource.calendar()` together. Dashboard and Insights set `calendar` before `now`, also where they set `now` for new events. `DashboardViewModel.weekBarData` sets the formatter's `timeZone` to the calendar's; `subtitle`, `InsightsPeriod.friendlyLabel`, `rangeLabel` and `InsightsViewModel.rangeLabel` use `inZone(of:)`. `HistoryView` ignores the second value for now.
- [ ] **Step 5: Run and pass.** Run the four classes plus InsightsViewModelTests, InsightsPeriodTests, DashboardViewModelTests. Expected: all pass, 0 warnings.
- [ ] **Step 6: Commit.** Create `execution.md` with a first dated entry. `git commit -m "[plan-0055] refresh Today and Insights after a time zone change"`

### Task 2: Zone change reaches History and the Today button

**Files:**
- Create: `drinkpulse/Features/History/HistoryCalendarPosition.swift`, `drinkpulse/UITestSeed+TimeZone.swift`, `drinkpulseUITests/Features/Shell/TimeZoneChangeUITests.swift`
- Modify: `drinkpulse/Features/History/HistoryView.swift`, `HistoryViewModel.swift` (title style), `HistoryListQueryView.swift`, `HistorySearchResultsQueryView.swift`, `HistoryCalendarList.swift`, `drinkpulse/Features/Shell/Components/TodayToolbarItem.swift`, `drinkpulse/Features/Shell/RootShellView.swift` (one call), `docs/architecture.md`, `docs/DEVLOG.md`, `.claude/context/current-focus.md`
- Test: create `drinkpulseTests/Features/History/HistoryCalendarPositionTests.swift`; modify `HistoryViewModelTests+SectionTitle.swift`

**Interfaces:**
- Consumes: Task 1.
- Produces: `struct HistoryCalendarPosition: Equatable { var selectedDay: Date; var visibleMonth: Date }` with `func moved(from old: Calendar, oldNow: Date, to new: Calendar, now: Date) -> HistoryCalendarPosition`. `HistoryView` keeps `@State calendar: Calendar` and passes it on. `UITestSeed.switchZoneIfRequested()` (no-op in Release).

- [ ] **Step 1: Prove the UI-test mechanism.** Write `TimeZoneChangeUITests.test_tzEnvironment_setsTheZoneOfTheApp`: launch with `TZ` = `Pacific/Honolulu`, then with `Pacific/Kiritimati`, default dataset (a beer at now), open Edit Drink from History and read the DatePicker's date text. The two dates must differ by one day. Run it. If it fails, stop and report.
- [ ] **Step 2: Write the failing tests**

```swift
// HistoryCalendarPositionTests: both directions, now = 2026-12-24 12:00 Warsaw
@Test(arguments: [("Europe/Warsaw", "Europe/Istanbul"), ("Europe/Istanbul", "Europe/Warsaw")])
func aChosenDay_keepsYearMonthAndDay(zones: (String, String)) {
    let start = HistoryCalendarPosition(selectedDay: TestZone.date(zones.0, 2026, 12, 1, 0), visibleMonth: TestZone.date(zones.0, 2026, 12, 1, 0))
    let moved = start.moved(from: TestZone.calendar(zones.0), oldNow: now, to: TestZone.calendar(zones.1), now: now)
    #expect(moved.selectedDay == TestZone.date(zones.1, 2026, 12, 1, 0))
    #expect(TestZone.calendar(zones.1).component(.month, from: moved.visibleMonth) == 12)
}
/// Warsaw 23:30 on 31 December, then Istanbul 02:00 on 1 January: zone, day, month and year change together.
@Test func today_staysToday_whenMidnightPassedToo() {
    let oldNow = TestZone.date("Europe/Warsaw", 2026, 12, 31, 23, 30)
    let now = TestZone.date("Europe/Istanbul", 2027, 1, 1, 2)
    let start = HistoryCalendarPosition(selectedDay: TestZone.date("Europe/Warsaw", 2026, 12, 31, 0), visibleMonth: oldNow)
    let moved = start.moved(from: TestZone.calendar("Europe/Warsaw"), oldNow: oldNow, to: TestZone.calendar("Europe/Istanbul"), now: now)
    #expect(moved.selectedDay == TestZone.date("Europe/Istanbul", 2027, 1, 1, 0))
    #expect(TestZone.calendar("Europe/Istanbul").component(.year, from: moved.visibleMonth) == 2027)
}
@Test func sameZone_changesNothing()   // midnight alone keeps the selected day, as now
```

UI tests, launched with `TZ` = `Europe/Istanbul` and `-dp_uitest_switch_zone Europe/Warsaw`, then Home and `activate()`:
`test_insightsAllTime_keepsItsTotal` (`2.0` before and after; now it becomes 0) and `test_historyCalendar_staysOnToday` (header "Today", no
`history.calendar.today` button). Also add `sectionTitle_usesTheCalendarsZone` for Tokyo in the unit tests.

- [ ] **Step 3: Run and see them fail.** Run: HistoryCalendarPositionTests; UI: TimeZoneChangeUITests. Expected: missing type; with only the hook and the type added, the History UI test must show "Yesterday" (not between 00:00 and 02:00 in Istanbul, when the old midnight still falls on Warsaw's today).
- [ ] **Step 4: Implement.** `moved` returns `self` when the zones are equal; a day equal to the old today becomes the new today, any other day uses `new.day(of:in: old.timeZone)`; a visible month equal to the old current month becomes `now` only if today was selected. `HistoryView` applies it before it stores the new `now` and `calendar`. The list, the search results and `TodayBarButton` use `onCurrentDateChange` and pass date and calendar to `listPage` and `daySections`; remove their own notification code. `DecoratedCalendar` gets `.id(calendar.timeZone.identifier)`, so range, selection and decorations are rebuilt together. The hook runs in `RootShellView` when the scene becomes active after the background, before the other work there and only if `hasEnteredBackground`. `RootShellView.swift` has 289 lines: add one line only.
- [ ] **Step 5: Run and pass.** Run: HistoryCalendarPositionTests, HistoryViewModelTests, TodayDateImageTests, HistoryCalendarTodayAnimationTests, CurrentDateRefreshTests; UI: TimeZoneChangeUITests. Check in the log that the UI tests ran.
- [ ] **Step 6: Document and commit.** Architecture section "Current date", a DEVLOG entry with the API sources, and the open zone note in current-focus. `git commit -m "[plan-0055] keep History on the same day after a time zone change"`. **Part 1 is complete and can ship without Part 2.**

---

## Part 2: a drink keeps its zone

### Task 3: SchemaV6

**Files, app:** modify `drinkpulse/Domain/ConsumptionEvent.swift`, `drinkpulse/Domain/Persistence/Schemas/SchemaV5.swift`, `drinkpulse/Domain/Persistence/MigrationPlan.swift`; create `drinkpulse/Domain/Persistence/Schemas/SchemaV6.swift`.

**Files, tests** (`drinkpulseTests/Domain/Persistence/`):

| File | Change |
|---|---|
| `GoldenSchemaTable.swift`, new `GoldenSchemaTable+V6.swift` | Append the V6 row. **The V5 row stays byte-identical** |
| new `MigrationPropertyCoverage+V6.swift`; `MigrationPropertyCoverage.swift` (`all`), `+V5.swift` | V6 registry; V5 declares the new property as filled with Berlin |
| `MigrationPropertyCoverageTests.swift`, `…LegacyTests.swift`, `…LegacyTests+Assertions.swift`, `…GuardTests.swift` | Assert `timeZoneIdentifier`; retarget the live-schema parts from V5 to V6 |
| `MigrationFixtures+V5.swift`, new `MigrationFixtures+V6.swift` | V5 seed uses the frozen `SchemaV5.*` types; V6 seed with a zone that is not the default |
| `MigrationFixtures+Killed.swift`, `+Throwing.swift` | Append `v5ToV6`; the two throwing plans fail in V5 to V6, because their code uses live types |
| `SchemaV99+TestOnly.swift` | Becomes the V6 shape plus `futureNote` |
| `StoreFailureFixture+Recipes.swift`, `StoreFailureFixtureTests.swift` | Seed the current schema through V6 |
| `StoreOpenHarness.swift`, `StoreOpenCoordinatorTests.swift`, `StoreOpenCoordinatorFailureTests.swift`, `StoreOpenCoordinatorEndToEndTests.swift`, `KilledMigrationRestoreTests.swift` | Current schema name `SchemaV6` |
| `MigrationPlanTests.swift`, `MigrationV4ToV5Tests.swift` | Comment on the last stage; V5 is no longer live |
| `Recovery/RecoveredCopyFixture.swift`, `RecoveredCopyReaderTests*.swift` | V5 seed; add V6 |
| `CurrentSchemaDigestTests`, `InterruptedFirstMigrationSweepTests`, `StoreErrorShapeTests+Variants`, `StoreDiskUsageTests`, `E2EStore`, `StoreStateTests`, `PreMigrationBackupTests*` | Run; change only what fails. Plain name strings in the last two need no change |
| new `MigrationV5ToV6Tests.swift` | Below |

**Interfaces (produces):** `var timeZoneIdentifier: String? = "Europe/Berlin"` on the live `ConsumptionEvent`, with a comment that the default is only for rows from before V6. `init(…, creationDate: Date? = nil, timeZoneIdentifier: String? = Calendar.current.timeZone.identifier)`, last parameter, always assigned. `MigrationPlan.v5ToV6`, lightweight.

- [ ] **Step 1: Freeze V5, no other change.** Copy the `SchemaV4` pattern: nested `UserProfile` without `dateOfBirth`, `ConsumptionEvent`, `DrinkTemplate`, each with `init() {}`. Run: SchemaGoldenHashTests. Expected: the V5 fingerprint and digest still match their row. If they differ, the snapshot is wrong: fix it, never the row. Checks that the last schema is the live one may fail until Step 4. Do not commit this state alone.
- [ ] **Step 2: Write the failing tests** in `MigrationV5ToV6Tests`, all through `StoreBootstrap.openContainer` on real files:

```swift
@Test func v5Store_getsBerlinOnEveryDrink_andKeepsEverythingElse() throws      // all fields as in MigrationV4ToV5Tests
@Test(arguments: LegacySeed.allCases)   // enum in this file: v1 to v4, seeded with MigrationFixtures.seedV1Store … seedV4Store
func olderStore_getsBerlinOnEveryDrink(seed: LegacySeed) throws
@Test func newDrink_getsThePhonesZone_notTheDefault() throws {
    // open a migrated store, insert ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺"), save, reopen
    #expect(drink.timeZoneIdentifier == Calendar.current.timeZone.identifier)
}
@Test func explicitZoneAndNil_surviveAReopen() throws                          // "Asia/Tokyo" and nil
@Test func v5Copy_isReadWithBerlin() throws                                    // RecoveredCopyReader
@Test func killedBeforeTheStep_migratesOnTheNextLaunch() throws                // opening journal, V5 store: E2EStore as in KilledMigrationRestoreTests
@Test func killedAfterTheStep_opensAsItIs() throws                             // opening journal, V6 store: no restore, 2 drinks, both Berlin
```

Add `sweep_keepsTheZoneOfTheNewestRecord` to `RecordDeduplicatorUnstampedTests` (its sibling has 298 lines).

- [ ] **Step 3: Run and see them fail.** Run: MigrationV5ToV6Tests. Expected: `timeZoneIdentifier` is missing.
- [ ] **Step 4: Implement** the property, `init`, `SchemaV6`, the stage, then the test files of the table. Update `duplicated()` only if a test needs it: `init` already gives the phone's zone.
- [ ] **Step 5: Check the fill first.** Run: MigrationV5ToV6Tests. If a migrated drink has `nil` or another zone, **stop and ask the owner**; do not switch to a custom stage.
- [ ] **Step 6: Run and pass.** Run every changed class of the table plus SchemaGoldenHashTests, MigrationSweepTests, MigrationChainV1Tests, MigrationChainV2V3Tests, MigrationTests, RecordDeduplicatorTests, StoreBootstrapTests, StoreOpenFailureTests. Generate the V6 golden row as the comment in `GoldenSchemaTable.swift` says.
- [ ] **Step 7: Commit.** `git commit -m "[plan-0055] add SchemaV6 with the time zone of a drink"`. From here no build may reach a device without the owner's explicit approval.

### Task 4: Own day, last day, and data transfer

**Files:**
- Create: `drinkpulse/Domain/ConsumptionEvent+Day.swift`
- Modify: `drinkpulse/Domain/Calendar+Days.swift`, `drinkpulse/Domain/DataTransfer/ExportRecord.swift`, `DataImporter.swift`, `DrinkControlImporter.swift`, `RestoreMerge.swift`
- Test: create `drinkpulseTests/Domain/ConsumptionEventDayTests.swift`, `drinkpulseTests/Domain/DataTransfer/TimeZoneTransferTests.swift`; modify `CalendarZoneTests.swift`, `RecoveredRecordsTests.swift`

**Interfaces:**
- Consumes: `Calendar.day(of:in:)`, `timeZoneIdentifier`.
- Produces: `ConsumptionEvent.timeZone(in calendar: Calendar) -> TimeZone` (falls back to `calendar.timeZone`); `ConsumptionEvent.day(in calendar: Calendar) -> Date`; `static Calendar.zoneMargin: TimeInterval = 2 * 86_400`; `Calendar.lastDay(now: Date, drinkDays: some Sequence<Date>) -> Date`; `ExportRecord.timeZoneIdentifier: String?` (key `timeZone`).
- `lastDay` returns `now` when no drink day is after today, else the start of the latest drink day that is at most two days after today. Two days is the most a real drink can be ahead, so a wrong date in 2030 is ignored (Q3).

- [ ] **Step 1: Write the failing tests**

```swift
@Test func day_isTheDayOfTheDrinksZone() {
    let drink = beer(at: TestZone.date("Europe/Warsaw", 2026, 12, 24, 23, 30), zone: "Europe/Warsaw")
    for phone in ["Europe/Warsaw", "Europe/Istanbul", "America/New_York"] {
        #expect(drink.day(in: TestZone.calendar(phone)) == TestZone.date(phone, 2026, 12, 24, 0))
    }
}
@Test(arguments: [nil, "", "Nope/Zone"] as [String?])
func unknownZone_usesThePhonesDay(id: String?) {
    let drink = beer(at: TestZone.date("Europe/Warsaw", 2026, 12, 24, 23, 30), zone: id)
    #expect(drink.day(in: TestZone.calendar("Europe/Istanbul")) == TestZone.date("Europe/Istanbul", 2026, 12, 25, 0))
}
@Test func duplicated_getsThePhonesZone()      // source zone "Asia/Tokyo"
/// New York, Tuesday 22 December 18:00; the drink was logged in Istanbul on Wednesday 02:00.
@Test func lastDay_isTomorrow_whenADrinkIsDatedTomorrow()   // == 23 December 00:00 New York
@Test func lastDay_isNow_withoutSuchADrink()
@Test func lastDay_ignoresADrinkYearsAhead()   // days: 1 March 2030 and tomorrow -> tomorrow; 2030 alone -> now
```

`TimeZoneTransferTests`: `roundTrip_keepsTheZone` ("Asia/Tokyo"); `file_withoutZone_getsThePhonesZone`; `file_withUnknownZone_keepsTheText`;
`newerRecord_changesTheZone`; `newerRecord_withoutZone_keepsTheStoredZone` (Q2); `restore_keepsTheZoneOfTheCopy`;
`drinkControl_getsThePhonesZone_andKeepsItsWallTime`; `olderBuild_shape_ignoresTheKey` (decode the new JSON into a local struct without the key).
In `RecoveredRecordsTests` add `identity_doesNotDependOnTheZone`: the golden drink with a zone gives the same golden value.

- [ ] **Step 2: Run and see them fail.** Run: ConsumptionEventDayTests, CalendarZoneTests, TimeZoneTransferTests. Expected: missing members.
- [ ] **Step 3: Implement.** The importer and `init(restoring:)` pass `record.timeZoneIdentifier ?? Calendar.current.timeZone.identifier`; `apply` writes the zone only when the record has one. The DrinkControl importer takes one zone for the formatter and for `init`.
- [ ] **Step 4: Run and pass.** Run the new classes plus RecoveredRecordsTests, RestoreMergeTests, MergePlanTests, DataImporterRoundTripTests, DataImporterUpsertTests, ComprehensiveRoundTripTests, SanitizedBackupFixtureTests, DrinkControlImporterTests, ConsumptionEventTests.
- [ ] **Step 5: Commit.** `git commit -m "[plan-0055] derive the day of a drink from its zone and carry the zone in backups"`

### Task 5: Today, log haptic and weekly summary

**Files:** modify `drinkpulse/Features/Dashboard/DashboardViewModel.swift`, `drinkpulse/Features/Shell/RootShellView.swift`, `drinkpulse/Services/WeeklySummaryService.swift`. Test: create `drinkpulseTests/Features/Dashboard/DashboardOwnDayTests.swift`, `drinkpulseTests/Services/WeeklySummaryOwnDayTests.swift`; modify `LogFeedbackTests.swift`, existing dashboard and weekly fixtures.

**Interfaces:** consumes `day(in:)`, `zoneMargin`. Produces nothing new; public names of the view model stay.

- [ ] **Step 1: Write the failing tests.** Fixture: beer 500 ml at 5 % in grams mode is 19.725 g; female, WHO. Compare amounts with a tolerance of 1e-9.

```swift
@Test func aLateDrink_staysOnItsDay_afterFlyingEast() {   // Warsaw 24 Dec 23:30, phone Istanbul, now 25 Dec 09:00
    #expect(vm.todayGrams == 0)
    #expect(bar(24)?.grams == 19.725)
}
@Test func aDrinkDatedTomorrow_isNotToday_butCountsIn7And30Days() {   // Istanbul Wed 23 Dec 02:00, phone New York Tue 18:00
    #expect(vm.todayGrams == 0)
    #expect(vm.todayDrinkCount == 0)
    #expect(vm.sevenDayGrams == 19.725)
    #expect(vm.thirtyDayGrams == 19.725)
}
@Test func theSameDrink_countsOnce_whenItsDayArrives() {   // New York Wed 23 Dec 08:00
    #expect(vm.todayGrams == 19.725)
}
@Test func streak_ignoresTomorrow()          // earlier drink 19 Dec; streak on Tue 22 Dec is 2 with and without the drink dated tomorrow
@Test func sevenDays_useOwnDays_atTheOldEdge()   // a drink of day today-7 in its zone is out, day today-6 is in
```

`LogFeedbackTests`: a drink dated tomorrow does not cross today's limit (`.success`). `WeeklySummaryOwnDayTests`: Sunday 23:30 New York read on a phone in
Warsaw counts in the week that ended that Sunday; a drink older than two weeks still counts as earlier data; a failed fetch still throws.

- [ ] **Step 2: Run and see them fail.** Run: DashboardOwnDayTests, WeeklySummaryOwnDayTests, LogFeedbackTests. Expected: 19.725 where 0 is right, and the reverse.
- [ ] **Step 3: Implement.** All sums in `DashboardViewModel` use `day(in: calendar)`: today `== today`, 7 and 30 days `>= start`, week bars by day; the rule gets the earliest own day. Future bars stay empty (Q4). `playLogFeedback` fetches from `start - Calendar.zoneMargin`. The weekly summary fetches one window from two weeks back to this week, widened on both sides, sums own days, and asks for one older drink only when the window has none before last week. Existing fixtures with a fixed-zone calendar pass that zone to `timeZoneIdentifier`; do not change their expected values.
- [ ] **Step 4: Run and pass.** Run the new classes plus DashboardViewModelTests, DashboardZoneChangeTests, LogFeedbackTests, WeeklySummaryCompletedWeekTests, WeeklySummaryServiceTests, WeeklySummaryServiceScheduleTests; UI: DashboardUITests.
- [ ] **Step 5: Commit.** `git commit -m "[plan-0055] count Today, limits and the weekly summary by the drink's own day"`

### Task 6: Insights and Your Drinks, with the next period

**Files:**
- Modify: `drinkpulse/Features/Insights/InsightsViewModel.swift` (218 lines; move navigation to a new `InsightsViewModel+Navigation.swift`), `InsightsPeriod.swift`, `InsightsViewModel+Charts.swift`, `+TrendWindows.swift`, `+HealthMetrics.swift`, `YourDrinks/InsightsViewModel+YourDrinks.swift`, `Components/InsightsPeriodNavigator.swift`, `Components/InsightsHeroCard.swift`, `drinkpulse/Domain/DrinkStatistics/LoggedDrink.swift`, `drinkpulse/Localizable.xcstrings`, `drinkpulse/UITestSeed+Fixtures.swift`, `UITestSeed.swift` (one case)
- Test: create `drinkpulseTests/Features/Insights/InsightsNextPeriodTests.swift`, `InsightsOwnDayTests.swift`, `drinkpulseUITests/Features/Insights/InsightsNextPeriodUITests.swift`; modify `InsightsPeriodTests.swift`, `LoggedDrinkTests.swift`

**Interfaces:**
- Consumes: `day(in:)`, `lastDay(now:drinkDays:)`.
- Produces: `InsightsViewModel.lastDay: Date` (stored, observed, refreshed with events, `now` and `calendar`) and `maxAllowedOffset: Int` (0 or 1). Strings `insights.nav.nextWeek` "Next week", `insights.nav.nextMonth` "Next month", `insights.nav.nextYear` "Next year". Dataset `-dp_uitest_dataset tomorrow`: one beer at now with the zone `Pacific/Kiritimati`.

- [ ] **Step 1: Write the failing tests**

```swift
/// Phone in New York, drink from Istanbul one own day ahead. Each pair is (now in New York, drink in Istanbul).
/// week:  Sun 3 Jan 2027 18:00  | Mon 4 Jan 02:00 (weeks start on Monday)
/// month: Mon 30 Nov 2026 18:00 | Tue 1 Dec 02:00
/// year:  Thu 31 Dec 2026 18:00 | Fri 1 Jan 2027 02:00
@Test(arguments: [InsightsPeriod.week, .month, .year])
func forward_goesToTheNextPeriod_andNoFurther(period: InsightsPeriod) {
    let vm = viewModel(period)
    #expect(vm.activeOffset == 0)
    #expect(vm.maxAllowedOffset == 1)
    vm.navigateNext()
    vm.navigateNext()
    #expect(vm.activeOffset == 1)
    #expect(abs(vm.periodTotalGrams - 19.725) < 1e-9)
    #expect(vm.yourDrinks.drinkCount == 1)
    #expect(vm.drinkFreeDays.total == 0)
}
@Test func midnight_keepsTheShownPeriod()          // on +1, set now to Mon 4 Jan 00:01: offset 0, same rangeLabel
@Test func midnight_onAPastPeriod_behavesAsBefore() // offset -1 stays -1
@Test func zoneChange_onTheNextPeriod_keepsIt()    // on +1, calendar becomes Istanbul: offset 0, same week
@Test func deletingTheDrink_returnsToTheCurrentPeriod()   // on +1, events = [older drink]: offset 0, maxAllowedOffset 0
@Test func jumpToNow_returnsFromTheNextPeriod()
@Test func sameWeek_reachesTomorrow_withoutANextWeek()    // Tue/Wed 22/23 Dec: max 0; weekday average of Wed 19.725; Year and All Time totals 19.725
@Test func tomorrow_isNotAlcoholFree_andNotInAStreak()
@Test func withoutADrinkDatedTomorrow_lastDayIsNow()      // Year ends at now, maxAllowedOffset 0
@Test func onlyDrinkIsTomorrow_minOffsetIsZero()
```

`InsightsOwnDayTests`: the total, `periodSpend`, `heaviestDay` and Your Drinks put Warsaw 31 December 23:30 into December and 2026 on a phone in Istanbul,
and Istanbul 1 January 00:30 into January on a phone in Warsaw. `InsightsPeriodTests`: the three labels for +1. UI: `InsightsNextPeriodUITests`
(`TZ` Honolulu, dataset `tomorrow`, first weekday set through `fw` to Honolulu's tomorrow): Today shows 0.0; the week shows 0.0; the forward arrow shows
"Next week" and `2.0`, then is disabled; `insights.nav.todayButton` returns to "This week".

- [ ] **Step 2: Run and see them fail.** Run: InsightsNextPeriodTests, InsightsOwnDayTests, InsightsPeriodTests. Expected: missing members, then offset 0 instead of 1.
- [ ] **Step 3: Implement.** The day map and `LoggedDrink.day` use `day(in:)`; "oldest" becomes the earliest own day. Replace `now` with `lastDay` as the end of All Time, Year, weekday averages, the current trend side, the Your Drinks window and its cache key, and the chart's `now`. Keep `now` in the alcohol-free rule and `today` in finished months. `minAllowedOffset` is at most 0. The arrow is disabled at `maxAllowedOffset`. When `now` or `calendar` changes, a **positive** stored offset of each period becomes `clamp(offset - crossed, 0...max)`, where `crossed` is `period.offset(for: newToday, relativeTo: oldToday)` and the old today is moved into the new calendar with `day(of:in:)`; zero and negative offsets are not touched. New events clamp positive offsets to the maximum.
- [ ] **Step 4: Run and pass.** Run the new classes plus InsightsViewModelTests, InsightsZoneChangeTests, LoggedDrinkTests and the test classes in `drinkpulseTests/Features/Insights/YourDrinks/`; UI, in separate runs: InsightsNextPeriodUITests, InsightsNavigationUITests.
- [ ] **Step 5: Commit.** `git commit -m "[plan-0055] show a drink dated tomorrow in Insights and Your Drinks"`

### Task 7: History, row time and Edit Drink

**Files:**
- Modify: `drinkpulse/Features/History/HistoryViewModel.swift`, `HistoryViewModel+Pagination.swift`, `HistoryView.swift`, `HistoryCalendarQueryView.swift`, `HistoryCalendarMarks.swift`, `Components/DecoratedCalendar.swift`, `Components/EventRowStrings.swift`, `EditEventView.swift`
- Test: create `drinkpulseTests/Features/History/HistoryOwnDayTests.swift`, `DecoratedCalendarRangeTests.swift`, `drinkpulseUITests/Features/History/HistoryTimeZoneUITests.swift`; modify `HistoryViewModelTests+Pagination.swift`, `EventRowStringsTests.swift`, `DrinkFormValuesEventTests.swift`

**Interfaces:** consumes `day(in:)`, `timeZone(in:)`, `lastDay(now:drinkDays:)`, `zoneMargin`, the dataset `tomorrow`. Produces `HistoryViewModel.calendarRange(drinkDays: [Date], now: Date, calendar: Calendar) -> DateInterval` in place of `calendarRange(earliest:…)`, and `static func HistoryViewModel.calendarEvents(_ fetched: [ConsumptionEvent], month: Date, selectedDay: Date, calendar: Calendar) -> [ConsumptionEvent]`.

- [ ] **Step 1: Write the failing tests**

```swift
@Test func sections_groupByOwnDay()            // Warsaw 24 Dec 23:30 and Istanbul 25 Dec 00:30, phone New York: 24 and 25 December
@Test func range_endsAfterTomorrow_withADrinkDatedTomorrow()     // New York Tue 22 Dec: end == 24 Dec 00:00
@Test func range_endsAfterToday_otherwise()
@Test func range_startsInTheMonthOfTheEarliestOwnDay()   // Warsaw 1 Dec 00:30, phone New York: 1 December, not 1 November
@Test func calendarEvents_dropNeighbourMonths()          // a fetched 30 November drink gives no mark in December
@Test func marks_useOwnDays()
/// Newest first by instant, limit 2: Warsaw Thu 12:00, Warsaw Wed 12:00, Warsaw Tue 23:50 | cut | Istanbul Wed 00:30.
@Test func page_neverShowsADayThatAnUnfetchedDrinkCanBelongTo()   // only Thursday; Wednesday would lack its last drink
@Test func page_ofTwoBigDays_stillShowsTheWholeNewestDay()   // 40 a day, limit 50
@Test func rowTime_isTheDrinksTime()           // Warsaw 23:30, phone Istanbul: subtitle and VoiceOver label contain "11:30"
@Test func write_withoutADateChange_keepsInstantAndZone()
@Test func write_withADateChange_keepsTheZone()
```

`DecoratedCalendarRangeTests`: the day before `availableRange.end` can be selected, the end itself cannot; a selection at the end is clamped into the range.
UI, `HistoryTimeZoneUITests` with `TZ` Honolulu and dataset `tomorrow`: the list has the beer under tomorrow's date, not "Today"; the calendar opens on
"Today" with the no-drinks row and lets tomorrow be selected; Edit Drink shows tomorrow's date; after deleting the drink there, the calendar shows
"Today" again and the app still runs; Log Again adds a second beer under "Today".

- [ ] **Step 2: Run and see them fail.** Run: HistoryOwnDayTests, DecoratedCalendarRangeTests, EventRowStringsTests.
- [ ] **Step 3: Implement paging.** An unfetched drink is not newer than the oldest fetched one, so its own day is at most that instant's day in UTC+14:

```swift
let lastOpenDay = calendar.day(of: oldest.consumptionDate, in: TimeZone(secondsFromGMT: 14 * 3600) ?? calendar.timeZone)
let safe = fetched.filter { $0.day(in: calendar) > lastOpenDay }
// 1. `safe`; 2. if empty, every fetched day except the own day of `oldest`; 3. if empty, the first `pageLimit`.
```

This can hold back one day more than now until the next page loads. In the existing pagination tests pin the calendar to `Europe/Warsaw`; `overLimit_hidesTheOldestPossiblyPartialDay` then shows 6 drinks instead of 9. Record it in `execution.md`.

- [ ] **Step 4: Implement the calendar and the rows.** `HistoryView` queries the 50 first and the 50 latest drinks by instant and passes their own days; 50 covers drinks whose own day differs from the order by instant. The month and day predicate is widened by `zoneMargin` on each side and filtered with `calendarEvents`. `canSelectDate` and `clamped` use `date < availableRange.end`. When the range end moves before the selected day or the visible month, `showToday()` runs, as for the start. `sectionTitle` stays: tomorrow shows its date. `EventRowStrings.init` gets `calendar: Calendar = .current` and formats in the drink's zone. The Edit `DatePicker` gets `.environment(\.timeZone, zone)` and `.environment(\.calendar, calendar.with(zone: zone))`; the zone is read from the event once and never written.
- [ ] **Step 5: Run and pass.** Run the new classes plus HistoryViewModelTests, HistoryCalendarMarksTests, HistoryCalendarPositionTests, DrinkFormValuesEventTests, EventRowStringsTests; UI, in separate runs: HistoryTimeZoneUITests, HistoryInteractionUITests, DuplicateEditPersistenceUITests, TimeZoneChangeUITests.
- [ ] **Step 6: Commit.** `git commit -m "[plan-0055] group History by the drink's own day and edit in its zone"`

### Task 8: ADR, living docs and final checks

**Files:** create `docs/decisions/0022-drinks-keep-their-time-zone.md`; modify `docs/domain.md`, `docs/architecture.md`, `.planning/PROJECT.md`, `.planning/ROADMAP.md`, `.planning/REQUIREMENTS.md`, `.claude/context/current-focus.md`, `.claude/context/open-questions.md`, `docs/plans/INDEX.md`, `docs/DEVLOG.md` (append), `execution.md`.

- [ ] **Step 1: ADR 0022**, status Proposed until the owner accepts it: identifier and not offset or stored day; day derived in the phone's calendar; lightweight stage with the Berlin default, the measurements above and the rejected stages; identity formula unchanged; no HealthKit metadata; one-way; the CloudKit check before sync is enabled.
- [ ] **Step 2: `docs/domain.md`:** the property and its rules; "A day is a calendar day" becomes the drink's own day; a drink dated tomorrow; the last shown day and its limit of two days; Your Drinks window ("Drinks dated after today never count" is no longer true); import and restore rules; under BAC: it uses `consumptionDate` only, never a day or a displayed time.
- [ ] **Step 3: `docs/architecture.md`:** schema list and next step ("freeze V6, add `SchemaV7`"), test foundation, data transfer, widened queries, UI-test zone hook. Planning files: the index of Phase 17 becomes `SchemaV7`, if the owner agreed (Q5).
- [ ] **Step 4: Checks.** Build with 0 warnings; the 300-line command of `AGENTS.md`; coverage of the changed files (Domain 100 %, view models 90 %, Services 85 %), add missing tests; search the app for `startOfDay(for: ` with `consumptionDate` and for `TimeZone.current`: no use for a drink's day may remain.
- [ ] **Step 5: DEVLOG and commit.** Entry with decisions, API sources, rejected options and open points. `git commit -m "[plan-0055] record the time zone decision and update the docs"`
- [ ] **Step 6: Propose the full suite** (recommended: Domain, the schema and four screens changed) and give the owner the list below. Do not start the suite.

## Files

Each task lists its files; the inventory lists what stays unchanged and why.

## Tests required

| Case | Task |
|---|---|
| Warsaw to Istanbul and back | 1, 2, 4, 5, 6 |
| New York and Warsaw, both directions | 1, 4, 5 |
| Days without midnight (Santiago, Cairo) | 1 |
| Week, month and year boundary | 2, 6 |
| Midnight or zone change while the next period is shown | 6 |
| Unknown, empty or missing identifier | 4 |
| Killed migration, stores V1 to V5 | 3 |
| UI: zone change, next week, History and Edit | 2, 6, 7 |
| The five Review Focus cases | 2, 4, 6, 7 |

## Owner hand-check

Grams display, WHO, female (10 g a day). A beer is 500 ml at 5 %: 500 × 0.05 × 0.789 = **19.725 g**, shown as 19.7 g. On the simulator, set the zone with `TZ`.
Every row starts with only the named drinks.

| # | Drinks (local time, zone) | Phone | Expected |
|---|---|---|---|
| 1 | Beer Thu 24 Dec 2026 23:30 Warsaw | Istanbul, Fri 25 Dec 09:00 | Today 0 g. History: Thu 24 December, 23:30. Week bar Thu 19.7 g |
| 2 | Beer Fri 25 Dec 00:30 Istanbul | Warsaw, Fri 25 Dec 09:00 | Today 19.7 g, History 00:30 on 25 December (the instant is 22:30 on the 24th in Warsaw) |
| 3 | Beer Thu 24 Dec 20:00 New York | Warsaw, Fri 25 Dec 12:00 | Today 0 g. History 24 December, 20:00 |
| 4 | Beer Wed 23 Dec 02:00 Istanbul | New York, Tue 22 Dec 19:00 | Today 0 g; 7 and 30 days 19.7 g; History has a day "Wednesday 23 Dec", which can be selected; the 24th cannot |
| 5 | As 4 | New York, Wed 23 Dec 08:00 | Today 19.7 g; 7 days still 19.7 g, not 39.5 g |
| 6 | Beer Mon 4 Jan 2027 02:00 Istanbul (week starts Monday) | New York, Sun 3 Jan 19:00 | This week 0 g; forward to "Next week" 19.7 g, no further. After midnight the same week is "This week" |
| 7 | Beer Thu 31 Dec 2026 23:30 Warsaw | Istanbul, Fri 1 Jan 2027 | Counts in December and in 2026 |
| 8 | Beers Sat 19 Dec 20:00 New York and Wed 23 Dec 02:00 Istanbul | New York, Tue 22 Dec 19:00 | Alcohol-free streak 2 (Sun 20 and Mon 21); Wednesday does not end it before it starts |
| 9 | Edit drink 1, time to 22:00 | Istanbul | Still 24 December, shown as 22:00; in Warsaw also 22:00 |
| 10 | Log Again on drink 1 | Istanbul, Fri 25 Dec 09:00 | New beer today, 09:00; the old one stays on the 24th |
| 11 | An old backup without zones | Warsaw | Same days as before this change |

## Open questions

The default is what this plan does if the owner does not decide otherwise.

- [ ] **Q1. Record identity.** The design says that record identity carries the zone, but ADR 0018 freezes the identity formula with a golden test; a change would make already restored drinks look new. **Default:** the record carries the zone, the formula stays. Answer before Task 4.
- [ ] **Q2. Newer import without a zone onto a drink that has one.** The design gives an import without a zone the phone's zone. **Default:** that holds for new drinks; an existing drink keeps its zone, so that an old backup cannot move it. Answer before Task 4.
- [ ] **Q3. Wrong far-future dates.** The design's bound has no limit. **Default:** drinks more than two days ahead do not move the bound; otherwise one bad date from an old import would stretch every average. Answer before Task 4.
- [ ] **Q4. This Week bar for tomorrow.** Not in the design. **Default:** empty until the day starts, as now, although the 7-day amount already counts the drink. Answer before Task 5.
- [ ] **Q5. `SchemaV6` is reserved for the Phase 17 index.** **Default:** this plan takes V6 and the index becomes V7. The other way is to add the index to V6 and spare one migration. Answer before Task 3.
- [ ] **Q6. Date range of a recovered copy** (Settings). Not in the design's list. **Default:** stays in the phone's zone; it only describes the copy.
- [ ] **Q7. Trend line with a drink dated tomorrow.** Not in the design. **Default:** the current side reaches the bound too, so that the total and the trend agree. Answer before Task 6.
