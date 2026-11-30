---
created: 2026-11-22T10:06:11.763Z
title: Remove dead Today / Insights code and keys
area: general
severity: cosmetic
files:
  - drinkpulse/Features/Dashboard/Components/HeroStatusLabel.swift
  - drinkpulse/Features/Dashboard/Components/TodayHeroCard.swift
---

## Problem

Plan 0046 final review M6 and a docs mismatch:
- `InsightsViewModel.comparisonLabel` has no production caller after R13.
- `today.status` identifier cannot be queried (inside the hero's combined element, R5).
- `insights.metric.risk.*` keys unused (D0046-15 says remove when unused).
- `docs/domain.md` / AGENTS.md describe an `AlcoholUnit.units` case; the enum has only `grams`
  and `standardDrinks`.

## Solution

Delete after the R13 decision; fix the domain doc (living doc). Fits port step 11 (cleanup).

## Status (2026-11-30, quick 261130-e6s)

- `comparisonLabel`: resolved. Deleted by plan-0051 commit 835a55dc.
- `today.status` identifier: still open. No UI test queries it; removing it needs a Swift edit in
  `HeroStatusLabel.swift` plus a build, which was outside S6.
- `insights.metric.risk.*` keys: resolved. Deleted by plan-0051 commit 98e0cdbf.
- `AlcoholUnit.units` mention: resolved. `docs/domain.md` was corrected in plan-0029; the AGENTS.md
  Calculations section is corrected by quick 261130-e6s.
