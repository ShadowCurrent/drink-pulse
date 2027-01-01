# 0024 — Widget summary file in an App Group

**Status**: Superseded by [ADR-0025](0025-store-in-the-app-group.md)  
**Date**: 2027-01-01  
**Superseded**: 2027-01-01

## Context

The Home Screen widgets (plan 0058) show the numbers of the Today screen. A widget is a separate process and cannot read the container of the app, so
something has to be shared through an App Group. The project rule was to write no app data outside the app container, because the history is health data.

There is a trap: `ModelConfiguration` uses `groupContainer: .automatic` by default. As soon as an app has an App Group, SwiftData puts its store there. A test
build with the entitlement and without an opt-out created a new, empty store in the group, and the history in Application Support looked lost.

## Decision

1. **The app writes a small summary file, `widget-summary.json`, to the App Group `group.com.haniewicz.drinkpulse`.** The widget only draws it. The file covers
   today and the next 29 days, so a new day shows at midnight although the app is not opened.
2. **The SwiftData store stays in the app container.** `StoreBootstrap.productionConfiguration` passes `groupContainer: .none`, and so must every new on-disk
   configuration of the app without an explicit URL. `StoreBootstrapTests+Location` pins it.
3. **All numbers come from `DashboardViewModel`,** through `WidgetSummaryBuilder`. The extension calculates nothing.
4. **The file is the one exception to "no app data outside the app container"** (owner, 2027-01-01). It holds amounts, limits, percents and day counts, and no drink
   names, notes, prices, times or body data. It is excluded from backups and written with complete file protection.
5. **Only the extension has the Data Protection entitlement** (`NSFileProtectionComplete`), so WidgetKit shows a placeholder while the iPhone is locked. On the app
   it would change the protection of the store.
6. **The link scheme `drinkpulse://` is not registered.** A widget opens its own app without that, and no other app or web page can open Add Drink.

## Consequences

- The widget is as new as the last run of the app. After 30 days it asks to open the app. After a journey it keeps the days of the old zone until then.
- A change of the format needs a new `WidgetSummary.currentVersion`. Another version reads as "no file", never as 0.
- A widget that logs a drink is not possible this way; it would need a new decision.
- On a locked iPhone an update is not written; the next time the app is used writes it.

## Alternatives rejected

- **A shared store in the App Group:** better for logging from a widget, but the store would have to move, and the recovery code of ADR 0017 with it. The widget
  would also need the models and the migration plan.
- **`privacySensitive()` instead of the entitlement:** it redacts only texts; the ring and the bars would still show the level on a locked iPhone.
- **7 days, or a note after some days without opening the app:** the owner chose 30 days without a note.
