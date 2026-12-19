# 0054: Alcohol-Free Drinks

**Status**: in-progress. **Frozen**: 2026-12-19. **Size**: medium. **Branch**: `feature/alcohol-free-drinks`.

**Goal:** Log 0 % and low-alcohol drinks quickly, recognise them in History, and see the 0 % ones in Insights.
**Architecture:** One Domain type, `LowAlcoholChoice`, decides 0 % / up to 0.5 % for the form, History, Health and Insights. 0 % drinks get their own snapshot list, so no existing Your Drinks figure can count them. No schema change.
**Spec:** `.planning/prompts/alcohol-free-drinks-superpowers.md` and the todo `2026-12-18-alcohol-free-drinks.md`.
**Execution:** inline, test first, no subagents, 3 tasks, 3 local commits.

## Owner decisions (2026-12-19)

- **D0054-1** The "Drinks" tile on Today counts only logs above 0 %, like Your Drinks. It still counts logs, not portions.
- **D0054-2** History: the capsule replaces the strength in the second line at 0 % and at exactly 0.5 %. From 0.1 to 0.4 % the second line keeps the exact strength.
- **D0054-3** At the 0.1 % precision every wheel value from 0.1 to 0.5 % (for example 0.2 %) switches the `≤0.5%` capsule on. The strength stays 0.2 % and the caption says "Logged as 0.2%. Counts as alcohol."

## History sketch

```
🍺  Lager Zero (0.0%)               0.0
    500 ml · 20:15               drinks

🍺  Light Beer (≤0.5%)              0.2      stored 0.5 %
    500 ml · 19:10               drinks

🍺  Kombucha (≤0.5%)                0.1      stored 0.3 %: the real value stays
    500 ml · 0.3% · 18:40        drinks

🍺  Lager                           2.0      unchanged
    500 ml · 5.0% · 18:00        drinks
```

- `( )` is a small filled capsule: caption font, secondary text on the grey fill of the date capsules. No accent colour, so it does not look like a button.
- A long name wraps; the capsule never shrinks. At AX sizes the capsule goes under the name.
- VoiceOver is unchanged: "Lager Zero, 500 ml, 0.0 percent ABV, ...". The capsule itself is not spoken.

## Calculations to verify by hand

**Which capsule:** 0 % gives `0.0%`. 0.1 %, 0.2 %, 0.4 % and 0.5 % give `≤0.5%`. 0.6 % gives none.
Rule: `abv <= 0` is zero; otherwise up to 0.005 is low, compared with `AlcoholStrength.comparisonKey`, so 0.005 with floating-point noise is still low.

**Grams** = ml x quantity x ABV x density. One 500 ml drink:
- 0 %: 500 x 0 x 0.789 = 0 g
- 0.5 %: 500 x 0.005 x 0.789 = 1.9725 g (density 0.8: 2.0 g = 0.2 WHO drinks)
- 5 %: 500 x 0.05 x 0.789 = 19.725 g (density 0.8: 20.0 g = 2.0 WHO drinks)

**Health count** = physical grams / 14:
- 0 %: no sample at all, not a sample with 0
- 0.5 %: 1.9725 / 14 = 0.1409
- 5 %: 19.725 / 14 = 1.4089

**0 % drinks in a period:** count = sum of `quantity`; days = different calendar days; most logged = the existing `DrinkRanking` (name, volume, strength; ties: latest log). Window: first log of any kind to today.
Example, December, today 18 December: 3 Dec 2x Lager Zero and 1x Whiskey Zero; 8 Dec 1x Lager Zero; 20 Dec 5x Lager Zero (future, ignored).
Count 2 + 1 + 1 = 4, days 2, most logged Lager Zero (3). Card: "4 alcohol-free drinks on 2 days". A day that also has alcohol still counts as one of these days, but it is not an alcohol-free day.

**Default strengths, pinned before the range changes:** beer, alcopop, custom 5; cider 4.5; champagne, hot drink 12; wine 12.5; cocktail 15; fortified wine 18; liqueur 20; vodka 37.5; brandy, tequila 38; spirits, cognac, whiskey, shot 40 %.

## Constraints

- Only 0 % is called "alcohol-free". `AlcoholFreeDayRule` does not change.
- Strings in `Localizable.xcstrings` with plural forms, tone from `VOICE.md`. Files below 300 lines (`UITestSeed.swift` has 298), a preview per view, zero warnings.
- Domain 100 %, view model at least 90 %, services at least 85 %.
- Xcode MCP, iPhone 18 Pro simulator, scoped runs, at most one UI class per run. UI tests in XCTest (FB25692723).

## Review focus (each has a test in the named task)

- Edit to 0 % when the cached Health id is missing or stale: the old sample still goes (Task 1).
- Type change in Edit Drink while a capsule is on: the second tap still brings back the earlier strength (Task 2).
- Stored 5.25 %, capsule on and off: exactly 5.25 % again, not 5.5 % (Task 2).
- Opening and saving a 0 % or 0.3 % drink without a change keeps the value at both precisions (Task 2).
- A 0 % drink added or edited while Insights is loaded changes the cached card (Task 3).

## Task 1: the rule, Apple Health, History

**Files:** create `Domain/LowAlcoholChoice.swift`, `Features/History/Components/LowAlcoholMarker.swift`; modify `HealthService.swift`, `EventRowStrings.swift`, `EventRow.swift`; tests in the mirrored folders.
**Produces:** `nonisolated enum LowAlcoholChoice: CaseIterable { case zero, low }` with `init?(abv: Double)`, `abv` (0 / 0.005), `label`, `spokenLabel`; `EventRowStrings.marker: LowAlcoholChoice?`.

