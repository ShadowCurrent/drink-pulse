# Prompt: log 0 % drinks and show them in Your Drinks (superpowers, inline, TDD)

Paste everything below the line into a new session, after plan 0053 (Your Drinks) is merged.

---

Build "Alcohol-Free Drinks" with superpowers: log 0 % drinks, and a card for them on the Your Drinks screen.

## How to work

- Everything inline in this session. **No subagents**, also not for review. No GSD workflow.
- Skill order: `brainstorming` (only the open decisions below), `writing-plans`, `executing-plans` inline,
  `test-driven-development`, `verification-before-completion`. Finish with your own review of the whole diff.
- Talk to me in Polish. Files, code, tests and commits in English.
- Plan in `docs/plans/` with the next number from `INDEX.md`, at most 3 tasks, each one commit. No code before my OK.
- Branch `feature/alcohol-free-drinks` from `gsd/v1.5-reliability-hardening`. Local commits only. When everything is
  done and verified, stop and wait for my OK; only then merge locally into that branch. No push.

## Read first

1. `AGENTS.md` and its "Documentation to consult" list.
2. `.planning/todos/pending/2026-12-18-alcohol-free-drinks.md` and `docs/plans/0053-your-drinks/`.
3. `DrinkTypePreset` (`fullAbvRange` starts at 0.5 %), `DrinkServingOptions`, `AlcoholFreeDayRule`, `HealthService`,
   `Domain/DrinkStatistics/`, `Features/Insights/YourDrinks/`, `docs/domain.md`, and their tests.
4. Apple documentation through Xcode MCP for every API used.

## Agreed

- 0 % can be logged and edited for every drink type. Existing drinks and default strengths do not change.
- Card "Alcohol-Free Drinks" in How It's Going, under Alcohol-Free Time: count, days, most logged one. Hidden without
  such drinks. A quiet, warm tone is fine (`VOICE.md`); no badges, no records.
- 0 % drinks stay out of every other Your Drinks figure. A period with only 0 % drinks shows the Insights card.
- No schema change, nothing new stored.
- Only 0 % is alcohol-free (owner, 2026-12-18). Every strength above 0 % is alcohol, as today: it counts in all figures and
  ends an alcohol-free day. `AlcoholFreeDayRule` does not change. Rejected: treating drinks up to 0.5 % as alcohol-free.
- A label that says "<0.5 %" or "up to 0.5 %" is logged as 0.5 %, the upper limit: 500 ml x 0.005 x 0.789 = 1.97 g at most.
- The strength can go below 0.5 %: 0 % at both precision settings, and 0.1 to 0.4 % at the 0.1 % precision.
- A short hint at low strengths, for example "If the label says less than 0.5%, choose 0.5%." Final words per `VOICE.md`.

## Open decisions: ask me one at a time, with your recommendation, before the plan

1. How to choose 0 % in the form: the first value of the strength wheel, or a separate control?
2. Is a 0 % drink written to Apple Health?
3. What the Insights card shows when the period has only 0 % drinks.

I verify every calculation by hand: put the formula and one worked example into the plan.

## Tests and verification

- Failing test first, for each behaviour. Domain 100 %, view model at least 90 %. UI tests in XCTest (FB25692723): log a
  0 % drink, see the card, the day stays alcohol-free.
- Xcode MCP, iPhone 18 Pro simulator, scoped runs, at most one UI class per run. Propose the full suite, never start it.
- Screenshots in Light, Dark and AX5. Then the end-of-task checklist in `AGENTS.md`.

Start with the reading list, then ask me the first open decision.
