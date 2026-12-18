# 0053 — Your Drinks

**Status**: in-progress
**Frozen**: 2026-12-18
**Size**: large
**Created**: 2026-12-18
**Branch**: `feature/your-drinks` (from `gsd/v1.5-reliability-hardening` at `7c3dbeb4`)

> Execution: superpowers `executing-plans` and `test-driven-development`, inline, no subagents, also for the final
> review. Steps use checkbox (`- [ ]`) syntax. No code before the owner approves this plan.

**Goal:** A "Your Drinks" card and screen in Insights that show what, when and how the user drinks, computed from the log.

**Architecture:** Pure `nonisolated` value types in `Domain/DrinkStatistics/` work on `LoggedDrink` snapshots, with
calendar, `now` and density injected. `InsightsViewModel` builds one cached `YourDrinksReport` per data or period change
and formats it. The views are ported from `proto/your-drinks` and hold no logic.

**Tech stack:** SwiftUI, Swift Charts, Swift Testing, XCTest for UI tests (FB25692723). No UIKit, no schema change.

**Spec:** `.planning/prompts/your-drinks-superpowers.md` and
`.planning/todos/pending/2026-12-18-extended-drink-statistics.md`. The decisions below win where they differ.

## Owner decisions (2026-12-18)

- **D0053-1** What Changed compares with the whole previous period, through `trendWindows`.
- **D0053-2** The weekend line is the real share of Friday to Sunday among the elapsed days. The share is in grams.
- **D0053-3** Lightest and heaviest month by grams; All Time names a concrete month ("February 2025").
- **D0053-4** Typical Day is a mean. Typical Break is the median of real breaks (1 day or more). Alcohol on every day
  shows "0 days"; the caption always says how many breaks there were.
- **D0053-5** Walk: 3.8 MET (2024 Adult Compendium, code 17190), fixed 70 kg, named in the caption.
- **D0053-6** Fixed title "Types by Month"; All Time shows the average calendar month once the history is long enough.
- **D0053-7** Guideline Comparison uses weekly limit / 7 x days, with six rows.

## Global constraints

- Files below 300 lines, a preview per view, no force unwraps, zero warnings, English only, no logging of health data.
- Strings in `Localizable.xcstrings`, keys `insights.yourDrinks.*`, plural variations for every count. Tone: `VOICE.md`.
- Domain coverage 100 %, view model at least 90 %. Tests mirror the source folders.
- Build and test through Xcode MCP, iPhone 18 Pro simulator. Scoped runs, at most one UI class per run, no full suite.
- Physical mass 0.789 for calories; mode density and the existing formatters for shown amounts.

## Calculation rules, for hand verification

Example log, grams mode (0.789), today Friday 18 December 2026, first log before December:

- 1 Dec: 1 Lager (500 ml, 5 %). 2 Dec: 2 Lager. 5 Dec: 3 Red Wine (150 ml, 13 %).
- 6 Dec: 1 Lager, 1 Whiskey (40 ml, 40 %). 12 Dec: 2 Red Wine. 18 Dec: 1 Gin & Tonic (250 ml, 8 %).
- November: 8 Lager, 4 Red Wine.

Pure alcohol in December: 25 + 50 + 58.5 + 41 + 39 + 20 = 233.5 ml = 184.2315 g. November: 278 ml = 219.342 g.

**Common rules**
- *Window:* the days of the period from the first log of any kind to today, both included. Drinks dated after today are
  ignored. The app cannot create them; only an altered import file can.
- *0 % drinks never count* in any Your Drinks figure (owner, 2026-12-18). They are dropped in one place, when the
  snapshots are made. A 0 % log still starts the window, because `AlcoholFreeDayRule` counts from the first log of any kind.
- *No drinks with alcohol in the period:* the card is hidden. The screen, if already open, shows the heading and Alcohol-Free Time.

1. **Heading.** Sum of `quantity`; days with alcohol. Example: 11 drinks on 6 days.
2. **Most Logged.** Key: trimmed name ignoring case (unnamed: category), volume, strength (`AlcoholStrength.comparisonKey`).
   Order: count, then latest log, then name, volume, strength. Example: Red Wine 5, Lager 4, Gin & Tonic 1, Whiskey 1.
