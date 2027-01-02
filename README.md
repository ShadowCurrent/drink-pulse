# DrinkPulse

A personal alcohol-consumption tracker for iPhone. Log what you drink, see how your intake compares against established health guidelines, and review your history over time. Everything runs on-device — no account, no sign-up, no data sent to any server.

**Status:** Early development. Core screens are functional; not yet released on the App Store.
**Minimum deployment:** iOS 27.0

---

## Features

### Add Drink
- Drink-type list in family sections (Beer & Cider, Wine, Spirits, Mixed & Other) with search
  and up to three Recent drinks that reopen with their serving and strength
- My Templates: own drinks saved with name, icon, serving and strength, and optionally price and notes; one tap opens the filled-in form
- The list can be shortened: hidden types, templates and Recent stay out of it, and the search still finds every type and template
- Save as Template on the form logs the drink and keeps it as a template
- The same search finds drinks you named before, across your whole history, and reopens them with
  their usual volume, strength and name; the matching part of a name is bold, also in the History search
- When the search finds no drink or type with exactly that name, the searched text can be logged as a new drink: pick its
  type and the name is filled in
- Searches ignore case and accents and accept spelled-out umlauts: "koest" finds "Köstritzer", "lomza" finds "Łomża"
- Drum-roll pickers for volume, ABV, and quantity with a live Pure Alcohol readout
- Going back to the list keeps what you entered; closing with unsaved changes asks first
- Optional price field per entry, with a per-drink currency override (saved with the price)
- Optional custom name per drink (generic placeholder; overrides the serving-derived name)
- Low- and no-alcohol drinks: strength from 0 %, with one-tap "0.0%" and "≤0.5%" that bring back the earlier strength
- ABV precision configurable (0.5 % or 0.1 % steps); a stored strength such as 5.25 % is always shown and kept exactly

### Today
- Hero with today's alcohol in the chosen unit (its heading names the unit: pure alcohol, standard drinks or UK units), the daily limit, today's status (Within / Close to / Over Limit) and a risk-coloured arc
- Calories and drink-count tiles (0 % drinks are not counted); alcohol-free streak and alcohol-free-days-this-month tiles
- Guideline Limits: Today / 7-day / 30-day gauges vs guideline limit
- This Week bar chart with risk colours, daily-% annotations and a daily-limit line
- Over Weekly Limit card when the rolling 7-day total is over the weekly limit
- Recovered Data card at the top while data that an older version set aside waits for a review

### History
- Consumption events grouped by day, newest first, with each day's drink count and total
- A drink stays on the day and at the time of the time zone it was logged in, also after a flight
- Drinks with 0 % and up to 0.5 % carry a small "0.0%" or "≤0.5%" label
- Tap to open Edit Drink (pushed, with Save as Template, Log Again and Delete); swipe right to Log Again or save as a template, swipe left to Delete; long-press for Log Again / Save as Template / Delete
- Leaving Edit Drink with unsaved changes asks first
- Search the list by drink name across your whole history, with All / Named / Unnamed scopes
- Calendar view with a risk mark per day (system calendar)

### Insights
- Period picker (week / month / year / all) with previous / next and a Today button
- Total with a neutral trend vs the previous period (the running period so far against the whole previous period); alcohol-over-time area chart (scrub to see a day)
- Health Impact (heavy days, calories, alcohol-free days, longest streak, highest day, spend),
  weekday patterns, guideline comparison gauges (WHO, UK, DE, US, AU, CA)
- Your Drinks: a card with the most logged drinks opens a screen with what and how you drink, how it is going
  (change by drink type, alcohol-free time, alcohol-free drinks, lightest and heaviest month) and two converters (a walk, a glass)
- Empty state with Log a Drink before the first drink; VoiceOver announces each period change

### Home Screen widgets
- **Today**, small, medium and large: today's alcohol with the limit and a risk-coloured ring; medium and large add the last 7 days, large also the bars of this week and the alcohol-free streak
- Today has an Add Drink link; no widget logs a drink by itself
- Today shows each new day without opening the app, up to 30 days
- **Drinks by Day**, small: how many drinks, and on how many days; you choose the drinks (all, beer, wine, spirits, mixed), the days (every day, weekends, Monday to Thursday) and the period (this month, last 30 or 90 days, this year)
- No numbers while the iPhone is locked

### Settings
- Biological sex
- Guideline choice: WHO, UK NHS, US NIAAA, German DHS, or custom weekly goal
- Volume unit: ml, US fl oz, Imperial fl oz
- Alcohol display unit: grams or standard drinks (the UK reads "units")
- Currency (default for new drink prices; overridable per drink)
- ABV picker precision
- Drink List: which types and templates Add Drink shows, templates in their own section or next to their type, Recent on or off; create, edit and delete templates
- Notifications: opt-in log reminder with a time and weekday picker and opt-in weekly summary (both off by default)
- Apple Health: opt-in write-back of logged drinks as Alcohol Consumption (off by default; also offered during onboarding; 0 % drinks are not written)
- Data: export all data (JSON), import DrinkPulse backup, import from DrinkControl, delete data (only the drinks, or the drinks and the profile, after which setup starts again; recovered copies and backups go with both)
- Recovered data: when an older version set data aside, compare it with the current data and restore, export or delete it; restored drinks go to Apple Health only after a question
- App version: version and build number at the bottom of Settings (Debug builds also show a Debug marker and the build time)

