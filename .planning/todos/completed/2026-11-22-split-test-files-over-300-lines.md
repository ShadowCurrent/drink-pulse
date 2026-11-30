---
created: 2026-11-22T10:06:11.763Z
title: Split test files over 300 lines
area: testing
severity: cosmetic
files:
  - drinkpulseTests/Features/Insights/InsightsViewModelTests+Aggregates.swift
  - drinkpulseTests/Features/Dashboard/DashboardViewModelTests+Metrics.swift
  - drinkpulseTests/Services/HealthServiceTests.swift
---

## Problem

**Closed 2026-11-30 by quick 261130-e6t.** The audit figures were stale at close
(`InsightsViewModelTests+Aggregates.swift` 322, `DashboardViewModelTests+Metrics.swift` 293,
`HealthServiceTests.swift` 302). The three files were split into responsibility extensions
(`+SoberDays`, `+PeriodWindows`, `+ErrorPaths`, `+Authorization`) with test bodies moved verbatim and
per-suite test counts unchanged (Insights 80, Dashboard 69, HealthService 23). The AGENTS.md find command now
covers `drinkpulse`, `drinkpulseTests` and `drinkpulseUITests`.

Original text follows.

Three test files exceed the 300-line ceiling: `InsightsViewModelTests+Aggregates.swift` 335,
`DashboardViewModelTests+Metrics.swift` 327, `HealthServiceTests.swift` 302. The enforced find
command covers only `drinkpulse/`, so they were never flagged.

## Solution

Split by responsibility into `+Name.swift` extensions; optionally widen the find command to the
test targets. After the revamp.