3. **By Type.** Largest remainder, ties in the order beer, wine, mixed, spirits. A type above 0 that gets 0 reads "<1%".
   Example: 4, 5, 1, 1 of 11 = 36.36, 45.45, 9.09, 9.09; floors give 99, the rest goes to wine: 36, 46, 9, 9.
4. **Types by Month.** Year: 12 slots, future months empty. All Time: concrete months until each calendar month has at
   least one full month (so up to about 13 bars), then the mean per calendar month over full months. Example: July 2025
   with 20 beers and July 2026 with 26 = 23. Hidden with fewer than 2 months in the window.
5. **Typical Day.** Drinks / days with alcohol, 1 decimal; agrees with the heading. Example: 11 / 6 = 1.8; 184.2315 / 6 = 30.7 g.
6. **Typical Break.** Days between neighbouring days with alcohol inside the window, gaps of 0 dropped, median, half up.
   Example: gaps 0, 2, 0, 5, 5; breaks 2, 5, 5; median 5 days, "3 breaks". Hidden with fewer than 2 days with alcohol.
7. **One or Several.** Days with alcohol by drinks. Example: one 2, two 3, three 1, four or more 0.
8. **Weekend or Week.** Grams on Friday to Sunday / all grams. Example: 158.5 / 233.5 ml = 68 %. Line: 7 of 18 days =
   39 %. Hidden without alcohol, or until the window has a Friday-to-Sunday day and a Monday-to-Thursday day.