### Guidelines & calculations
- Sex-aware limits for WHO, DE, UK, and US guidelines
- Pure alcohol in grams is the unit of truth; all other measures are derived
- Volume→mass density depends on the display mode and guideline (grams → 0.789
  always; standard drinks → 0.789 for US/CA, 0.8 for WHO/DE/AU/UK/custom); calories
  and BAC always use 0.789 (see ADR-0006, amending ADR-0005)
- Localised strings via `String(localized:)`; English (en) only

---

## Tech stack

| Layer | Technology |
|-------|-----------|
| UI | SwiftUI; UIKit only for the shell tab bar (ADR-0014), the History header (ADR-0015) and the History calendar wrapper |
| State | `@Observable` macro (Observation framework) |
| Persistence | SwiftData; the store is in an App Group that only the app and its widgets can read (ADR-0025) |
| Charts | Swift Charts |
| Widgets | WidgetKit: Today draws a summary file that the app writes; Drinks by Day (App Intents for its choices) reads the store and never writes to it |
| Concurrency | Swift 6 strict concurrency, `@MainActor` throughout |
| Sync | CloudKit via SwiftData *(planned)* |

No third-party dependencies.

---

## Architecture

MVVM with `@Observable @MainActor` view models. Domain types live in `Domain/`; shared UI tokens in `DesignSystem/`. One feature folder per screen under `Features/`; larger views extract sub-views into a `Components/` subfolder.

```
drinkpulse/
├── drinkpulse/
│   ├── Domain/                  # SwiftData models, calculations, guideline engine
│   ├── DesignSystem/            # Colour tokens, shared components
│   ├── Features/
│   │   ├── Shell/               # RootShellView — UIKit tab bar (reselect, visibility), UserProfile guard
│   │   ├── Onboarding/          # First-run setup (cover over the shell)
│   │   ├── AddDrink/            # Drink list (Recent, templates, types, search) + drum-roll pickers
│   │   ├── Templates/           # Drink templates: form, icon picker, rules (used by Add Drink, History, Settings)
│   │   ├── Dashboard/
│   │   │   ├── Components/      # TodayHeroCard, HeroGauge, GuidelineLimitsCard, ThisWeekCard, GuidelineAlertCard, …
│   │   │   ├── DashboardView.swift
│   │   │   └── DashboardViewModel.swift
│   │   ├── History/             # Event list, pushed Edit Drink
│   │   ├── ProfileSetup/        # Prompt and short sheet when no profile exists
│   │   ├── Insights/            # Period charts, guideline comparison, health metrics, YourDrinks/
│   │   └── Settings/            # Settings Form: profile, guideline, preferences, Drink List, notifications, Health, data
│   ├── Services/                # Platform-capability wrappers behind protocols (ReminderService)
│   └── drinkpulseApp.swift      # App entry point, ModelContainer setup
├── DrinkPulseWidgets/           # Widget extension (Today and Drinks by Day)
├── drinkpulse.xcodeproj/
├── drinkpulseTests/             # Unit tests (domain logic, view-model calculations)
├── drinkpulseUITests/           # XCUITest UI tests (every user-facing feature)
├── docs/                        # Architecture, domain rules, roadmap, dev log, ADRs
└── CLAUDE.md                    # Project conventions for AI-assisted development
```

---

## Documentation

| File | Contents |
|------|----------|
| [.planning/PROJECT.md](.planning/PROJECT.md) | Vision, privacy stance, requirements |
| [docs/architecture.md](docs/architecture.md) | MVVM pattern, navigation, DI, concurrency |
| [docs/domain.md](docs/domain.md) | Calculation formulas, guideline thresholds, unit conventions |
| [.planning/ROADMAP.md](.planning/ROADMAP.md) | Active milestone phases and progress |
| [docs/decisions/](docs/decisions/) | Architecture Decision Records |
| [docs/DEVLOG.md](docs/DEVLOG.md) | Chronological development log |

---

## Development

Requires **Xcode 27** (Swift 6.4 compiler in Swift 6 language mode) and
macOS Tahoe 26.6 or later. Select an available iOS 27 simulator on this Mac
before running build or test commands. The committed [Phase 08 baseline record](.planning/phases/08-ios-27-baseline-api-inventory/08-BASELINE.md)
preserves the exact historical command, toolchain, result, and capture
environment; its simulator identity is evidence, not a general destination.

```bash
# List locally available simulators, then copy the identifier of an iOS 27 device.
xcrun simctl list devices available
export LOCAL_IOS_27_UDID='<selected-local-ios-27-simulator-udid>'
xcrun simctl bootstatus "$LOCAL_IOS_27_UDID" -b

# Build
xcodebuild -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" \
  build

# Test
xcodebuild -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" test
```

No `pod install` or `swift package resolve` step required.

---

## License

MIT — see [LICENSE](LICENSE). © 2026 Dawid Haniewicz.
