# Drinks keep their time zone — design

Approved by the owner in chat on 2026-12-25.

## Why

The owner travels (Türkiye in 2027, possibly zones 5 to 6 hours away). With the app still in memory, a change of the phone's zone breaks
screens. And because a drink stores only an instant, its calendar day depends on where the phone is now: a beer at 23:30 in Warsaw moves
to the next day in Istanbul, which changes day totals, limits and alcohol-free streaks.

## Measured (temporary view model test, 2026-12-24, Warsaw ↔ Istanbul)

- Insights: total 19.725 g becomes 0 in every period after a zone change, until the events or the profile are set again. `gramsByDay` is keyed
  by the old zone's start of day.
- Today: `DashboardViewModel.calendar` is captured once and keeps the old zone for the life of the process.
- History calendar: `selectedDay` is an old-zone midnight, so after a westward change it is yesterday.

## Part 1: refresh after a zone change (first, own commits, no schema change)

- The screens react to `NSSystemTimeZoneDidChange` and check the zone when the app becomes active.
- Insights rebuilds its per-day map, Today uses the current calendar, History keeps the selected calendar day (same year, month, day).
  If the selected day was today, it stays on today.
- History List, search results and the date image of the Today button also follow the change.
- Regression tests for both directions.

## Part 2: a drink keeps the zone it was logged in

**Rule:** a drink belongs to the calendar day, and shows the time, of its own zone. "Today" is the current day in the phone's zone.

- New optional stored property on `ConsumptionEvent`: the IANA identifier (for example `Europe/Berlin`). `consumptionDate` stays the absolute instant.
- A day is derived, never stored. A calendar day of the drink's zone is mapped to the same year, month and day in the phone's calendar.
- Every new drink, also from Log Again, gets the phone's zone. Edit shows and edits the time in the drink's zone and never changes the zone.
- `SchemaV6`. `SchemaV5` is frozen as a self-contained snapshot. The V5 → V6 migration writes `Europe/Berlin` to every existing drink. The
  owner is the only user with V5 data and logged in Poland and Germany, which share the same time. Migration rules in `AGENTS.md` and
  ADR 0017 / 0021 apply (killed migration, golden hashes, property coverage). **One-way:** an older build cannot open a V6 store.
- Missing or unknown identifier (for example a hand-edited file): the phone's zone is used for display and grouping.
- Backup export and import, restore of a recovered copy and record identity carry the zone. An import without one (old backup,
  DrinkControl) gets the phone's zone.
- Applies to Today, Insights, Your Drinks, History (list, paging, calendar, marks, search), log feedback haptic and the weekly summary.
  Rolling limits (7 and 30 days) use the same days.

### A drink dated tomorrow

Example: 02:00 Wednesday in Istanbul, then a flight to New York where it is still Tuesday evening.

- The drink stays on Wednesday. Today does not count it until Wednesday starts there. The rolling 7-day and 30-day amounts count it at once.
- One shared bound: the later of today and the day of the latest drink. The History calendar and Insights both use it.
- History calendar: the range and the selectable days reach the bound; today stays the default. Later days stay blocked.
- Insights: weekday averages, Year and All Time reach the bound instead of `now`. If the bound lies in the next week, month or year, the
  forward arrow goes there and no further. Insights still opens on the current period, and "Today" returns to it. When midnight makes the
  shown next period the current one, the user stays on it.
- Your Drinks follows the same periods and bound.
- Tomorrow does not count as alcohol-free and does not enter a streak until it arrives.
- Without such a drink, nothing changes.

## Non-goals and accepted limits

- No time zone row in the forms (owner). A time typed by hand for another zone than the phone's is stored wrong; accepted.
- No BAC. `docs/domain.md` records that BAC, when added, uses `consumptionDate` only, never a day or a displayed time.
- No change of the gram, limit or calorie formulas. The assignment of drinks to days does change; the owner gets a list of cases to check by hand.

## Approaches

- **Zone identifier, day derived (chosen).** Handles daylight saving time and later edits of the date.
- UTC offset: wrong after an edit that crosses a daylight saving change.
- Stored local day: has to be corrected on every edit, and loses the time of day in the zone.
- Old drinks without a zone: rejected, because the old history would keep moving.
- A drink dated tomorrow counted today and again after midnight: rejected, it would enter two daily limits.

## Left to the builder

Names, file split, how SwiftData queries are widened before the exact in-memory day filter, and test structure.
