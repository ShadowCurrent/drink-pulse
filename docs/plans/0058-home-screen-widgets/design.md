# 0058 — Home Screen widgets: design

**Approved by the owner**: 2027-01-01 (look from the prototype, approach A, 30 days). Plan: [plan.md](plan.md).

## Intent

The user sees how much alcohol is logged against the limit without opening the app, and gets to Add Drink with one tap. The widget only informs; it never logs a drink.

## Scope

| Size | Content |
|------|---------|
| Small | today: amount, limit, percent ring; round + link |
| Medium | today and 7 days, each with amount, limit and ring; Add Drink |
| Large | as medium, plus the bars of this week with the daily limit, and one row: the alcohol-free streak, or the alcohol-free days of this month while the streak is 0 |

- The values, units and percents are those of the Today screen at the same moment. Without a profile: amounts only, no limit, ring or status (15 D-16).
- The look is that of the prototype (`f00aaa51`): mesh, ink and risk tones of the Today hero.
- Tapping outside the link opens the app.

**Out:** logging from the widget, Lock Screen widgets, controls, Live Activities, Apple Watch, user configuration, a "last opened" note.

**Would make it a failure:** the history moves or is lost; the widget and the app show different numbers; someone else reads the amounts on the locked iPhone.

## Approaches

- **A. Summary file (chosen).** The app calculates the values and writes a small file to an App Group; the widget only draws it. Apple describes this in `TimelineProvider` ("Refresh widgets efficiently"). The history stays where it is and no calculation is duplicated.
- **B. Shared store.** The widget opens the SwiftData store in the App Group. Better for logging from a widget, but the store would move and the recovery code of ADR 0017 would have to change. It does not help with a drink that was never logged: neither the file nor the store knows it.

The owner confirmed A twice on 2027-01-01, the second time with "no additional container" for the store. The App Group is still needed, for the summary file only.

## Behaviour

- **Days ahead.** The file holds today and the next 29 days, so a new day shows at midnight without opening the app. A day without a logged drink counts as alcohol-free, as in the app. After the last day: "Open DrinkPulse to update". No note before that (owner).
- **Refresh.** The app listens in one place: every save of the store, a change of day or time zone, becoming active, going to the background, and the end of onboarding. An unchanged summary is neither written nor reloaded.
- **Before onboarding is done**, also after Delete All Data with "everything", there is no file and the widget asks to open the app. After deleting only the drinks it shows 0.
- **Time zone.** After a journey the widget keeps the days of the old zone until the app is opened.
- **Light and Dark** follow the iPhone, not the appearance chosen in the app's Settings: the system draws the widget.

## Data safety and privacy

- `ModelConfiguration` uses `groupContainer: .automatic`, and SwiftData moves to the App Group once the entitlement exists. The production configuration opts out with `.none` **before** the entitlement is added. This is the main risk.
- The file holds amounts, limits, percents and day counts. No drink names, notes, prices, times or body data.
- It is excluded from backups and written with complete file protection.
- The extension gets the Data Protection entitlement with `NSFileProtectionComplete`: while the iPhone is locked, WidgetKit shows a placeholder instead of the content. This also covers Today View and StandBy, and the widget is not offered as an iPhone widget on a Mac. `privacySensitive()` is not enough, because the ring still shows the level. The placeholder must not look like a real level.
- The app target does not get this entitlement: it would change the protection of the store.
- The owner approved the App Group file as an exception to "do not write app data outside the app container".
