# 0055 — Execution Log

Append-only. Never edit or delete previous entries.

---

## 2026-12-25 — Task 1: a zone change reaches Today and Insights

### Done
- `onCurrentDateChange` gives the date and the calendar together and also reacts to `NSSystemTimeZoneDidChange`; `DateSource` got `calendar`.
- Insights rebuilds its amounts per day when the calendar differs, Today takes the new calendar. Dates on both screens are shown in the zone of
  the calendar (`Date.FormatStyle.inZone(of:)`). `HistoryView` ignores the calendar until Task 2.
- `Calendar.day(of:in:)` and `Calendar.with(zone:)` for Part 2; test helper `TestZone`.
- Red on a skeleton without behaviour: 24 of 36 results failed; the Insights total was 0 instead of 19.725 g in all four periods and both
  directions, as measured in the design.

### Discoveries
- `DashboardViewModel` already followed a calendar that was set from outside; the defect was in `DashboardView`, which never set it. So
  `today_followsTheNewCalendar` was green on the skeleton. The view is covered only by "reads the clock and calendar again".

### Sources
- Foundation `NSSystemTimeZoneDidChange` ("posted when the time zone changes"; interoperates with `TimeZone.SystemTimeZoneDidChangeMessage`),
  used through `onReceive` like `NSCalendarDayChanged` in the same modifier. `Date.FormatStyle.timeZone` and `calendar` are separate properties,
  so the zone has to be set on the style itself. The app's minimum is iOS 27.0.

### Deviations from plan
- Tests added beyond the plan: `with(zone:)`, no rebuild for an equal calendar, and period labels in the zone of the calendar.

### Verification
- iPhone 18 Pro simulator, iOS 27.3: 280 passed, 0 failed (the four classes of this task plus `InsightsViewModelTests`, `InsightsPeriodTests`,
  `DashboardViewModelTests`); 0 build warnings.

## 2026-12-25 — Task 2: a zone change reaches History and the Today button

### Done
- `HistoryCalendarPosition.moved` keeps today on today and any other day on its year, month and day. `HistoryView` keeps the calendar of the
  phone and passes it on; `DecoratedCalendar` gets a new identity per zone.
- The History list, the search results and the date image of the Today button use `onCurrentDateChange` instead of their own notifications.
  Titles of days are formatted in the zone of the calendar.
- Debug hook `-dp_uitest_switch_zone` and `TimeZoneChangeUITests`.
- **Part 1 is complete and can ship without Part 2.**

### Correction of the entry for Task 1
- "Dates on both screens are shown in the zone of the calendar" says too much. These labels still format in the zone of the phone:
  `InsightsViewModel+YourDrinksText.swift:84`, `HealthMetricsCard.swift:86`, `AlcoholAreaChart.swift:37-38`, `ThisWeekCard.swift:36,58`.
  In the app both zones are the same after the refresh. The labels are not changed.

### Discoveries
- `TZ` in the launch environment and the switch in the running app work on the simulator, so the mechanism of the plan is proven.
- The subtitle of Today (date and guideline) is not in the accessibility tree, only the title of the navigation bar is. The UI test reads the
  bars of This Week instead. Their names come from a formatter with the zone of the phone, so with an old calendar the beer still stands on the
  right weekday name; only the order of the bars shows the error. The test checks both.
- After Task 1 the Insights total stays right even if the view ignores the new calendar, because the view model is then old but consistent. A
  second Insights test therefore checks the dates of All Time on Your Drinks.

### Deviations from plan
- `HistoryCalendarQueryView` changed too: it read `Calendar.current` itself and has to use the calendar that is passed on.
- Tests added beyond the brief: the Today and the second Insights UI test, the row time in the History UI test, today with an unchanged date and
  with an earlier month in `HistoryCalendarPositionTests`, and the list and the search results in `CurrentDateRefreshTests`.
- `DashboardZoneChangeTests` also checks the grams of today's bar before and after the change.

### Open
- Rare: an earlier day is selected, the current month is shown, and a flight west goes back over the start of that month. The visible month then
  lies after the last available one; `DecoratedCalendar` shows the last month, but its marks are missing until the user pages or taps Today.
- The date image of the Today button exists only in the vertical bar of iPhone Duo and is not tested after a zone change.

### Verification
- Red first: the position, title, list and search tests failed; the History UI test showed "Yesterday, 0 drinks". With the calendar ignored in
  `DashboardView` and `InsightsView`, and with the rebuild of the amounts removed, the matching UI tests failed; the code was then restored.
