---
created: 2026-12-18T22:30:00.000Z
title: Log 0 % drinks and show them in Your Drinks
area: ui
severity: minor
files:
  - drinkpulse/Features/AddDrink/DrinkTypePreset.swift
  - drinkpulse/Features/AddDrink/DrinkServingOptions.swift
  - drinkpulse/Domain/AlcoholFreeDayRule.swift
---

**Status:** built as plan 0054 (2026-12-19) on `feature/alcohol-free-drinks`. The final rules are in `docs/domain.md`.

## Problem

The owner wants to honour alcohol-free drinks (beer, whiskey and so on) in Insights: they are a good sign. Your Drinks
(plan 0053) never counts 0 % drinks. The strength wheel starts at 0.5 % for every type, so a 0 % drink can only come from
an import today; a card alone would be empty for almost everyone.

## Direction (owner, 2026-12-18: after plan 0053)

1. Log 0 % in Add Drink and Edit Drink.
2. Card "Alcohol-Free Drinks" on the Your Drinks screen, in How It's Going under Alcohol-Free Time: count, days, most
   logged one. Shown from the first such drink. No badges, no records.
3. A period with only 0 % drinks shows the Your Drinks card in Insights too (plan 0053 hides it).

## Decisions

- Decided (owner, 2026-12-18): only 0 % is alcohol-free. A label with "<0.5 %" is logged as 0.5 %, the upper limit (500 ml:
  at most 1.97 g), and ends an alcohol-free day as today. `AlcoholFreeDayRule` does not change.
- Decided (owner, 2026-12-19): the strength wheel starts at 0 %, and a row "Low or No Alcohol" under the wheels has two
  capsules, "0.0%" and "≤0.5%". At most one is on; a second tap turns it off and brings back the last normal strength. The
  capsules are derived from the strength and nothing new is stored. Pattern: local branch `proto/alcohol-free-toggle`
  (`7069aaf1`), not for merge; the real version is written again, test first.
  - Caption under the card: "Doesn't count as alcohol." at 0 %, "Logged as 0.5%. Counts as alcohol." up to 0.5 %. The text
    change is animated. The caption replaces the planned hint about labels with "<0.5%".
  - Still to check: VoiceOver, narrow iPhones, the 0.1 % precision.
- Added (owner, 2026-12-19): a small marker on History rows that tells 0 % drinks from drinks up to 0.5 %. Its look is
  proposed in the plan. "Alcohol-free" is only used for 0 %.
- Decided (owner, 2026-12-19): a 0 % drink is not written to Apple Health. Changing a drink to 0 % removes its sample,
  changing it from 0 % to a higher strength writes one. Drinks above 0 % are written as today.
- Decided (owner, 2026-12-19): the Your Drinks card lists drinks with alcohol and shows "3 alcohol-free drinks on 2 days"
  under them whenever the period has 0 % drinks; with only 0 % drinks it shows that sentence alone. Pattern: `b346fd1d` on
  `proto/alcohol-free-toggle`.
- For the plan: whether the "Drinks" tile on Today counts 0 % drinks, as it does now.

Prompt for a new session: `.planning/prompts/alcohol-free-drinks-superpowers.md`.
