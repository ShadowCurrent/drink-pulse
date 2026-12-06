---
created: 2026-12-06T13:55:00.000Z
title: App-wide locale-aware number formatting
area: domain
severity: minor
files:
  - drinkpulse/Domain/AlcoholUnit.swift
  - drinkpulse/Domain/DataTransfer/ImportError.swift
  - drinkpulse/Domain/GuidelineChoice+Display.swift
  - drinkpulse/Domain/UnitSystem+ServingLabels.swift
  - drinkpulse/DesignSystem/LimitGaugeRow.swift
  - drinkpulse/Features/AddDrink/Components/DrinkServingSection.swift
  - drinkpulse/Features/AddDrink/Components/RecentDrinkRow.swift
  - drinkpulse/Features/Dashboard/Components/GuidelineAlertCard.swift
  - drinkpulse/Features/Dashboard/Components/TodayHeroCard.swift
  - drinkpulse/Features/History/Components/EventRowStrings.swift
  - drinkpulse/Features/History/EditEventView.swift
  - drinkpulse/Features/Insights/InsightsPeriod.swift
  - drinkpulse/Features/Insights/InsightsTrend.swift
  - drinkpulse/Features/Insights/InsightsViewModel+Announcement.swift
  - drinkpulse/Features/Insights/InsightsViewModel+Formatting.swift
  - drinkpulse/Features/Onboarding/Components/OnboardingHeader.swift
  - drinkpulse/Features/Settings/Components/DataSection.swift
  - drinkpulse/Features/Settings/Components/PreferencesSection.swift
---

## Problem

Displayed numbers are formatted with printf-style `String(format:)` (for example `%.1f`), which
ignores the user's locale: a Polish or German user sees "2.5" instead of "2,5". The root is
`AlcoholUnit.formattedValue` (Domain), which every value label, chart mark, Audio Graph descriptor
and gauge goes through. Quick task 261206-k7q (audit M6, side finding B3) made both Insights charts
share that one formatter, but did not make it locale-aware (owner decision 2026-12-06, option 1).

`grep -rln 'String(format:' drinkpulse --include='*.swift' | grep -v Preview` on 2026-12-06 lists
the 18 files above (33 call sites). Some call sites format a localized template with `%@` and are not
number formatting; each one needs a look.

## Solution

Propose before implementing (AGENTS.md: the calculation and formatting module is flagged):

- Replace `AlcoholUnit.formattedValue` with `FloatingPointFormatStyle` (`.number.precision(...)`)
  or an injected `Locale`, keeping the exact value and formatting only at the leaf.
- **Flag it as a Domain formatting change.** The owner hand-verifies it.
- Keep Domain coverage at 100 %. Add tests with an explicit `Locale` (en, pl, de) so they do not
  depend on the simulator locale.
- Update the UI tests that assert formatted text (for example "2.0 std", "4.0 std", the hero total
  sampled by `InsightsAccessibilityAuditUITests`). The simulator's system locale is Polish, so the
  app's numbers change in every UI test that matches them.
- Walk the remaining `String(format:)` call sites file by file and move the number formatting ones
  to the same style.