- iPhone 18 Pro simulator, iOS 27.3: 69 results passed, 0 failed (seven unit test classes and `TimeZoneChangeUITests`). No build warning in a
  changed file; `HistorySegmentBarFitUITests.swift` has older actor isolation warnings.

## 2026-12-25 — Task 3: SchemaV6 stores the time zone of a drink

### Done
- `SchemaV5` is a frozen snapshot of its unchanged shape. Its golden row matched before anything else changed, and the row was not edited.
- `ConsumptionEvent.timeZoneIdentifier`, `SchemaV6` on the live classes, and the lightweight stage `v5ToV6`.
- **The fill works in the app:** every drink of a V1, V2, V3, V4 and V5 store reads `Europe/Berlin` after the migration, and all other fields are
  unchanged. No custom stage is needed.
- From here **no build may reach a device without the owner's explicit approval**: an older build cannot open a V6 store.

### Discoveries
- This Mac is in `Europe/Berlin`, so `newDrink_getsThePhonesZone_notTheDefault` cannot fail here if `init` used the wrong zone. It was therefore
  also run with the test process in `Asia/Tokyo` (`TEST_RUNNER_TZ`), where it can. `explicitZoneAndNil_surviveAReopen` proves in every zone
  that `init` replaces the default.
- A failing last stage no longer leaves a V4 store unchanged, because `v4ToV5` has already rewritten it. The rollback restores the backup as before.

### Deviations from plan
- `v5Copy_isReadWithBerlin` checks the scratch store that `RecoveredCopyReader` migrated, because `ExportRecord` gets its zone only in Task 4.
- `StoreDiskUsageTests`: the test of an unchanged failed migration starts at V5 now; the other three still start at V4 and go through two stages.
  No bound changed. The tests with throwing plans in `StoreOpenCoordinatorEndToEndTests` start at V5 for the same reason.
- The coverage registry has a new field for properties that a stage fills (`filledDescriptions`), with a check against the live default and a
  test of that check.
- The two Tokyo runs used `xcodebuild`: Xcode MCP cannot pass an environment variable to a test run.

### Open
- `docs/architecture.md` still names `SchemaV5` as the live shape. The plan updates the living docs in its last task.

### Verification
- Red first: the property was missing (build error). Mutation with the process in `Asia/Tokyo`, no default and a fixed zone in `init`: all 7 tests
  of `MigrationV5ToV6Tests` failed; the code was then restored.
- iPhone 18 Pro simulator, iOS 27.3: 396 results passed, 0 failed (32 unit test classes). A clean build has no warning in a changed file.

## 2026-12-25 — Task 4: own day, last day, and the zone in backup, import and restore

### Done
- `ConsumptionEvent.timeZone(in:)` and `day(in:)`, `Calendar.lastDay(now:drinkDays:)` and `Calendar.zoneMargin`. No screen uses them yet.
- `ExportRecord` carries the zone under the key `timeZone`; the bundle version stays 2. A new drink without a zone gets the phone's zone, in an
  import and in a restore. A newer record without a zone leaves the stored zone (Q2). The identity formula of ADR 0018 is unchanged (Q1).
- `DrinkControlImporter` reads the wall times in one zone and stores the same zone.
- From the review of Task 3: the restore test for a throwing `didMigrate` runs from V4 and V5 and compares the uuids of the drinks. **A V4 store
  gets its data back** when `v4ToV5` committed and `v5ToV6` throws. `v5Copy_isReadWithBerlin` also checks the records the reader returns.

### Discoveries
- `lastDay` counts calendar days, not 48 hours, because two days are 47 or 49 hours when the clocks change.
- The furthest real drink is two days ahead: at 23:30 in Pago Pago it is 00:30 two dates later in Kiritimati.

### Deviations from plan
- `importCSV` has a last parameter `zone` with the phone's zone as default, so a test can pass a zone that is not the one of the Mac.
- Tests added beyond the brief: the furthest zones, the two-day bound, the clock change, `timeZone(in:)`, `zoneMargin`, a restore without a zone,
  and `DrinkControl` with an explicit zone.

### Verification
- Red first: missing members, then 19 failures on a skeleton without behaviour. The first version of `TimeZoneTransferTests` used a future date
  that the import rejects; with a valid date 7 of its 11 results still failed for the right reason.