9. **What Changed.** Current minus previous grams, per type; the types add up to the total. Example: beer 78.9 - 157.8 =
   -78.9; wine +15.4; mixed +15.8; spirits +12.6; total -35.1 g, "mostly less beer". Within 1 % (the hero's band):
   "About the same". Previous 0 g: "No drinks in previous month", no chart. Running period: "so far, compared with
   all of last month". Hidden when both sides are 0 g.
10. **Alcohol-Free Time.** `AlcoholFreeDayRule`. Example: 12 of 18 days: 12 filled and 6 outlined moons. Year and All
    Time: days / 30.4375, rounded; 243 days = 8 moons; no moons below half a month. Hidden with no counted day.
11. **Lightest and Heaviest.** Grams of finished months that started on or after the day of the first log; a month without
    logs is 0 g. Ties: the newer month. Hidden with fewer than 2 months or when all are equal. Example: first log
    10 September, October empty: October (no alcohol) and November (219.3 g); September and December do not compete.
12. **A Long Walk.** kcal = pure ml x 0.789 x 7; hours = kcal / (3.8 x 70). Example: 1289.6 / 266 = 4.85 h, "About 5 h";
    290.9 min / 18 days = 16 minutes a day. Below 1 h: nearest 5 min, at least 5. Below 10 h: nearest half hour. From
    10 h: whole hours. Daily minutes: at least 1. Previous period in the same words: 5.77 h = 6 h. Hidden at 0 g.
13. **In Your Glass.** Volume x count; pure = volume x count x ABV. Example: 3040 ml = 3.0 liters; 233.5 ml = 234 ml;
    bottom layer 7.7 %. Metric: whole ml while the rounded value is below 1000, then liters. Other systems: fl oz.
    One decimal below 100, whole from 100.
14. **Guideline Comparison.** `weeklyGrams / 7 x days`. Man, 7 days: WHO 100, NHS 112, DHS 120, US 196, AU 100, CA
    201.75 g. With 100 g, WHO reads 100 % (71 % today). The hero's daily limit line and Today do not change.

## Review focus

- **Edited drink:** `InsightsView` reloads on `onChange(of: allEvents)`; models compare by identity, so an edit may
  not arrive. Expected: the figure changes. UI test in Task 5; fix in `InsightsView` only if it is red.
- **Midnight with the app open:** "today" moves when the app becomes active. Cache key contains the day (Task 4).
- **DST and leap days:** breaks and days count calendar days, never 86,400 s (Tasks 2 and 3).
- **Same name, different case or spaces:** one row (Task 2).
- **Long history at AX5:** up to 120 moons and 13 bars must wrap or stay readable (Task 5).

## Tasks

Every step: write the test, run it, see it fail for the right reason, write the least code, see it pass, refactor.
Red and green runs go into `execution.md`. One commit per task, `[plan-0053] ...`.

### Task 1: Guideline Comparison limit and six rows

**Files:** modify `Domain/GuidelineLimits.swift`, `InsightsViewModel.swift`, `docs/domain.md`; tests
`Domain/GuidelineLimitsTests.swift`, `InsightsViewModelTests+Aggregates.swift`, `InsightsUITests.swift`.
**Produces:** `GuidelineLimits.periodLimitGrams(days: Int) -> Double`.

- [ ] Domain tests: the six values of rule 14 for 7 days, women's values, 0 days = 0, custom goal 70 g for 7 days = 70 g.
- [ ] VM tests: order WHO, UK, DE, US, AU, CA; 100 g in a week with WHO is fraction 1.0. Replace `..._alwaysThreeRows`.
- [ ] Implement; extend the UI test with the rows US, AU and CA; scoped run; commit.

### Task 2: Domain, what you drink and fun facts

**Files:** create in `Domain/DrinkStatistics/`: `LoggedDrink`, `DrinkRanking`, `DrinkTypeSplit`, `DrinkTypesByMonth`,
`WalkEquivalent`, `GlassContents`; `Domain/UnitSystem+TotalVolume.swift`. Move the enum `DrinkTypeGroup` to `Domain/`;
its titles and presets stay in `Features/AddDrink/` as an extension. One test file each.
**Produces:**
- `LoggedDrink(day:date:name:category:icon:volumeMl:abv:count:)`, `init?(_ event: ConsumptionEvent, calendar:)` (nil without
  alcohol), `pureMl`
- `DrinkTypeGroup.init(category:)` (exhaustive switch; Cognac is spirits, Custom is mixed), `static let chartOrder`
- `DrinkRanking.top(_ limit: Int, of: [LoggedDrink]) -> [RankedDrink]`
- `DrinkTypeSplit(drinks:).parts: [(type, count, percent)]`
- `DrinkTypesByMonth(drinks:window:firstLog:now:calendar:mode:)` with `.year` / `.allTime`, `months`, `isAverage`
- `WalkEquivalent(pureMl:weightKg:days:)` with `hours`, `minutesPerDay`; `GlassContents(drinks:)` with `totalMl`, `pureMl`
- `UnitSystem.totalVolume(ml:) -> (value: String, unit: String)`

- [ ] Tests for rules 1-4, 12 and 13 with the example values, and: no drinks, one drink, `quantity` 3, 0 % ABV gives no snapshot, every
      `DrinkCategory` in one type and in agreement with the presets, equal counts, " tyskie " and "Tyskie", 999.4 and
      999.6 ml, fl oz, rounding limits of the walk (59 min, 9.9 h, 10 h), full and partial months, leap year.
- [ ] Implement, scoped run, 100 % coverage of the new files, commit.

### Task 3: Domain, habits and how it's going

**Files:** create in `Domain/DrinkStatistics/`: `DrinkingHabits`, `WeekendShare`, `ConsumptionChange`, `MonthExtremes`,
`AlcoholFreeTime`. One test file each.
**Consumes:** `LoggedDrink`, `DrinkTypeGroup`, `AlcoholFreeDayRule`, `Calendar.days(in:)`.
**Produces:**
- `DrinkingHabits(drinks:calendar:)` with `drinksPerDay`, `pureMlPerDay`, `typicalBreak: (days, count)?`, `buckets: [Int]`
- `WeekendShare(drinks:window:calendar:)?` with `share`, `reference`
- `ConsumptionChange(current:previous:density:)` with `kind` (`less`, `more`, `same`, `noPrevious`), `grams`, `byType`,
  `mainType`
- `MonthExtremes(gramsByDay:window:firstLog:now:calendar:)?` with `months`, `lightest`, `heaviest`
- `AlcoholFreeTime(rule:days:grams:)?` with `free`, `counted`, `months`

- [ ] Tests for rules 5-11 with the example values, and: one day with alcohol, alcohol every day, 28 of 30 days, an even
      number of breaks, Sunday and Monday week starts (same weekend), DST days, a log at 23:59 and 00:00, first log inside
      the period, all months equal, a year with one month, no previous period, exactly 1 % change, more and less.
- [ ] Implement, scoped run, 100 % coverage of the new files, commit.

### Task 4: View model report, texts and speed

**Files:** create `Features/Insights/YourDrinks/YourDrinksReport.swift`, `InsightsViewModel+YourDrinks.swift` and
`InsightsViewModel+YourDrinksText.swift`; modify `InsightsViewModel.swift`, `Localizable.xcstrings`,
`ScreenComputePerformanceTests.swift`; tests `Features/Insights/YourDrinks/`.
**Produces:** `InsightsViewModel.yourDrinks: YourDrinksReport?`. Every optional part is `nil` when it is hidden, so the
views only check for a value.

- [ ] Visibility tests: Week has no habits, types by month or extremes; Month has habits only; Year has all; All Time has
      all except What Changed; no drinks, or only 0 % drinks, gives no card; a drink dated tomorrow is ignored.
- [ ] Text tests: grams and standard drinks, UK units, singular and plural, less / more / same / no previous, running and
      past periods, previous-period offset. The change agrees with `trendDisplay`.
- [ ] Cache tests: the same key computes once; a new event, profile, period, offset or day computes again.
- [ ] Performance test: 10 years, 10,000 events, All Time. Record the figure in `execution.md`.
- [ ] Implement, scoped run, view model coverage at least 90 %, commit.

### Task 5: Views, UI tests, screenshots and docs

**Files:** port `YourDrinksCard`, `YourDrinksView`, `YourDrinksParts`, `WhatYouDrinkSection`, `HowYouDrinkSection`,
`HowItsGoingSection`, `FunFactsSection` without `Sample...` names, sample file or footer; colours in
`DrinkTypeGroup+Color.swift`; modify `InsightsView.swift`; create `UITestSeed+YourDrinks.swift`,
`YourDrinksUITests.swift`; extend `InsightsAccessibilityAuditUITests.swift`.

- [ ] Seed `yourdrinks`, the same on every calendar day: today 3 Lager and 2 Red Wine, 400 days ago 4 Whiskey. Week, Month
      and Year show 5 drinks on 1 day, All Time 9 drinks on 2 days.
- [ ] UI tests first: the card lists Lager then Red Wine and opens the screen; figures match; a period switch changes card
      and screen; Week hides its parts; logging a drink gives 6 drinks; editing the count in History changes the figure.
- [ ] Port the views. Chart marks get labels and values, each chart a summary; moons, dots and glasses are hidden from
      VoiceOver because the text next to them says the same. More than 7 break days draw 7 dots.
- [ ] Audit in standard, dark and AX5, in separate scoped runs.
- [ ] Screenshots of Week, Month, Year and All Time in Light and Dark, plus AX5; fix what looks wrong.
- [ ] Docs: `README.md`, `PROJECT.md`, `ROADMAP.md`, `architecture.md`, `domain.md`, todo, `current-focus.md`, DEVLOG,
      `execution.md`, `retrospective.md`, `INDEX.md`. Commit.
- [ ] Own review of the whole diff, file-size check, propose the full suite, leave the app running, wait for the OK to
      merge into `gsd/v1.5-reliability-hardening`. No push.

## Official sources

Looked up through Xcode MCP on 2026-12-18: HIG Charts and Charting data (labels with context, no subjective words, hide
axis text from VoiceOver); Swift Charts `BarMark`, `ChartContent` accessibility modifiers, `AnnotationPosition`; SwiftUI
`NavigationLink(destination:label:)`, `navigationBarTitleDisplayMode(_:)`. Any further API is looked up before use.

Walk: [2024 Adult Compendium](https://pacompendium.com/walking/), code 17190, 3.8 MET; 1 MET = 1 kcal per kg per hour.

## Out of scope

Logging and showing 0 % drinks (next task, todo `2026-12-18-alcohol-free-drinks.md`), Settings field for body weight, spend in mixed currencies, locale-aware number formatting, changes to other limits.
