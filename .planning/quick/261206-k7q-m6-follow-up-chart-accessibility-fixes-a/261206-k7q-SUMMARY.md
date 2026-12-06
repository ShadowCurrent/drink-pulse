---
phase: quick-261206-k7q
plan: 01
subsystem: insights-charts-accessibility
status: complete
tags: [accessibility, voiceover, audio-graph, swift-charts, insights, M6, OBS-A]
requires: [3a885bae]
provides:
  - ChartPoint.isFuture / spokenPoints (future-slot helper)
  - vm.chartValueAxisTitle
  - InsightsChartAccessibilityUITests (raw-key regression on all periods, elapsed slots, weekday container)
affects: [Insights hero area chart, Weekday Patterns card, both Audio Graph descriptors]
tech-stack:
  added: []
  patterns:
    - "Pure date helper with injected now and calendar; chart passes vm.now"
    - "Audio Graph descriptors in display units with an injected grams formatter (value * divisor)"
key-files:
  created:
    - drinkpulse/Features/Insights/ChartPoint+Future.swift
    - drinkpulseTests/Features/Insights/ChartPointFutureTests.swift
    - drinkpulseTests/Features/Insights/InsightsViewModelTests+ChartAxisTitle.swift
    - drinkpulseUITests/Features/Insights/InsightsChartAccessibilityUITests.swift
    - .planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md
  modified:
    - drinkpulse/Features/Insights/Components/AlcoholAreaChart.swift
    - drinkpulse/Features/Insights/Components/AlcoholAreaChart+Accessibility.swift
    - drinkpulse/Features/Insights/Components/InsightsHeroCard.swift
    - drinkpulse/Features/Insights/Components/WeekdayBarChart.swift
    - drinkpulse/Features/Insights/Components/WeekdayBarChart+Accessibility.swift
    - drinkpulse/Features/Insights/InsightsView.swift
    - drinkpulse/Features/Insights/InsightsViewModel+Formatting.swift
    - drinkpulse/Localizable.xcstrings
    - drinkpulseTests/Features/Insights/AlcoholAreaChartAXDescriptorTests.swift
    - drinkpulseTests/Features/Insights/WeekdayBarChartAXDescriptorTests.swift
    - drinkpulseUITests/Features/Insights/InsightsAccessibilityAuditUITests.swift
    - .planning/AUDIT-BACKLOG-2026-11-30.md
    - .planning/debug/m6-insights-chart-voiceover-large-number.md
    - .claude/context/open-questions.md
    - .claude/context/current-focus.md
    - docs/architecture.md
    - docs/DEVLOG.md
decisions:
  - "B1 (owner, locked): future slots of the current period stay drawn but are hidden from VoiceOver and dropped from the Audio Graph descriptor"
  - "B2: label the weekday Chart 'Average per weekday' (the nameless level was the Chart), keep the GroupBox container"
  - "B3 (owner option 1): charts share vm.formattedValue / AlcoholUnit.formattedValue; Domain formatting unchanged; locale-aware formatting deferred to a TODO"
  - "Rejected: a 'no data yet' value for future days (still focus stops)"
metrics:
  duration: "~14 min"
  completed: 2026-12-06
commits: 3
plan_head_before: fe9b97ee17dea647cd6e3a34dd774277ad82a2e0
plan_head_after: 9c174edb24567e40d7f1da7ba90a61b8cc058745
actuals:
  tokens: 16300
  tasks: 3
  commits: 3
---

# Phase quick-261206-k7q Plan 01: M6 follow-up, Insights chart accessibility Summary

Future area-chart slots hidden from VoiceOver and Audio Graph via a pure `ChartPoint.isFuture` helper, one shared value formatter with a unit-aware, display-unit Audio Graph y axis for both charts, a labelled weekday `Chart`, and a raw-key UI regression over all four periods; M6 / OBS-A closed as fixed by `3a885bae`.

## Commits

| Task | Commit | Message |
|------|--------|---------|
| 1 (tracer, B1) | `b1f0b7da` | hide future area-chart slots from VoiceOver and Audio Graph (B1) |
| 2 (B3) | `101eee05` | share chart value formatter and unit-aware Audio Graph y axis (B3) |
| 3 (A + B2) | `9c174edb` | widen raw-key chart regression, label weekday chart, close M6 (A, B2) |