- iPhone 18 Pro simulator, iOS 27.3: 229 results passed, 0 failed (18 unit test classes).
- This Mac is in `Europe/Berlin`, so five classes also ran with the process in `America/New_York` (`TEST_RUNNER_TZ` with `xcodebuild`, which
  Xcode MCP cannot pass): with every fallback changed to Berlin 6 tests failed; with the real code all 44 passed.

## 2026-12-25 — Task 5: Today, log haptic and weekly summary count by the drink's own day

### Done
- Commit `73509d2f`, from the review of Task 4: `DataImporter.importData` and `RestoreMerge.apply` have a last parameter `zone` with the phone's zone
  as default, and `Calendar.lastDay` normalises its input days. A record without a zone still leaves the zone of an existing drink alone.
- Today, the 7-day and 30-day amounts, the week, its bars and the alcohol-free days use `day(in:)`. The bar of a drink dated tomorrow stays
  empty until that day starts (Q4). No gram, limit or calorie formula changed.
- The log haptic fetches two days more, and only drinks whose own day is today count.
- The weekly summary reads one window of two weeks, widened on both sides, and one older drink only when the window has none before last week.

### Discoveries
- Own days are starts of day, so the first day of a period has to be one too. When today starts at 01:00 (Santiago, 6 September), going back
  6 or 29 days gives 01:00, and the whole first day was lost. The start is normalised now, with a test.
- Speed of `test_dashboard_compute_1000events`: 0.030 s before, 0.048 s with a day derived for every drink. `TimeZone(identifier:)` is not the
  cause (0.09 ms per 1000 drinks); reading the zone from the model (1.1 ms) and `startOfDay` (1.6 ms) are, in every pass. The instant is
  now checked first, which rejects old drinks: 0.033 s. Rejected: stored own days, because an edit of a drink in place would not refresh them.

### Deviations from plan
- Two existing tests needed more than a fixed zone in the fixture; both edits were approved before they were made, and no expected value changed:
  - `fetchFailure_leavesThePendingRequestUntouched` runs for two reads instead of three, because the service reads at most twice. The store is
    empty, so the second read happens, and the call count proves that the failing read was reached.
  - `today_followsTheNewCalendar` uses a drink without a zone. It expects the same drink on today in Istanbul and in Warsaw, on two different
    dates, which no drink with a zone can do. The test is about the calendar of the view model.
- Tests added beyond the brief: the old edge of 30 days and of the week, the Santiago edge, the first alcohol-free day, the bar of tomorrow, and
  three more cases of the weekly summary.

### Open
- The widened fetch of the log haptic has no direct test, because it is private in `RootShellView`. `LogFeedbackTests` covers the filter by day.

### Verification
- Red first: 3 failures for the first commit, 14 for the second (19.725 where 0 is right, and the reverse).
- iPhone 18 Pro simulator, iOS 27.3: 205 results passed, 0 failed (12 unit test classes and `DashboardUITests`). No build warning.

## 2026-12-25 — Task 6: Insights and Your Drinks count by the drink's own day and reach the next period

### Done
- The amounts per day, the first day, the spend and Your Drinks use `day(in:)`. No gram, limit or calorie formula changed.
- `InsightsViewModel.lastDay` is stored and refreshed with the events, `now` and the calendar. It ends All Time, Year, the weekday averages, the
  current side of the trend (Q7), the Your Drinks window and the elapsed part of the chart. The alcohol-free rule keeps `now`, finished months
  keep today.
- The forward arrow reaches the next week, month or year when the last day lies there, and no further. At midnight, after a zone change and with
  new drinks only a positive offset moves, so the shown next period stays on screen when it becomes the current one.
- Dataset `tomorrow` for UI tests, and the strings "Next week", "Next month" and "Next year".

### Existing tests changed (approved before the edit, no expected value changed)
- Three tests or fixtures pinned the rule that the design replaces: every drink dated after today is ignored. A drink one or two days ahead counts
  now, a wrong date further ahead does not, so their drinks moved to three days ahead: `trendWindows_partialWeek_comparesSoFarWithWholePreviousWeek`,
  the fixture of `YourDrinksAlcoholFreeTests`, and `drinkDatedAfterToday_isIgnored`, now `drinkDatedMoreThanTwoDaysAhead_isIgnored`.
- The fixture of `InsightsZoneChangeTests` has no zone, because `rangeLabel_usesTheCalendarsZone` expects the day of the phone.
  `InsightsOwnDayTests.calendarChange_keepsTheOwnDay` covers a drink with its own zone while the calendar changes, in both directions.

