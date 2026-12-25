# 0022 — Drinks keep the time zone they were logged in

**Status**: Proposed  
**Date**: 2026-12-25

## Context

A drink stored only an instant, so its calendar day depended on where the phone is now. A beer at 23:30 in Warsaw moved to the next day in
Istanbul, and with it day totals, limits and alcohol-free streaks. The owner travels across several time zones in 2027.

The rule the owner approved (plan 0055): a drink belongs to the calendar day, and shows the time, of its own zone. "Today" is the current day
in the phone's zone.

## Decision

1. **`ConsumptionEvent.timeZoneIdentifier: String?` stores the IANA identifier** (for example `Europe/Berlin`). `consumptionDate` stays the
   absolute instant. Every new drink, also from Log Again, gets the zone of the phone; Edit Drink works in the zone of the drink and never
   changes it. Without an identifier, or with an unknown one, the zone of the phone is used.
2. **The day is derived, never stored.** `ConsumptionEvent.day(in:)` maps the year, month and day in the drink's zone to the start of the same
   day in the phone's calendar. Screens fetch by instant, two days wider on each side, and then filter by that day.
3. **`SchemaV6` with the lightweight stage `v5ToV6`.** The property has the default `"Europe/Berlin"`, which SwiftData writes into every
   existing drink. The owner is the only user with such data and logged it in Poland and Germany, which share the same time. `init` always
   assigns a zone, so the default never reaches a new drink. `SchemaV5` is frozen as a snapshot of its unchanged shape.
4. **Backup and restore carry the zone** under the optional key `timeZone`; the bundle version stays 2. A new drink without one gets the phone's
   zone. A newer import without one leaves the zone of an existing drink alone, so that an old backup cannot move it.
5. **The identity formula of ADR 0018 does not change.** The zone is no part of it. Otherwise drinks that were already restored from a copy of
   the first schema would look new.
6. **No `HKMetadataKeyTimeZone` in Apple Health.** The key is optional there, and the sample keeps the instant.
7. **The 7-day and 30-day amounts always cover exactly 7 and 30 days.** The window ends at the last shown day: today, or the day of a drink dated
   tomorrow, at most two days ahead. Such a drink counts at once, and the oldest day leaves the window. The owner approved this on 2026-12-25.

### Evidence for the stage

- Measured on macOS 27.3 with a scratch package, not with the app: all existing rows held `Europe/Berlin` after the stage; an explicit other zone
  and an explicit `nil` in new rows stayed as written.
- In the same package 60 runs with 150,000 rows were killed with SIGKILL at spread moments: 33 stores were still V5 and 27 were V6 with every zone
  filled. There was no other state, and every store opened with all rows.
- In the app on the iPhone 18 Pro simulator (iOS 27.3), stores of V1 to V5 read `Europe/Berlin` on every drink, and all other fields are
  unchanged (`MigrationV5ToV6Tests`). Apple does not document that a default fills existing rows, so these tests pin it.

## Consequences

- A drink stays on its day and keeps its time wherever the phone is. Day totals can differ from earlier builds; no gram, limit or calorie formula
  changed.
- **One-way.** An older build cannot open a V6 store. No build with V6 goes to a device without the owner's explicit approval, and the owner's
  iPhone needs a fresh backup export before the update.
- After a flight west a drink can be dated tomorrow. The rules are in `docs/domain.md`, "The day of a drink".
- A time typed by hand for another zone than the phone's is stored wrong (accepted by the owner; the forms have no zone row).
- Add Drink left open during a flight keeps its instant but gets the zone at saving, so the drink can land on the next day (accepted).
- The last stage stays lightweight, so ADR 0021 needs no change.
- **Before CloudKit sync is enabled:** the default is also what a synced record without the field reads as, so such a drink would silently count as
  logged in Berlin. This has to be checked and decided first.
- The index of Phase 17 was planned as `SchemaV6` and becomes `SchemaV7`.

## Alternatives rejected

- **A UTC offset:** wrong after an edit of the date across a daylight saving change.
- **A stored local day:** has to be corrected with every edit and loses the time of day in the zone.
- **No zone for old drinks:** the old history would keep moving with the phone.
- **A custom stage that fills the zone in `didMigrate`:** after a kill the metadata already names V6 while the zones are empty, and ADR 0021 cannot
  tell this from a finished migration.
- **A lightweight stage and a fill at launch:** needs a marker, and an empty zone would have two meanings.
- **A 7-day window that starts from today and has no end:** with a drink dated tomorrow it covers eight days and can report a weekly limit as
  exceeded that no seven days exceed.
- **Counting a drink dated tomorrow today and again after midnight:** it would enter two daily limits.