No AI attribution in commit messages (AGENTS.md). Nothing pushed.

## What changed

- **B1**: `ChartPoint.isFuture(relativeTo:unit:calendar:)` is `calendar.compare(date, to: now, toGranularity: unit) == .orderedDescending`; `spokenPoints` filters. `AlcoholAreaChart` gains `var now: Date = .now` (hero passes `vm.now`), marks use `.accessibilityHidden(point.slot >= data.count || point.isFuture(...))`, the descriptor receives `spokenPoints(...)`. Marks, domain, padding, selection and limit rule unchanged.
- **B3**: `vm.chartValueAxisTitle` (nil profile or grams: "Grams"; standard drinks: "Standard drinks", UK "Units"). Both descriptors take `unitDivisor`, `valueAxisTitle`, `formattedValue`; y data and range are grams / safe divisor (exact), provider returns `formattedValue(value * divisor)`. `WeekdayBarChart` takes required `formattedValue` (grams in) and `valueAxisTitle`; bar value is `formattedValue(bar.averageGrams)`; printf formatting removed from both weekday files. `AlcoholUnit` untouched. New keys `insights.chart.axis.standardDrinks`, `insights.chart.axis.units`.
- **A**: `test_allPeriods_chartsExposeNoRawTimestamp` loops Week/Month/Year/All and checks label, identifier and string/NSNumber value of every descendant of the area chart and the weekday card against `^[0-9]{6,}(\.[0-9]+)?$`, plus the app-wide identifier/label predicate. Each container is asserted non-empty.
- **B2**: weekday `Chart` gets `.accessibilityLabel("Average per weekday")` (new key `insights.chart.weekday.accessibilityLabel`). Tree before: card "Weekday Patterns" > nameless `.other` (the Chart) > 7 bars. After: card "Weekday Patterns" > chart "Average per weekday" > 7 bars. `InsightsUITests`' `staticTexts["Weekday Patterns"]` query untouched (CardTitle unchanged).

## Apple documentation consulted (Xcode MCP DocumentationSearch, 2026-12-06)

| Symbol | Framework | Availability | Rationale |
|--------|-----------|--------------|-----------|
| `ChartContent.accessibilityHidden(_:)` | Charts | iOS 16+, available on iOS 27 | "Specifies whether to hide this chart content from system accessibility features" — hides future marks while still drawing them (B1) |
| `Calendar.compare(_:to:toGranularity:)` | Foundation | long-standing, available on iOS 27 | "Compares two dates down to the specified component" — today / current month compare `.orderedSame`, so they count as elapsed |
| `AXNumericDataAxisDescriptor.init(title:range:gridlinePositions:valueDescriptionProvider:)` and `valueDescriptionProvider` | Accessibility | iOS 15+, available on iOS 27 | provider is used "to format data values into string representations that include units" — routes it through the marks' formatter; title names the unit |
| `View.accessibilityElement(children:)` / `AccessibilityChildBehavior.contain` | SwiftUI | iOS 13+/15+, available on iOS 27 | the card stays a labelled container; children become its children |
| `View.accessibilityLabel(_:)` | SwiftUI | long-standing, available on iOS 27 | "Adds a label to the view that describes its contents" — names the weekday `Chart` container (B2) |

No API deprecated or replaced; only additive use of existing APIs.

## TDD / RED-GREEN evidence

- **ChartPointFutureTests**: RED = compile failure ("Value of type 'ChartPoint' has no member 'isFuture'", "Type 'ChartPoint' has no member 'spokenPoints'"); GREEN 9/9 after the helper.
- **Descriptor + axis-title tests**: RED = compile failure ("Extra arguments at positions #3, #4 in call ... Missing argument for parameter 'unitLabel'"); first GREEN attempt 130/132 because the framework calls `valueDescriptionProvider` once while building the axis (captured `[24.0, 20.0]`); tests now clear the capture before the explicit call; 132/132.
- **B2**: `test_weekdayCard_hasNoUnlabelledContainer` FAILED before the fix ("Weekday card has unlabelled descendants of element types ["1"]", i.e. one `.other`), PASSED after labelling the `Chart`.