### Discoveries
- Prices are stored with their own day in the same pass as the amounts, so no day is derived while a screen renders. One run each, before and
  after: Insights with 1,000 drinks 0.022 and 0.024 s, Your Drinks with 10,000 drinks 0.313 and 0.344 s, its period switch 0.077 s in both.
- `-AppleLocale en_US@fw=<weekday>` sets the first weekday on the simulator too.
- The UI tests report the runtime issue "Invalid frame dimension". Runs before this task have it as well.

### Deviations from plan
- Labels named in the entry for Task 2 now use the zone of the calendar: the month names of Your Drinks, the highest day, the month letters of By
  Month, and the spoken and selected dates of `AlcoholAreaChart`. The bins, the visible axis and the selection of that chart stay on the calendar of
  the phone (accepted: in the app both are the same).
- Tests added beyond the brief: midnight in every scope and on the current period, a zone change together with midnight, the trend, the cache of
  Your Drinks, All Time from the own day, and the zones of the labels.

### Sources
- `Date.FormatStyle.timeZone` (Foundation), through `inZone(of:)` from Task 1. No new Apple API.

### Verification
- Red first on a skeleton: 23 of 87 results failed. `calendarChange_keepsTheOwnDay` failed in both directions with the rebuild of the amounts
  removed; the code was then restored. `InsightsNextPeriodUITests` was written with the code and was not seen failing.
- iPhone 18 Pro simulator, iOS 27.3: 315 results passed, 0 failed (13 unit test classes, `InsightsNextPeriodUITests`, `InsightsNavigationUITests`);
  `InsightsLiveUpdateUITests` passed before the test edits. No build warning in a changed file.

## 2026-12-25 — Task 7: History, the time in a row and Edit Drink use the zone of the drink

### Done
- List, search results, calendar marks and the selected day group by `day(in:)`. A row shows and speaks the time of the drink's zone.
- The calendar ends after the later of today and the latest drink day (`Calendar.lastDay`); that day can be selected, later ones cannot. The range
  comes from the own days of the 50 first and the 50 latest drinks. The query by instant is two days wider on both sides and is filtered by own day.
- `HistoryCalendarPosition.isInside` decides when the calendar returns to today: the oldest drink or one dated tomorrow was deleted, or a flight west
  went back over the start of the month. This closes the open point of Task 2 about missing marks.
- `DecoratedCalendar` clamps to the last selectable day. The exclusive end of the range lies in the next month on the last day of a month.
- Edit Drink reads the zone once, for its date picker, and never writes it.
- `HistoryCalendarList.calendar` has no default any more.

### Correction
- The entry for Task 2 says that `DecoratedCalendar` shows the last month when the visible month lies after the range. Measured, it showed the
  next one, because the clamp went to the exclusive end of the range.

### Discoveries
- Kiritimati is 13 hours ahead of Berlin in winter, so before 11:00 in Berlin both have the same date. A test that compares only dates cannot see
  then that a new drink got the wrong zone. `test_drinkLoggedInTheApp_keepsItsDate_afterTheFlight` checks the time in the row too.
- Two tests of `TimeZoneChangeUITests` were already red after Tasks 5 and 6 (`test_today_showsTheWeekOfTheNewZone`,
  `test_insightsAllTime_showsTheDayOfTheNewZone`), because those tasks did not run this class. A run before the first change of this task showed it.

### Deviations from plan
- Paging holds back up to one day more, as planned: `test_listPage_overLimit_hidesTheOldestPossiblyPartialDay` shows 6 drinks instead of 9. The drinks
  of these tests have the zone `Europe/Warsaw`, like the calendar.
- `updateSelectableDates()` is called when the range changes, because the selectable days follow the range now.
- Tests added beyond the brief: a live `UICalendarView` that loses the shown month, a delete while other drinks remain, and a row without a zone.

### Existing tests changed (approved before the edit, no expected value changed)
- `TimeZoneChangeUITests` seeds a drink without a zone (new Debug dataset `nozone`). The class tests which zone a screen uses, and only such a drink
  follows the phone. Besides the two tests above, `test_historyCalendar_staysOnToday` needed it, because a row keeps the time of its zone now.

