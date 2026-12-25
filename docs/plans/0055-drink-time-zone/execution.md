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