## Scoped test results (Xcode MCP, workspace `drinkpulse.xcodeproj`, active destination "iPhone 18 Pro" simulator iOS 27.2, checked before runs)

- `BuildProject` (build for testing): succeeded; `GetBuildLog` severity warning: 0 entries (after every task).
- Unit: `ChartPointFutureTests`, `AlcoholAreaChartAXDescriptorTests`, `WeekdayBarChartAXDescriptorTests`, `InsightsViewModelTests`: **132/132 passed**; new test names present in the result.
- UI `InsightsChartAccessibilityUITests` (one class): **3/3 passed** (`test_currentPeriods_exposeOnlyElapsedSlots`, `test_allPeriods_chartsExposeNoRawTimestamp`, `test_weekdayCard_hasNoUnlabelledContainer`).
- UI `InsightsAccessibilityAuditUITests` (one class, final code): **4/4 passed**.
- Plan greps: `isFuture` and `spokenPoints` in `AlcoholAreaChart.swift`; `String(format` in weekday files 0; `insights.chart.axis.grams` in both descriptor files 0; new axis keys 2; `yValuesMatchRawGrams` 0; debug note `status: resolved` 1; weekday label key 1.
- File size: no Swift file over 300 lines. No force unwraps, `try!` or `print(` added to production code.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Audit-test scrub at dx 0.03–0.08 selected nothing**
- **Found during:** Task 1 (audit class run 3/4)
- **Issue:** a press at the chart's leading edge did not drive `chartXSelection`, so the hero kept the period total and no date.
- **Fix:** scrub starts at the first mark's own frame (`firstMark.coordinate(0.5, 0.5)`, +4 pt), which is always an elapsed day; passed, then 4/4 on the final code.
- **Files:** `drinkpulseUITests/Features/Insights/InsightsAccessibilityAuditUITests.swift`
- **Commit:** `b1f0b7da`

**2. [Rule 1 - Bug] Provider-capture tests saw an extra framework call**
- **Found during:** Task 2
- **Issue:** `AXNumericDataAxisDescriptor` calls `valueDescriptionProvider` during construction.
- **Fix:** tests clear the captured arguments after `makeChartDescriptor()` before the explicit call.
- **Commit:** `101eee05`

**3. [Owner decision] TODO file for locale-aware formatting**
- The plan's Task 3 asked for an open question only; per the owner decision (option 1) a TODO file `.planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md` was added (18 files, 33 `String(format:)` call sites listed, flagged Domain change, 100 % Domain coverage, UI test impact under the Polish simulator locale) and the open question points to it.

Also: `ruleLabels` in the new UI test excludes both "Daily limit" and "Daily average" (the rule caption depends on the guideline). `docs/domain.md` checked: it does not describe the descriptor contract, no change. The archived Phase 11 debt ledger (DL-O12) was not edited, per plan.

## Known Stubs

None.

## Threat Flags

None. No new logging, network, or seeding hooks; the existing `-dp_uitest` hook is reused unchanged (T-k7q-01 mitigated: no `print`/Logger added).

## Full-suite proposal (owner decides; not started)

**Recommendation: optional.** No Domain or calculation code changed; the change is limited to Insights charts, covered by 4 unit classes and 2 UI classes run scoped. Options: full suite, unit-only `drinkpulseTests`, or skip (can join M4). Optional scoped extra: `InsightsUITests` and `InsightsScrubUITests` (one class per run), since they read the same screen.

## Self-Check: PASSED

- FOUND: drinkpulse/Features/Insights/ChartPoint+Future.swift
- FOUND: drinkpulseTests/Features/Insights/ChartPointFutureTests.swift
- FOUND: drinkpulseTests/Features/Insights/InsightsViewModelTests+ChartAxisTitle.swift
- FOUND: drinkpulseUITests/Features/Insights/InsightsChartAccessibilityUITests.swift
- FOUND: .planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md
- FOUND commits: b1f0b7da, 101eee05, 9c174edb (ancestors of HEAD)