### Open
- Accepted: a run of `HistoryTimeZoneUITests` across midnight in Honolulu (10:00 UTC) can fail.
- Accepted: when the safe days of a page are empty, the page still shows every day except the one of the oldest fetched drink. Such a day can lack a drink from
  a zone further east until the next page loads.

### Sources
- UIKit `UICalendarView.availableDateRange`, `setVisibleDateComponents(_:animated:)` (the date must be in the range),
  `UICalendarSelection.updateSelectableDates()` (call it after the selectable dates change) and `dateSelection(_:canSelectDate:)`.
- SwiftUI `EnvironmentValues.calendar` and `timeZone` ("views should use when handling dates"), set on the `DatePicker`.

### Verification
- Red first on a skeleton: 14 of 81 unit results and all 4 UI tests failed. With a fixed `Europe/Berlin` in `init`, the test through the real Add Drink
  sheet failed ("logged at 10:29 AM" instead of 11:29 PM); the code was then restored.
- iPhone 18 Pro simulator, iOS 27.3: 89 unit results of 8 classes, `HistoryTimeZoneUITests`, `HistoryInteractionUITests`,
  `DuplicateEditPersistenceUITests` and `TimeZoneChangeUITests` passed. No unit test class covers `UITestSeed`. No build warning in a changed file.

## 2026-12-25 — Task 8: findings of the reviews, ADR 0022 and living docs

### Done
- Commit `24fee6ab`, from the reviews:
  - `LogFeedback.fetchStart` is the start of the fetch for the haptic, so it has a test now: a drink of 25 December 02:00 in Tokyo lies before the
    midnight of a phone in New York, is fetched and gives the warning. This closes the open point of Task 5.
  - `periodSpend` ends at the last shown day in Year and All Time, like the total. A priced drink with a wrong date three days ahead was counted.
  - Tests that `maxAllowedOffset` and `periodSpend` report their changes, comments on `weeklyGrams`, `setOffset` and `InsightsNextPeriodUITests`.
  - `HistoryTimeZoneUITests` saves Edit Drink twice for a drink from another zone: another field, then the time. Day header and zone stay.
  - `DecoratedCalendarRangeTests` polls instead of sleeping. The actor isolation warnings of `HistorySegmentBarFitUITests` are gone: the launch
    moved out of the nonisolated `setUpWithError`.
- ADR 0022 (Proposed), `docs/domain.md`, `docs/architecture.md`, `README.md`, the planning files (the Phase 17 index becomes `SchemaV7`, Q5) and
  the context files.

### Discoveries
- `element(boundBy: 1)` on the buttons of a compact `DatePicker` returned the date, although the hierarchy lists it first. The UI test taps by position.
- The simulator run needs the minute of the drink to be above 0, so the new test waits for up to one minute at the full hour.
- `docs/domain.md`, "Export regeneration", describes a content signature that no longer exists in the code. Older than this plan, not changed.

### Checks
- Clean build of the app and all test targets: no compiler warning; only `appintentsmetadataprocessor` reports that it skips the metadata extraction. No
  Swift file is above 300 lines.
- Search of the app: no `startOfDay(for:)` with `consumptionDate`, no `TimeZone.current`. `AppVersionInfo` uses `.current` for the build date only.
- Coverage of the changed files was not measured in this task, because no test may run any more (see below).

### Verification
- Red first: the fetch start (25 December 05:00 UTC, after the drink at 24 December 17:00 UTC) and the spend (5.0 instead of nil). The two observation tests
  were green at once; with `lastDay` and `pricesByDay` excluded from observation both failed. The new UI test failed with a `save()` that writes the
  zone of the phone. The code was then restored.
- iPhone 18 Pro simulator, iOS 27.3: `LogFeedbackTests`, `InsightsOwnDayTests`, `InsightsViewModelTests`, `DecoratedCalendarRangeTests` and
  `HistorySegmentBarFitUITests`, 146 results passed, 0 failed.
- **The owner stopped the broad UI run on 2026-12-25.** After `24fee6ab` these classes passed, one class per run (number of tests): `TimeZoneChangeUITests` 5,
  `HistoryTimeZoneUITests` 5, `HistoryDaySectionsUITests` 4, `HistoryInteractionUITests` 18, `HistorySwipeActionsUITests` 6, `HistorySearchUITests` 11,
  `EditDrinkPushUITests` 6, `UnsavedEditUITests` 4, `EditDeleteConfirmationUITests` 3, `DuplicateEditPersistenceUITests` 2,
  `HistoryAccessibilityAuditUITests` 7, `EditDrinkAccessibilityAuditUITests` 3, `InsightsUITests` 7, `InsightsNavigationUITests` 6, `InsightsNextPeriodUITests` 1.
