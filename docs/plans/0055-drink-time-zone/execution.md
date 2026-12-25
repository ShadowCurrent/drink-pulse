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