- [ ] Domain tests: 0, 0.1, 0.2, 0.4, 0.5, 0.6 %, 0.5 % with noise, a negative value.
- [ ] Health tests: write and backfill of 0 % save nothing and never ask for permission; 5 % to 0 % deletes the sample and clears the id, also with a missing or stale id; 0 % to 5 % saves 19.725 g; 0.5 % saves 1.9725 g.
- [ ] `EventRowStrings` tests for the four sketched rows; the spoken text contains the strength once.
- [ ] Implement. `performWrite` returns first for 0 %; `performUpdate` still deletes before it calls `performWrite`.
- [ ] Scoped run, commit.

## Task 2: strength from 0 % and the capsules in both forms

**Files:** create `Features/AddDrink/LowAlcoholToggle.swift`, `Components/LowAlcoholRow.swift`; modify `DrinkTypePreset` and its three preset files, `DrinkServingOptions`, `DrinkServingSection`, `DrinkDetailInputView`, `EditEventView`.
**Produces:** `LowAlcoholToggle`, a value type: `record(_ abv:)` remembers the last strength above 0.5 %; `strength(tapping:current:values:defaultABV:) -> Double`. Both forms own it as state, outside the section that `.id(serving.category)` rebuilds.

- [ ] Pin the 17 default strengths. This test is green before and after the change.
- [ ] Replace `defaultABVIndex` with `defaultABV: Double` in the presets, so the start of the range can never move a default again. Then start `fullAbvRange` at 0.
- [ ] Options tests: every type starts 0, 0.5 at the 0.5 % step and 0, 0.1, 0.2, 0.3, 0.4, 0.5 at the 0.1 % step. Update the old tests that expect 0.5 % as the minimum.
- [ ] Toggle tests: tap on sets 0 or 0.5 %; switching between capsules keeps the memory; second tap restores 5.25 % or the type default; type change; precision change.
- [ ] Row and caption as accepted in the prototype: "Doesn't count as alcohol." and "Logged as 0.5%. Counts as alcohol." with the real strength.
- [ ] The caption is one `Text` with `contentTransition(.opacity)`, not two views, so it fades in place. Wheel and capsules both use `withMotion`, only when the choice changes.
- [ ] New class `LowAlcoholUITests`: from an empty log, log a Beer with `0.0%`; History shows the marker; open it, second tap gives 5.0 %, save, the marker is gone. Also: the selected state, and at the 0.1 % precision the wheel at 0.2 % switches `≤0.5%` on, with the caption "Logged as 0.2%. Counts as alcohol."
- [ ] Scoped runs, also `DrinkServingRowsUITests` and the Add / Edit Drink audits; commit.

## Task 3: Insights, Today, docs

**Files:** create `Domain/DrinkStatistics/AlcoholFreeDrinks.swift`, `Features/Insights/YourDrinks/AlcoholFreeDrinksCard.swift`; modify `LoggedDrink`, `YourDrinksReport`, `InsightsViewModel+YourDrinks` and `+YourDrinksText`, `YourDrinksCard`, `YourDrinksView`, `HowItsGoingSection`, `InsightsView`, `DashboardViewModel`, `UITestSeed+YourDrinks`.
**Produces:** `LoggedDrink.alcoholFree(_:calendar:) -> LoggedDrink?` (only 0 %; the existing `init?` keeps dropping them); `AlcoholFreeDrinks(drinks:window:)?` with `count`, `days`, `top`; `YourDrinksReport.alcoholFreeDrinks` and `showsCard`.

- [ ] Domain tests with the example above, and: none, one, quantity 3, first and last day of the window, 0.1 % gives nothing.
- [ ] Report tests: mixed, only 0 %, none (card hidden); every other figure is equal with and without 0 % drinks; tomorrow's drink is ignored; a new or edited 0 % drink changes the cached report.
- [ ] Text tests: "1 alcohol-free drink on 1 day", "3 alcohol-free drinks on 2 days"; card "On 2 days. Most logged: Lager Zero."
- [ ] **Today tile (D0054-1):** test first, a 0 % log does not raise `todayDrinkCount`, a 0.5 % log does.
- [ ] Views: the sentence under a divider, or alone; the heading with only 0 % drinks; the card under Alcohol-Free Time.
- [ ] `YourDrinksUITests` with a new seed (3 days ago 1 Lager, yesterday 2 Lager Zero): All Time says "2 alcohol-free drinks on 1 day"; after logging one with the capsule "3 alcohol-free drinks on 2 days", the new card is there, and the streak on Today is still 2 days.
- [ ] Audits for Insights and History, VoiceOver labels, iPhone 17e, 0.1 % precision. Screenshots of the form, History and Insights in Light, Dark and AX5.
- [ ] Coverage, file sizes, privacy check, living docs, DEVLOG, `execution.md`, `retrospective.md`, `INDEX.md`, todo. Commit.
- [ ] My own review of the whole diff. Then I propose the full suite (recommended: Domain is touched and more than 3 test classes change) and wait for your OK to merge locally. No push.

## Known limits, not changed here

- If writing to Health is switched off, an edit to 0 % does not remove an older sample, as for every edit today.
- A 0 % drink from an import that was already written to Health keeps its sample (count 0) until it is edited or deleted.
- Recent rows and the search in Add Drink keep showing "0.0%" as text, without the capsule.

## Apple sources (Xcode MCP, 2026-12-19)

SwiftUI `contentTransition(_:)` (works only inside an animation), `ContentTransition.opacity`, `AccessibilityTraits.isSelected`; HIG Toggles (state must not rely on colour alone: the fill appears, and AX sizes add a checkmark); HealthKit `HKHealthStore.delete(_:)` (an app deletes only its own samples).