- `InsightsLiveUpdateUITests` was stopped and has no result. Not run: `InsightsStreakUITests`, `InsightsTrendUITests`, `YourDrinksUITests`,
  `DashboardUITests`, `DashboardAlcoholFreeUITests`, `TodayLimitToleranceUITests`, `UnusableStoredAmountUITests`, `AddDrinkFlowUITests`, `ExportUITests`,
  `CSVImportUITests`, `RecoveredDataUITests`, `PolishLocaleUITests`.
- Decision of the owner on the full suite: the unit tests (`drinkpulseTests`) at the end of the plan. The result follows in a later entry.

## 2026-12-25 — Final review, its fix, and the end of the plan

### Final review
- The whole range of the plan was reviewed: no critical finding, one important one. The 7-day and 30-day amounts started 6 or 29 days before today and had
  no end. With a drink dated tomorrow they covered 8 or 31 days, so Today could report the weekly limit as exceeded although no seven days exceed it.
- The owner approved the change of this limit behaviour on 2026-12-25.

### Done
- Commit `63bfefed`: the window ends at `Calendar.lastDay(now:drinkDays:)` and starts 6 or 29 calendar days before it. A drink dated tomorrow still counts at
  once. A date more than two days ahead is in neither amount any more. Without such drinks nothing changes. No gram, limit or calorie formula changed.
- Only drinks with a recent instant are asked for their day to find the last day, so the days of old drinks are not derived.
- `docs/domain.md` and ADR 0022 have the rule. They also record an accepted limit: Add Drink left open during a flight keeps its instant but gets the zone at
  saving, so the drink can land on the next day.

### Extra row for the owner's hand-check
`plan.md` is frozen, so the row is here. Grams display, WHO, female (50 g a week). A drink is 250 ml at 5 %: 250 × 0.05 × 0.789 = 9.8625 g.

| # | Drinks (local time, zone) | Phone | Expected |
|---|---|---|---|
| 12 | One drink each on 16, 18, 19, 20 and 21 Dec 2026 at 20:00 New York, and one on Wed 23 Dec 02:00 Istanbul | New York, Tue 22 Dec 18:00, and again on Wed 23 Dec 00:05 | 7 days 49.3 g both times (17 to 23 December), no "Over Weekly Limit" card. Before the fix it was 59.2 g with the card on Tuesday. 30 days 59.2 g |

`TZ` sets only the zone of the app, not its clock. Rows 4 to 8, and this one, need the real date, or the unit tests stand in for them.

### Verification
- Red first: 5 of 15 results of `DashboardOwnDayTests` failed (60 g instead of 50 g with `.exceeded`; 30 days 59.175 g instead of 39.45 g; wrong dates counted).
- After the fix, iPhone 18 Pro simulator, iOS 27.3: `DashboardOwnDayTests`, `DashboardViewModelTests`, `DashboardZoneChangeTests` and `LogFeedbackTests`,
  117 tests (130 results) passed, 0 failed. No build warning. The owner limited this fix to these classes.
- All unit tests (`drinkpulseTests`, the owner's choice): 2063 passed, 0 failed, on `24fee6ab`, **before** this fix.
- Coverage from that run: `InsightsViewModel` 96 %, `Navigation`, `HealthMetrics` and `TrendWindows` 100 %, `DashboardViewModel` 99 %, `HistoryViewModel` 97 %,
  `WeeklySummaryService` 97 %, `ConsumptionEvent+Day` 100 %, `Calendar+Days` 97 %, `DataImporter` 95 %, `DrinkControlImporter` 97 %.
  `Calendar+Days` is below the target of 100 % for `Domain/`.
- `InsightsLiveUpdateUITests`: 5 of 5 passed on `b61f0be2`, at the owner's request.
- UI classes that were not run: `InsightsStreakUITests`, `InsightsTrendUITests`, `YourDrinksUITests`, `DashboardUITests`, `DashboardAlcoholFreeUITests`,
  `TodayLimitToleranceUITests`, `UnusableStoredAmountUITests`, `AddDrinkFlowUITests`, `ExportUITests`, `CSVImportUITests`, `RecoveredDataUITests`,
  `PolishLocaleUITests`. No UI test ran after the fix, and none covers it.
- The full suite was not run (owner decision).
