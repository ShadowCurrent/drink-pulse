# Prompt: build "Your Drinks" from the prototype (superpowers, inline, TDD)

Paste everything below the line into a new session. Keep the branch `proto/your-drinks` until the feature is done.

---

Build the real "Your Drinks" feature in Insights with superpowers. The UI exists as an approved throwaway prototype on
the local branch `proto/your-drinks`. Reuse its views; replace its fixed sample data with tested calculations.

## How to work

- Everything inline in this session. **No subagents**, not for planning, execution or review, even where a skill
  suggests one. No GSD workflow.
- Skill order: `brainstorming` (only the open decisions below; the look is approved, do not redesign it),
  `writing-plans`, `executing-plans` inline, `test-driven-development` for every calculation, view model member and
  behaviour, `verification-before-completion`. Finish with your own review of the whole diff.
- Talk to me in Polish. Files, code, tests and commits in English.
- Plan goes to `docs/plans/0053-your-drinks/plan.md` (check the next number in `docs/plans/INDEX.md`), not to the
  superpowers default folder. At most 5 tasks, each one commit. Show me the plan and wait for my OK before any code.
- Branch `feature/your-drinks` from `gsd/v1.5-reliability-hardening`. First cherry-pick only the `docs:` commits of
  `proto/your-drinks` (approved design, this prompt, DEVLOG), never its `proto:` commits. Do not merge
  `proto/your-drinks`. Local commits only, no push.
- Merge: when everything is done and verified, stop and ask me to accept the result. Only after my explicit OK, merge
  `feature/your-drinks` locally into the milestone branch `gsd/v1.5-reliability-hardening`. Never merge before that OK,
  never into `main`. A push needs its own separate OK.

## Read first

1. `AGENTS.md` and its "Documentation to consult" list.
2. `git show proto/your-drinks:.planning/todos/pending/2026-12-18-extended-drink-statistics.md` (approved design, rules).
3. `git diff gsd/v1.5-reliability-hardening...proto/your-drinks -- drinkpulse/Features/Insights` (the prototype).
4. `InsightsViewModel` and its extensions, `InsightsPeriod`, `AlcoholFreeDayRule`, `ConsumptionEvent`,
   `DrinkTypeGroup`, `AlcoholUnit`, `UnitSystem+Volume`, `docs/domain.md`, and the existing Insights tests.
5. Apple documentation through Xcode MCP for every API used, and HIG Charting data.

## Approved design: do not change without asking

- Card "Your Drinks" with the top 3, under `InsightsHeroCard`. It pushes one screen with an inline title (a large
  title overlaps the Insights title during the push).
- Card and screen follow the period **and** the previous / next offset of Insights. Big period heading, date range,
  "N drinks on N days".
- Sections: What You Drink (Most Logged top 5, By Type, types by month), How You Drink (Typical Day, Typical Break,
  One or Several, Weekend or Week), How It's Going (What Changed, Alcohol-Free Time, Lightest and Heaviest Month),
  Fun Facts (A Long Walk, In Your Glass).
- Week hides How You Drink, types by month, and Lightest and Heaviest Month. Month hides the last two. Year shows all.
  All Time shows all except What Changed.
- Lightest and Heaviest Month: one card, two rows with a divider, each row with its own small chart and one
  highlighted bar.
- Alcohol-Free Time: one moon per day in Week and Month, about one per month in Year and All Time.
- Neutral tone (`VOICE.md`), no badges, no records. Walk and glass are the only converters. SwiftUI and Swift Charts
  only, no new UIKit.

## Rules for the calculations

- Every number comes from the logged events and changes when a drink is logged, edited or deleted. No sample data, no
  schema change, no migration, nothing new stored.
- Pure calculations are value types in `Domain/`, with calendar, `now` and density injected, no SwiftUI and no
  `ModelContext`. The view model only adapts and formats. Views hold no logic.
- Count portions, not logs: `quantity` 3 is 3 drinks. Days use the local calendar, as `gramsByDay` does.
- Alcohol-free days only through `AlcoholFreeDayRule`.
- Physical mass and calories use density 0.789. Amounts shown in the user's unit use the mode density and the existing
  formatters (grams or standard drinks). The prototype shows fixed grams; that is not a decision.
- Most Logged groups by name, volume and strength; an unnamed drink by type, volume and strength. Do not use
  `displayName(in:)` as the key: it contains the count. Define a stable order for ties.
- Types come from `DrinkTypeGroup`, so every category, also Cognac and Custom, lands in exactly one type. Percentages
  add up to 100. Decide and test what 0 % drinks do in each figure.
