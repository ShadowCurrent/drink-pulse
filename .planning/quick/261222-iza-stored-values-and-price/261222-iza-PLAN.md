---
phase: quick-261222-iza
plan: 01
type: tdd
wave: 1
depends_on: []
files_modified:
  - drinkpulse/Domain/Int+Saturating.swift
  - drinkpulse/Domain/PriceLimits.swift
  - drinkpulse/Domain/UnitSystem+ServingLabels.swift
  - drinkpulse/Domain/DrinkStatistics/WalkEquivalent.swift
  - drinkpulse/Domain/DataTransfer/DataImporter.swift
  - drinkpulse/Features/Dashboard/DashboardViewModel.swift
  - drinkpulse/Features/Insights/InsightsViewModel+HealthMetrics.swift
  - drinkpulse/Features/Insights/YourDrinks/HowYouDrinkSection.swift
  - drinkpulse/Features/AddDrink/DrinkPrice.swift
  - drinkpulse/Features/History/Components/PriceCurrencySection.swift
  - drinkpulse/UITestSeed.swift
  - drinkpulse/UITestSeed+Fixtures.swift
autonomous: true
requirements: [QUICK-261222-iza]
must_haves:
  truths:
    - "A drink already stored with an infinite or huge volume does not crash Today, Insights, Your Drinks or History, so the user can delete it"
    - "Calories of normal drinks do not change"
    - "The price field does not take a minus sign, and no form saves a negative price"
    - "An imported drink with a negative or huge price is stored without the price; a newer record with such a price keeps the stored one"
---

# Safe amounts in Today and Insights, no negative price

<objective>
Follow-up to 261222-i7l, owner decisions of 2026-12-22: make the calorie conversions in Today and Insights safe for values stored by
an earlier import, and allow no negative price, neither in the forms nor through an import (the price is rejected, the drink stays).
</objective>

<approach>
- `Int(saturating:)`: truncates like `Int(_:)`; not finite is 0, too large is `Int.max` (the rule `DPPercent` already uses).
  Used wherever a stored amount becomes an `Int`. The formulas do not change.
- `PriceLimits` (Domain): 0 to 1 000 000 000, one rule for the forms and the import.
- A UI test opens every tab with such a drink, because a trap may also be outside the calorie code.
- Scoped tests only (owner decision: no full suite).
</approach>
