---
created: 2026-12-18T19:36:00.000Z
title: Add extended drink statistics (13 ideas chosen by the owner)
area: ui
severity: minor
files:
  - drinkpulse/Features/Insights/InsightsView.swift
  - drinkpulse/Features/Insights/InsightsViewModel.swift
  - drinkpulse/Features/Insights/Components/GuidelineComparisonCard.swift
---

## Problem

Insights shows how much the user drinks, but little about what, when and how. The data is already stored (type, name,
volume, strength, count, time). The owner wants statistics that are interesting, describe habits and help to cut down.

**Status:** the look is approved by the owner (2026-12-18) as a throwaway prototype with fixed sample data, on the local
branch `proto/your-drinks` (do not merge). No calculation is approved or built. Next: build the real feature with the
prompt in `.planning/prompts/your-drinks-superpowers.md`. After the owner accepts the result, it is merged into the v1.5 milestone branch.

## Approved design (prototype, 2026-12-18)

- Card "Your Drinks" (top 3) under the Insights total; it pushes one screen with an inline title.
- Card and screen follow the Insights period. Week hides "How You Drink", drink types by month, and the lightest and
  heaviest month; Month hides the last two; All Time hides "What Changed".
- Added to idea 9: the heaviest month. Card "Lightest and Heaviest Month", two rows, each with its own small chart.
- Alcohol-free time as moons: one per day in Week and Month, one per month in Year and All Time.
- US, AU and CA in Guideline Comparison are in the prototype. Open: the card uses the daily limit x days, so AU shows
  28 std a week although its weekly limit is 10.

## Chosen by the owner

**What you drink**
1. Most logged drinks: top 5 in the period.
2. Split by type: beer / wine / spirits / mixed.
3. Seasonality: drink types by month.

**How you drink**
4. Typical drinking day: average over days with alcohol only.
5. One or several: number of days that end at 1, 2, 3 or 4+ drinks.
6. Weekend versus week: share of alcohol on Friday to Sunday.
7. Typical break: days between days with alcohol.

**How it is going**
8. Where the difference came from: "120 g less than last month, mostly less wine".
9. Calmest month.
10. Alcohol-free days as time: "243 days, about 8 months".
11. Different countries: the same period against more guidelines.

**Fun facts**
12. Walk: calories from alcohol as walking time.
13. What was in the glass: total volume and the pure alcohol in it.

## Owner rules

- Every result must come from the logged drinks and change when new drinks are logged. No one-time reveal cards.
- No badges or achievements for these statistics. Converters are welcome, but no burgers (another app has them).
- The app should not feel stiff, but must not be overloaded.
- Walk and glass are the only converters. Glass shows millilitres or litres, depending on the total volume.

## Proposals before the prototype

The approved design above wins where they differ. The calculation rules are still not approved.

- **Placement:** one "Your Drinks" card in Insights that opens a separate SwiftUI screen with the four groups, using the
  period chosen in Insights. Rejected: all as Insights cards (too long), a new tab (too much for this content).
  Item 11 extends the Guideline Comparison card, which shows only WHO, UK and DE today; US, AU and CA limits exist.
- **Order:** What you drink and How you drink, then How it is going, then Fun facts.
- **Tone:** neutral ("Most logged"), no records for drinking.
- **1:** group unnamed drinks by type, volume and strength. Many entries have no name, so this is required.
- **3:** show only with about a year of data. **6:** show the 43 % reference (3 of 7 days).
- **9:** full months only; a month without logs looks like an alcohol-free month.
- **10:** count from the first log, with `AlcoholFreeDayRule`.
- **12:** always "about"; normal pace, about 3.5 kcal per kg per hour (check the source before use); alcohol calories
  only, as the app does today. Wording is "equals", never "you must burn it". `UserProfile.bodyWeightKg` exists
  (default 70) but no screen asks for it: use 70 kg and add an optional Settings field, no migration needed.
- **13:** volume x count x ABV, so it does not depend on the guideline density. Each figure below 1 l in ml, from 1 l in
  litres; fl oz when that unit is set.
- **12 and 13:** for the period chosen in Insights, with the difference from the previous period.

All 13 can be computed from stored data without a schema change. The owner must confirm new calculations and any
guideline change before implementation.

## Not chosen

Time of day, biggest change, what ends in a heavier day, pace, the day after, new this year. Other ideas discussed and
not chosen: widget, Siri and Shortcuts, favourites, own goals, limit preview in Add Drink, year map, yearly summary.
