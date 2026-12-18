---
created: 2026-12-18T19:36:00.000Z
title: Insights spend adds prices in different currencies
area: general
severity: major
files:
  - drinkpulse/Features/Insights/InsightsViewModel+HealthMetrics.swift
  - drinkpulse/Features/Insights/InsightsViewModel+Formatting.swift
---

## Problem

`InsightsViewModel.periodSpend` adds every `price` in the period and ignores `priceCurrency`. `formattedSpend` then
labels the sum with the profile currency. Example: 10 EUR and 20 PLN show as 30 in the profile currency.
`periodSpendPerDay` has the same error. Found by reading the code on 2026-12-18; not reproduced in the app.

## Solution

First the owner decides how to show mixed currencies ("Multi-currency spend aggregation" in
`.claude/context/open-questions.md`). Then write a failing test with two currencies and fix both values. Events without
`priceCurrency` use the profile currency (docs/domain.md).
