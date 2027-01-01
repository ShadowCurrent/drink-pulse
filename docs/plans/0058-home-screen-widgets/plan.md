# 0058 — Home Screen widgets

**Status**: draft
**Size**: medium
**Created**: 2027-01-01

## Summary

One "Today" widget in three sizes for the iPhone Home Screen. It shows how much alcohol was logged against the limit, without opening the app, and has an Add Drink link that opens the app on Add Drink.

## Context

Today the user has to open the app to see the amounts or to start logging. The owner wants widgets that only inform; a drink is never logged from the widget itself (2027-01-01).

## Scope

### In

| Size | Content |
|------|---------|
| Small | today: amount, limit, percent ring; round + link |
| Medium | today and 7 days, each with amount, limit and ring; Add Drink |
| Large | as medium, plus the bars of this week with the daily limit and the alcohol-free streak |

- Without a profile: amounts only, no limit, ring or status, as in the app (15 D-16).
- Amounts use the unit of the profile (grams, standard drinks or units), formatted by the app.
- Tapping outside the link opens the app.

### Out

- Logging from the widget, Lock Screen widgets, controls, Live Activities, Apple Watch, user configuration.

## Approaches

- **A. Summary file (chosen by the owner, 2027-01-01).** The app calculates the values and writes a small file to an App Group; the widget only draws it. Apple describes this in `TimelineProvider` ("Refresh widgets efficiently"). The history stays where it is, and the calculations are not duplicated.
- **B. Shared store.** The widget opens the SwiftData store in the App Group. Also common, and better for logging from a widget, but the store would move and the recovery code of ADR 0017 would have to change and be tested again. No benefit for a widget that only informs.

## Design

- **Summary:** for today and the next 29 days, the values the three sizes need, calculated by the existing `DashboardViewModel` with a later `now`. No change to the calculation module. No drink names, notes, prices or times in the file.
- **Timeline:** one entry per day at midnight, so the new day shows without opening the app. After the last day: "Open DrinkPulse to update".
- **Refresh:** the app writes the file and reloads the timelines after every change of drinks, profile or unit, on a change of day or time zone, and after import, restore and migration. Delete All Data deletes the file and reloads.
- **Store location:** `ModelConfiguration` uses `groupContainer: .automatic`, and SwiftData copies an existing store into the App Group once the entitlement exists. `productionConfiguration` must therefore opt out with `.none` **before** the entitlement is added. A test pins the store URL. This is the main risk of the plan.
- **Privacy:** the file is excluded from backups and gets file protection. The widget content is hidden while the iPhone is locked, through the Data Protection entitlement of the extension. `privacySensitive()` alone is not enough: in the prototype the ring still showed the level.
- **Link:** a URL sets the existing `pendingAddDrink` flag, so Add Drink waits under onboarding or Delete All Data, as for a reminder.
- **Look:** the mesh, ink and risk tones of the Today hero. On a tinted or clear Home Screen the system removes the background.

The owner approved the App Group with the summary file as an exception to "do not write app data outside the app container" (2027-01-01). `AGENTS.md` needs that exception when this plan starts.

## Prototype

On branch `widgets-prototype`: the extension with sample data, no App Group and no tests. Edit Widget selects the sample state. `SampleState.swift` is removed in the real version.

## Implementation steps

1. Opt out of the group container; test that the store URL is unchanged.
2. Summary type and its builder from `DashboardViewModel`; tests.
3. App Group, file service behind a protocol, all refresh triggers, Delete All Data; tests.
4. Replace the sample data in the widget; Data Protection entitlement; final copy in the string catalog.
5. UI test of the link; check on the Home Screen in Light, Dark, tinted, clear and AX5.
6. ADR for the App Group, `AGENTS.md`, `docs/architecture.md`, README.

## Files

| File | Action |
|------|--------|
| `DrinkPulseWidgets/` | Create |
| `drinkpulse/Domain/Persistence/StoreBootstrap.swift` | Modify |
| `drinkpulse/Services/` (summary file and reload) | Create |
| `drinkpulse/Features/Shell/RootShellView.swift` | Modify |
| entitlements of both targets | Modify / Create |

## Open questions

- [ ] Is the look of the three sizes right? (owner, from the prototype)
- [ ] Is a UI test able to open the link from the real widget on the Home Screen, or only through the URL?

## Tests required

- Store URL unchanged with the App Group entitlement.
- Summary: each day after midnight, no profile, each unit, a drink dated tomorrow, time zone change.
- File removed by Delete All Data; write errors handled.
- Link: opens Add Drink, and waits under onboarding.
