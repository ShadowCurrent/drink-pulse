---
status: resolved
trigger: "M6 / OBS-A (DL-O12): with VoiceOver on, focusing an Insights chart point reads about 816 million instead of the date and value (owner, iOS 27.2 simulator, plan 11-07, 2026-11-16)."
created: 2026-12-06T13:30:00Z
updated: 2026-12-06T13:55:00Z
---

## Current Focus

Diagnosed 2026-12-06 (quick inline debugging, no gsd-debug, owner request). The root cause is
known and was already fixed on 2026-11-17 by commit `3a885bae` (plan 11-19, audit group G05),
one day after the owner observation. The current build exposes no raw number on either chart.
What is still unproven is the spoken output on a device (CHK-00/01/02 need a device); that check
belongs to the M5 device session. No production code was changed in this session.

## Symptom

OBS-A (`.planning/milestones/v1.4-phases/11-ios-27-release-verification/11-DECISION-OBS-A.md`):
VoiceOver reads about 816 million on a point of the Insights area chart.

## Root cause (confirmed from history, not a hypothesis)

816 476 400 s after the `Date` reference date (2001-01-01 00:00 UTC) is 2026-11-16 at local
midnight. Before `3a885bae`, the area chart drew an `AreaMark` and a `LineMark` per day with no
usable accessibility text. Swift Charts merged the two marks per category into one element and
used the raw x key as the label. The plan 11-19 diagnostic recorded this
(`11-19-SUMMARY.md`, section "Root cause of the raw-timestamp marks"):

| State | Element per day |
| --- | --- |
| before `3a885bae` | label `816476400.0`, value `total 30` (twice the day's 15 g) |
| `.accessibilityLabel/Value` on each mark | no change, Swift Charts ignored the mark labels |
| `Plot { AreaMark; LineMark }` with label and value (shipped) | label `Mon 16. Nov`, value `1.5 std` |

The OBS-A brief was written on 2026-11-16 against the pre-fix build. Plan 11-19 kept OBS-A
"undecided" on purpose (D11-27, no claim about speech), so the item stayed open in the ledger
although its cause was removed.

## Evidence gathered 2026-12-06

A temporary UI test (`M6DiagnosticUITests`, deleted after the run, never committed) dumped the
accessibility tree of both charts for Week, Month, Year and All on the iPhone 18 Pro simulator
(iOS 27.2, Xcode MCP, dataset `multiday`, 1/1 passed).

- Area chart, every period: one element per point. The label is a date (`Monday, 30. Nov`,
  `November 2026`) and the value is formatted (`4.0 std`). The identifier is empty. The daily
  limit rule reads `Daily limit` / `2.0 std`. No label, value or identifier is numeric.
- Weekday chart, every period: one element per bar, `Mon` / `4.0 std`.
- The existing regression test
  `InsightsAccessibilityAuditUITests.test_insights_standard_markLabelMatchesSelectedDate` already
  asserts that no element exposes a raw timestamp as label or identifier (Week only).
- Audio Graph descriptors (`AlcoholAreaChart+Accessibility.swift`,
  `WeekdayBarChart+Accessibility.swift`): x is a categorical axis of formatted strings, so no
  `Date` number can be spoken there either.

## Side findings (not the M6 symptom)

1. **Future days in Month read "0.0 std".** In the current month, days after today (7 to 31 Dec in
   the dump) are focusable elements with value `0.0 std`. This sounds like alcohol-free days that
   have not happened yet.
2. **Weekday chart has an unlabelled group.** Between the `Weekday Patterns` card and the bars
   there is a container element with an empty label.
3. **Weekday text is not localised and has the wrong axis title.** The bar value and the
   Audio Graph y axis use `String(format: "%.1f")` plus the unit label (no locale decimal
   separator). The y axis title of both descriptors is `insights.chart.axis.grams` even in
   standard-drink mode, and the area-chart descriptor's y range is in grams while the marks
   speak standard drinks.
4. **Raw-key test covers Week only.** The regression test does not check Month, Year or All Time,
   and it does not check `value`.

## Proposed fix (for a quick task or a quick batch with M8, M11, M12)

M6 itself needs no code fix. Proposal:

- **A (close M6, docs + test):** extend the raw-key regression to all four periods and to
  `value`. One UI test method that loops over the period picker. Close M6/OBS-A/DL-O12 as fixed by
  `3a885bae`. Spoken-output proof stays with the M5 device session (CHK-01/02).
- **B (optional, owner choice, accessibility):** side findings 1 to 3. Item 1 is
  `.accessibilityHidden` for future slots or a "no data yet" value. Item 2 is a label or
  `.accessibilityElement(children: .contain)` on the right level. Item 3 is a shared formatter and
  a unit-aware axis title. These fit M8 (its own accessibility phase) better than M11/M12.

## Eliminated

- Audio Graph descriptor as the source: x categories are formatted strings, y uses the value
  formatter.
- Weekday chart as the source: labels are weekday names.

## Resolution

Resolved 2026-12-06 by quick task 261206-k7q (owner chose A plus B1 to B3). Commits:

- `b1f0b7da` (B1): future slots of the current period (after today, or after the current month)
  stay drawn but are hidden from VoiceOver and dropped from the Audio Graph descriptor
  (`ChartPoint.isFuture` / `spokenPoints`, owner decision).
- `101eee05` (B3): both charts and both Audio Graph descriptors speak values through
  `vm.formattedValue`; descriptor data and range are in display units; the y-axis title names the
  unit (Grams / Standard drinks / Units). `AlcoholUnit.formattedValue` is unchanged (owner option 1);
  locale-aware formatting is a separate TODO
  (`.planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md`).
- The task 3 commit (A, B2): `InsightsChartAccessibilityUITests` checks label, identifier and value
  of both charts on Week, Month, Year and All for raw keys; the weekday `Chart` is labelled
  "Average per weekday", so the card has no nameless level (the test failed before the label).

Spoken-output proof stays with the M5 device session (CHK-01/02).