- Only finished months that started on or after the first log compete for lightest and heaviest. A month without logs
  after the first log counts as zero. Define ties, and hide the card with fewer than two such months.
- Volume: ml below 1 l, litres from 1 l, fl oz for those unit systems. Pure alcohol = volume x count x ABV.
- No division by zero, NaN or empty chart: define the result for no drinks in the period, one drink, future days, and
  no previous period. Hide a part that has nothing to say; never show an empty card.
- What Changed also covers more, equal and no previous drinks. The prototype only shows "less".

## Open decisions: ask me one at a time, with your recommendation, before the plan

1. **What Changed window.** The owner decided on 2026-12-06 that the Insights trend compares with the *whole* previous
   period (`InsightsViewModel+TrendWindows.swift`). The prototype's Year text says "the same time last year", which
   contradicts it. Default: reuse `trendWindows`, so both numbers on Insights agree.
2. **Weekend reference.** 43 % (3 of 7 days) is wrong in an unfinished period. Default: the real share of Friday to
   Sunday among the elapsed days.
3. **Lightest / heaviest:** by grams or by number of drinks? In All Time: a concrete month ("February 2025") or the
   average calendar month, as in the prototype?
4. **Typical Break and Typical Day:** mean or median, rounding, and which gaps count at the edges of the period.
5. **Walk.** Verify the source for about 3.5 kcal per kg per hour. Use a fixed 70 kg, or `UserProfile.bodyWeightKg`
   (default 70, no screen asks for it)? A Settings field is a separate task.
6. **Types by month headline:** a fixed neutral title, or a sentence computed from the data ("Beer in summer, wine in
   winter")? Default: fixed title.
7. **Guideline Comparison with US, AU and CA.** The prototype adds them. The card multiplies the *daily* limit by the
   number of days, so AU shows 28 std a week although its weekly limit is 10, and WHO shows 14 instead of 10. Fix the
   limit first, or leave this card out of the feature? Never change guideline logic before I confirm.

I verify every calculation by hand: put the formula and one worked example with real numbers for each into the plan.

## TDD and tests

- For each behaviour: write the test, run it, **see it fail for the right reason**, write the least code, see it pass,
  refactor. Do not write production code first. Report the red and the green run for each task.
- Swift Testing in `drinkpulseTests/`, mirroring the source folders. Coverage: Domain 100 %, view model at least 90 %.
- Edge cases: no events, one event, `quantity` above 1, 0 % ABV, equal counts, unnamed drinks, midnight and DST days,
  leap year, week start by locale, first log inside the period, running and past periods, a year with one month.
- The prototype changed `guidelineComparisons` to six rows; `guidelineComparisons_alwaysThreeRows` pins three. Change
  that test only if decision 7 says so.
- UI test, in XCTest because of FB25692723, on a deterministic seeded dataset: the card shows the top drinks, opens
  the screen, the figures match the seed, switching the period changes card and screen, Week hides the parts listed
  above, and logging a drink changes a figure.
- Add the new screen to the Insights accessibility audit. Check Light, Dark and AX5 in screenshots. Charts need an
  accessible summary and every moon or glass picture needs text that carries the same fact.

## Code from the prototype

- Port the views from `drinkpulse/Features/Insights/YourDrinks/`. Rename every `Sample...` type, delete
  `YourDrinksSample.swift` and the "Prototype with sample data" footer.
- Keep the chart colours for the four types: checked for colour-vision deficiency in the order beer, wine, mixed,
  spirits. The Light beer colour is below 3:1 on white, so keep the visible labels.
- The category axis of the What Changed chart did not line its labels up with the bars; keep the separate label column.
- Put all text into `Localizable.xcstrings` with keys in the existing style and correct plurals. Do not copy the
  catalog changes of the prototype branch (auto-extracted keys such as "Change", "Days", "Month").
- Files below 300 lines, previews for every view, no force unwraps (one prototype preview has one).
- All Time with a long history must stay fast: compute once per data or period change, not per view update. Extend
  `ScreenComputePerformanceTests`.

## Verification

- Build and test through Xcode MCP on the iPhone 18 Pro simulator, never on a physical iPhone. Zero warnings.
- Scoped runs only: the affected unit classes and at most one UI class per run. Never start the full suite; propose it
  at the end and say why.
- Look at screenshots of Week, Month, Year and All Time yourself, in Light and Dark, and fix what looks wrong.
- Finish with the end-of-task checklist in `AGENTS.md` (living docs, DEVLOG, plan tracking, todo, current focus), leave
  the app running, and tell me briefly what I see, where to tap and what you did not verify. Then wait for my OK to merge.

Start with the reading list, then ask me the first open decision.
