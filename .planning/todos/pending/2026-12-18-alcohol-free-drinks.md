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

## Problem

The owner wants to honour alcohol-free drinks (beer, whiskey and so on) in Insights: they are a good sign. Your Drinks
(plan 0053) never counts 0 % drinks. The strength wheel starts at 0.5 % for every type, so a 0 % drink can only come from
an import today; a card alone would be empty for almost everyone.

## Direction (owner, 2026-12-18: after plan 0053)

1. Log 0 % in Add Drink and Edit Drink.
2. Card "Alcohol-Free Drinks" on the Your Drinks screen, in How It's Going under Alcohol-Free Time: count, days, most
   logged one. Shown from the first such drink. No badges, no records.
3. A period with only 0 % drinks shows the Your Drinks card in Insights too (plan 0053 hides it).

## Open decisions

- Decided (owner, 2026-12-18): only 0 % is alcohol-free. A label with "<0.5 %" is logged as 0.5 %, the upper limit (500 ml:
  at most 1.97 g), and ends an alcohol-free day as today. `AlcoholFreeDayRule` does not change.
- Whether a 0 % drink is written to Apple Health (its count would be 0).

Prompt for a new session: `.planning/prompts/alcohol-free-drinks-superpowers.md`.
