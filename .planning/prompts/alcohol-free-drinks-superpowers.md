# Prompt: alcohol-free drinks, plan and build (superpowers, inline, TDD)

Paste everything below the line into a new session. The brainstorming is done; this session starts with the plan.

---

Plan and build "Alcohol-Free Drinks". All product decisions are made and I approved two prototypes. Do not reopen them.

## How to work

- Everything inline in this session. **No subagents**, also not for review. No GSD workflow.
- Skill order: `writing-plans`, `executing-plans` inline, `test-driven-development`, `verification-before-completion`.
  Skip `brainstorming`. Finish with your own review of the whole diff.
- Talk to me in Polish. Files, code, tests and commits in English.
- Plan in `docs/plans/` with the next number from `INDEX.md`, at most 3 tasks, each one commit. No production code before
  my OK for the plan.
- Work on the existing local branch `feature/alcohol-free-drinks` (from `gsd/v1.5-reliability-hardening`). Local commits
  only. When everything is done and verified, stop and wait for my OK; only then merge locally into that branch. No push.

## Read first

1. `AGENTS.md` and its "Documentation to consult" list.
2. `.planning/todos/pending/2026-12-18-alcohol-free-drinks.md` (decisions) and `docs/plans/0053-your-drinks/`.
3. The prototypes: `git diff gsd/v1.5-reliability-hardening proto/alcohol-free-toggle -- drinkpulse` (last commit
   `b346fd1d`). They show the look and the behaviour I accepted. **Never merge or cherry-pick that branch**: it has fixed
   English strings, a hard-coded 0 in the strength grid, sample data in `UITestSeed` and no tests. Write the code again, test first.
4. `DrinkTypePreset`, `DrinkServingOptions`, `DrinkServingSection`, `EditDrinkServing`, `ReminderDaysRow` (capsule style),
   `EventRow` and `EventRowStrings`, `HealthService`, `LoggedDrink`, `Features/Insights/YourDrinks/`, `docs/domain.md`, and
   their tests. Copy rules: `~/Developer/drinkpulse-native-proto/VOICE.md`.
5. Apple documentation through Xcode MCP for every API used.

## Decided

**Rule**
- Only 0 % is alcohol-free. Every strength above 0 % is alcohol, counts in all figures and ends an alcohol-free day.
  `AlcoholFreeDayRule` does not change. "Alcohol-free" is never written about a drink above 0 %.
- A label with "<0.5 %" is logged as 0.5 %: 500 ml x 0.005 x 0.789 = 1.97 g at most.
- No schema change, nothing new stored. Existing drinks and the default strengths of all types do not change.

**Form (Add Drink and Edit Drink)**
- The strength wheel starts at 0 % for every type, at both precision settings; the 0.1 % precision also offers 0.1 to 0.4 %.
- Row "Low or No Alcohol" under the wheels with two capsules, `0.0%` and `≤0.5%`. Colours: off like the date capsules, on
  like `ReminderDaysRow`. At AX sizes they are stacked, with a checkmark.
- The capsules are derived from the strength: 0 is the first, above 0 up to 0.5 % is the second, anything else is none. A
  tap sets 0 or 0.5 %. A second tap brings back the last normal strength, or the default of the type if there is none.
- Caption under the card, only while a capsule is on: "Doesn't count as alcohol." or "Logged as 0.5%. Counts as alcohol."
  (with the real strength). This replaces the text in the prototype, which is wrong on a day that already has alcohol.
- Changes are animated the same way from a capsule and from the wheel, only when the choice changes, and follow Reduce
  Motion. The caption text must not jump between the two captions either.

**History**
- A small capsule, `0.0%` or `≤0.5%`, next to the name of such a drink. Other rows do not change. My idea so far: it replaces
  the strength in the second line, so the value is not shown twice. A strength of 0.1 to 0.4 % must stay readable. Show me
  the exact look in the plan as a text sketch. VoiceOver must still say the strength once.

**Apple Health**
- A 0 % drink is not written, also not by the backfill. Changing a drink to 0 % removes its sample; changing it from 0 % to
  a higher strength writes one. Drinks above 0 % are written as today.

**Insights**
- The list on the Your Drinks card stays the drinks with alcohol. Under it, after a divider, "3 alcohol-free drinks on
  2 days" whenever the period has 0 % drinks. With only 0 % drinks the card shows that sentence alone; without any drinks it
  stays hidden.
- On the screen, the heading shows the same sentence when the period has only 0 % drinks.
- Card "Alcohol-Free Drinks" in How It's Going, under Alcohol-Free Time: count, days, most logged one. Hidden without
  such drinks. Quiet tone, no badges, no records.
- 0 % drinks stay out of every other Your Drinks figure. Same window as the other figures; drinks dated after today never count.

## Watch out

- `defaultABVIndex` is an index into `fullAbvRange`, which starts at 0.5 %. Starting the range at 0 moves every default by one
  step. Pin the default strength of all types with a test before changing the range.
- `HealthService.performWrite` is shared by write, update and backfill. An update to 0 % must still delete the old sample.
- The Your Drinks report is cached; a changed or added 0 % drink must change the card.
- The type change in Edit Drink builds the serving section again (`.id(serving.category)`), so its remembered strength is lost.

## One thing to propose in the plan

The "Drinks" tile on Today (`DashboardViewModel.todayDrinkCount`) counts every log, so a 0 % drink raises it while the pure
alcohol stays the same. Say in the plan whether you would keep or change that, with a reason. I decide when I approve the plan.

## Plan content

I verify every calculation by hand: put each formula and one worked example into the plan (grams and the Health count at 0 %,
0.5 % and 5 %; count and days of the 0 % drinks; which capsule belongs to 0, 0.1, 0.4, 0.5 and 0.6 %).

## Tests and verification

- Failing test first, for each behaviour. Domain 100 %, view model at least 90 %, services at least 85 %.
- UI tests in XCTest (FB25692723): log a 0 % drink with the capsule, see the marker in History, the sentence and the card in
  Insights, and the day stays alcohol-free; edit a 0 % drink back to a normal strength.
- Xcode MCP, iPhone 18 Pro simulator, scoped runs, at most one UI class per run. Propose the full suite, never start it.
  After adding a file, the first build in Xcode can fail with "Cannot find ... in scope"; build once more before looking for a cause.
- Also check: VoiceOver labels and the selected state, a narrow iPhone (iPhone 17e simulator), the 0.1 % precision.
- Screenshots in Light, Dark and AX5. Then the end-of-task checklist in `AGENTS.md`.

Start with the reading list, then show me the plan and wait for my OK.
