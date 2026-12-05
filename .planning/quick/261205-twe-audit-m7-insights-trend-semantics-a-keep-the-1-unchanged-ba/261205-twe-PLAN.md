---
phase: quick-261205-twe
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - drinkpulse/Features/Insights/InsightsTrend.swift
  - drinkpulse/Features/Insights/InsightsViewModel+TrendWindows.swift
  - drinkpulse/Features/Insights/InsightsViewModel.swift
  - drinkpulse/Features/Insights/Components/InsightsHeroCard.swift
  - drinkpulse/Localizable.xcstrings
  - drinkpulseTests/Features/Insights/InsightsTrendTests.swift
  - drinkpulseTests/Features/Insights/InsightsViewModelTests+Trend.swift
  - drinkpulseUITests/Features/Insights/InsightsTrendUITests.swift
  - docs/domain.md
  - docs/architecture.md
  - README.md
  - docs/DEVLOG.md
  - .claude/context/current-focus.md
  - .claude/context/open-questions.md
  - .planning/AUDIT-BACKLOG-2026-11-30.md
  - .planning/todos/completed/2026-11-22-settle-insights-trend-semantics.md
files_deleted:
  - .planning/todos/pending/2026-11-22-settle-insights-trend-semantics.md
autonomous: true
requirements:
  - QUICK-261205-twe

estimate:
  tokens: 90000
  raw_tokens: 90000
  tasks: 3
  confidence: low

must_haves:
  truths:
    - "D-01 (owner a, 2026-12-05): the unchanged band stays |change| <= 0.01, inclusive. Inside it the hero trend reads '0%' with the 'equal' symbol, so the icon and the number can no longer disagree (before: 1.0% to 0.5% rounded to '1%' next to 'equal'). Outside the band the symbol (arrow.up.right / arrow.down.right) and the text (nearest whole percent, '.rounded()', sign kept, e.g. '12%', '-3%') are exactly as before."
    - "D-02 (owner b): when the compared previous total is 0 g, whether the current total is above 0 or also 0, the trend line reads 'No drinks in previous <period>' (week, month or year, lower case, from the existing period label), with no percent and no symbol. It is a plain Text, not a Label: neither 'equal' (claims the totals match) nor an arrow (claims a direction) is true when there is nothing to compare, and a slash/minus-style symbol would signal 'unavailable' or an error (Apple HIG SF Symbols 'Design variants', Icons 'Best practices')."
    - "D-03 (owner c): for the running period (activeOffset == 0) of Week, Month and Year, the current side is the period start through today inclusive (n elapsed days) and the previous side is the first n days of the previous period, clamped to that period's length (Mar 31 vs Feb compares all 28 days of Feb; a leap Feb 29 is one of the first n days of a leap previous year, never matched by calendar date). The previous total in the parentheses is that same compared window. Completed past periods (activeOffset < 0) compare full against full. All Time shows no trend line."
    - "Hero total, area chart, guideline comparisons and every other Insights aggregate are unchanged: periodTotalGrams and activeDays keep their meaning (the hero total of the running period is still the whole period total); only the trend comparison uses the new windows."
    - "Calendar.days(in:) and everything under drinkpulse/Domain are untouched (M3, DST, is a separate audit item); DPPercent is untouched: it returns 0 for any non-positive fraction (a decrease would read '0%' with a down arrow) and carries a limit guard (101 floor) that is meaningless for a signed change, and docs/domain.md already states the trend percent is a different quantity. One new pure type, InsightsTrend, owns the band-to-(symbol, text) mapping so icon and number come from one decision."
    - "A user opening Insights with a single drink logged today sees 'No drinks in previous week', then '... month' and '... year' when switching the period picker, and no trend line on All; pinned by one UI test (InsightsTrendUITests) driven by the existing default seed (no new launch-argument hook)."
    - "Unit tests (Swift Testing) cover every branch and boundary: band exactly +1% / -1% and 0 (in), just outside (up and down), previous 0 with current above 0, both 0, a previous window that is empty while the rest of the previous period is not, partial week mid-week (locale-independent week start), month with a longer current than previous (Mar vs Feb), a shorter current than previous (Feb 15 vs Jan), year with a leap previous year (Mar 1, 2025 vs 2024: Feb 29 in, Mar 1 out) and a leap current year, past week / month / year full-versus-full, All Time, and the final display strings."
    - "BuildProject reports zero warnings, the scoped unit run and the one UI class pass on the iPhone 18 Pro simulator (never RunAllTests), no Swift file exceeds 300 lines, the living docs match, and nothing is pushed."
  artifacts:
    - path: "drinkpulse/Features/Insights/InsightsTrend.swift"
      provides: "nonisolated enum InsightsTrend (noPreviousDrinks / change(fraction:previousGrams:)) with symbolName and percentText from one band decision; struct InsightsTrendDisplay; InsightsViewModel.trend and .trendDisplay"
    - path: "drinkpulse/Features/Insights/InsightsViewModel+TrendWindows.swift"
      provides: "the compared windows (current to date vs same elapsed days of the previous period), prevPeriodTotalGrams and trendFraction on those windows"
    - path: "drinkpulseTests/Features/Insights/InsightsTrendTests.swift"
      provides: "pure band / percent / symbol tests"
    - path: "drinkpulseTests/Features/Insights/InsightsViewModelTests+Trend.swift"
      provides: "window, empty-previous, past-period, All Time and display-string tests"
    - path: "drinkpulseUITests/Features/Insights/InsightsTrendUITests.swift"
      provides: "UI test: visible trend text per period with nothing logged before"
  key_links:
    - from: "drinkpulse/Features/Insights/Components/InsightsHeroCard.swift"
      to: "drinkpulse/Features/Insights/InsightsTrend.swift"
      via: "vm.trendDisplay (text + optional symbolName), accessibilityIdentifier insights.hero.trend"
    - from: "drinkpulse/Features/Insights/InsightsTrend.swift"
      to: "drinkpulse/Features/Insights/InsightsViewModel+TrendWindows.swift"
      via: "trend reads prevPeriodTotalGrams and trendFraction"
    - from: "drinkpulse/Features/Insights/InsightsViewModel+TrendWindows.swift"
      to: "drinkpulse/Domain/Calendar+Days.swift"
      via: "cal.days(in:) unchanged, previous period days via InsightsPeriod.dateRange(offset: activeOffset - 1)"
    - from: "drinkpulse/Localizable.xcstrings"
      to: "drinkpulse/Features/Insights/InsightsTrend.swift"
      via: "key insights.hero.noPrevDrinks = 'No drinks in previous %@'"
---

<objective>
Settle the Insights hero trend semantics (audit item M7, owner decisions D-01, D-02, D-03 of 2026-12-05).

Purpose: the trend line must never contradict itself (icon vs number), never invent a "0%" when there is nothing to compare, and never compare a half-finished period with a finished one.

Output: a new pure `InsightsTrend` type plus `InsightsViewModel` projections, new compared-window logic, one new localized string, a hero card that renders the projection, unit tests for every branch, one UI test, and the living docs.

Shape: the batch contract caps this item at one plan, so TDD is applied per task (red first, then green) instead of as a dedicated TDD plan. The plan leads with a tracer (Task 1, the empty-previous path through every layer), then expands with the TDD logic task (Task 2, band plus windows), then closes docs and gates (Task 3).

Source audit (all four source types covered):
- GOAL (item description, M7): (a) Task 2, (b) Task 1, (c) Task 2, unit + one UI test Tasks 1 and 2. Covered.
- REQ: QUICK-261205-twe. Covered by all three tasks.
- RESEARCH: none for this item. Not applicable.
- CONTEXT: D-01 Task 2; D-02 Task 1 (path) and Task 2 (display tests); D-03 Task 2; All Time unchanged Tasks 1 and 2; "do not change Calendar.days(in:)" and "do not touch Domain" are guards in Task 3; DPPercent reuse question answered in must_haves (does not fit); accessibility identifier on the hero trend Task 1. Covered. Deferred ideas: none. Nothing is dropped.

assumption-delta / api-coverage / schema-gate: not applicable (no external API, no schema or @Model change, no identity-model change). Forward-compat with CloudKit and HealthKit is unaffected: no stored property, no `modifiedDate` contract and no unit-of-truth change; grams of pure alcohol stay the only primary data and the trend is derived at read time.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@AGENTS.md
@.planning/STATE.md
@.planning/todos/pending/2026-11-22-settle-insights-trend-semantics.md
@drinkpulse/Features/Insights/InsightsViewModel.swift
@drinkpulse/Features/Insights/Components/InsightsHeroCard.swift
@drinkpulse/Features/Insights/InsightsPeriod.swift
@drinkpulse/Domain/Calendar+Days.swift
@drinkpulseTests/Features/Insights/InsightsViewModelTests.swift
@drinkpulseUITests/Features/Insights/InsightsNavigationUITests.swift

Apple sources consulted while planning (Xcode MCP `DocumentationSearch`, 2026-12-05; AGENTS.md rule 5). Re-confirm before writing the DEVLOG entry; record the same list there.
- HIG "SF Symbols", section Design variants (/design/Human-Interface-Guidelines/sf-symbols#Design-variants): a slash variant shows that an item or action is unavailable; symbols communicate precise states. Rationale: any symbol on the empty-previous line would assert a state (match, direction, unavailable) that is not true.
- HIG "Icons", section Best practices (/design/Human-Interface-Guidelines/icons#Best-practices): icons relate directly to the content they represent. Rationale for text only.
- SwiftUI `Label` (/documentation/SwiftUI/Label) and `Image` "Making images accessible" (/documentation/SwiftUI/Image#Making-images-accessible): a Label supplies the title as the accessibility name; a plain `Text` is the right container when there is no icon.
- Availability: no new Apple API is introduced. `Text`, `Label`, `accessibilityIdentifier(_:)`, `Calendar.date(byAdding:to:)` and `Calendar.dateInterval(of:for:)` are already used by the project, far below the iOS 27.0 deployment target. Nothing is inferred deprecated.

Current behaviour being replaced (read the files, do not trust this summary): `InsightsHeroCard.trend` builds the symbol (`equal` when |change| <= 0.01) and the text ("%d%" of `(change * 100).rounded()`) separately, so a 1.0% to 0.5% change shows `equal` next to "1%"; `InsightsViewModel.trendFraction` returns 0 when the previous total is 0, which the card shows as "0% ... equal" for an empty previous period; `prevPeriodTotalGrams` sums the whole previous period even while the current one is half over.

Project rules that bind every task: Swift 6 strict concurrency (the module default isolation is MainActor, so pure value types are declared `nonisolated`, as `DPPercent` does); no force unwraps; user-facing text through `String(localized:)`, English only; no `print`, no logging of health data; files under 300 lines; `@Observable` view models stay stateless about persistence. Xcode MCP first: call `XcodeListWorkspaces` and pass the `workspaceIdentifier` whose path ends with `drinkpulse.xcodeproj`; before every MCP test run check the active run destination and switch it to the iPhone 18 Pro simulator (`XcodeListRunDestinations`, `XcodeSwitchRunDestination`); confirm from the xcresult that the new tests actually ran. If the executor runs inside a git worktree (`.claude/worktrees/agent-*`), Xcode MCP acts on the main checkout, so use `xcodebuild` there with `LOCAL_IOS_27_UDID` set to the iPhone 18 Pro (`xcrun simctl list devices available`); this is the AGENTS.md worktree exception, not an MCP failure. Scoped runs only: unit classes plus at most one UI class per run; never `RunAllTests`. Commits: `[quick-261205-twe] <summary>` with no AI attribution lines; nothing is pushed.
</context>

<tasks>

<task type="tracer" tdd="true">
  <name>Task 1: Tracer - "No drinks in previous week" from the model to the screen, one path, with the UI test</name>
  <files>drinkpulseUITests/Features/Insights/InsightsTrendUITests.swift, drinkpulse/Features/Insights/InsightsTrend.swift, drinkpulse/Features/Insights/Components/InsightsHeroCard.swift, drinkpulse/Localizable.xcstrings</files>
  <read_first>
    drinkpulse/Features/Insights/Components/InsightsHeroCard.swift (the private `trend` view and the `else if !vm.isAllTime` branch it sits in),
    drinkpulse/Features/Insights/InsightsViewModel.swift (`prevPeriodTotalGrams`, `trendFraction`, `isAllTime`, `period`),
    drinkpulse/Features/Insights/InsightsViewModel+Formatting.swift (`formattedValue`),
    drinkpulse/Localizable.xcstrings (the `insights.hero.vsPrev` entry is the template for a manual-extraction key; `insights.hero.total` is its alphabetical neighbour),
    drinkpulseUITests/Features/Insights/InsightsNavigationUITests.swift (launch pattern, `picker.buttons["All"]`, `waitForNonExistence`),
    drinkpulse/UITestSeed.swift (confirm that with no `-dp_uitest_dataset` the default fixture is one 500 ml 5% beer logged now, so the previous period is empty in every period)
  </read_first>
  <behavior>
    Path under test: one beer logged now, previous week / month / year empty.
    - Week (default period): the hero trend element reads exactly "No drinks in previous week", contains no "%" character.
    - Month then Year via the period picker: "No drinks in previous month", "No drinks in previous year".
    - All: the trend element does not exist.
  </behavior>
  <action>
    RED first. Create InsightsTrendUITests (XCTest, `@MainActor`, `continueAfterFailure = false`, same launch arguments as InsightsNavigationUITests: `-dp_onboarding_done YES`, `-dp_uitest YES`, and NO `-dp_uitest_dataset`, so the existing default seed applies; do not add a seeding hook). One test method, named for the behaviour, performs the sequence in the behavior block: open the Insights tab, find the element `app.descendants(matching: .any)["insights.hero.trend"]`, assert its label for Week, tap the period picker segments "Month" and "Year" (poll with a short wait helper until the label changes, as InsightsUITests does with usleep, instead of fixed sleeps), then tap "All" and assert `waitForNonExistence`. Run it through the verify command and record that it FAILS because the identifier does not exist yet (per D-02 the old screen shows "0% vs previous week" with the equal symbol).

    GREEN, thin but production quality, every layer once:
    1. Create InsightsTrend.swift containing (a) `nonisolated enum InsightsTrend: Equatable` with two cases, `noPreviousDrinks` and `change(fraction: Double, previousGrams: Double)`, plus `symbolName: String?` and `percentText: String?` (both nil for `noPreviousDrinks`; for `change` keep the CURRENT rule verbatim in this task: `equal` when abs(fraction) <= 0.01, else `arrow.up.right` / `arrow.down.right`; text is the whole-number `.rounded()` percent with a percent sign, using `Int(exactly:)` with an `Int.max` fallback so a pathological ratio cannot trap); (b) `nonisolated struct InsightsTrendDisplay: Equatable` holding `text: String` and `symbolName: String?`; (c) an `InsightsViewModel` extension with `trend: InsightsTrend?` (nil for All Time; `noPreviousDrinks` when `prevPeriodTotalGrams` is not above 0, else `change(fraction: trendFraction, previousGrams: prevPeriodTotalGrams)`, reading each property once into locals) and `trendDisplay: InsightsTrendDisplay?` (for `noPreviousDrinks`: `String(format: String(localized: "insights.hero.noPrevDrinks"), period.localizedLabel.lowercased())` with `symbolName` nil; for `change`: the existing `insights.hero.vsPrev` format with the percent text, the lower-case period label and `formattedValue(previousGrams)`, symbol from the case). Do not touch the window logic here; Task 2 replaces it.
    2. In Localizable.xcstrings add the key `insights.hero.noPrevDrinks`, extractionState "manual", en "translated", value "No drinks in previous %@", copying the structure of the `insights.hero.vsPrev` entry and inserting it in sorted position (before `insights.hero.total`). Validate that the catalog is still valid JSON (`python3 -I -c "import json,sys; json.load(open(sys.argv[1]))" drinkpulse/Localizable.xcstrings`). Use the owner's example wording verbatim (D-02); English only.
    3. In InsightsHeroCard replace the body of the private `trend` view with a `@ViewBuilder` that renders `vm.trendDisplay`: when there is a symbol, `Label(text, systemImage:)`; when there is none, a plain `Text(text)`. Keep `.font(.subheadline)` and `.foregroundStyle(Color.dpSecondaryText)` on both, and add `.accessibilityIdentifier("insights.hero.trend")` once, after the branch. Keep the existing `else if !vm.isAllTime` guard around the call so All Time still renders no trend. Keep the previews.
    4. Run the UI test class (verify command) and confirm GREEN. If the `Text` does not expose its text as the element label (identifier lands on a container), adjust the modifier order or add `accessibilityElement(children: .combine)` until `label` equals the text; do not weaken the assertion. Then add one line of a doc comment on `InsightsTrend` stating the neutral-trend rule is unchanged (the card file's header comment already says the trend is neutral, VOICE.md).
    Commit: `[quick-261205-twe] tracer: no-previous-drinks trend line end to end (D-02)`.
  </action>
  <verify>
    <automated>xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" -only-testing:drinkpulseUITests/InsightsTrendUITests   # or Xcode MCP RunSomeTests with the iPhone 18 Pro active; 1 test, takes several minutes with the build</automated>
    <automated>grep -c 'insights.hero.trend' drinkpulse/Features/Insights/Components/InsightsHeroCard.swift   # [HEAD=0 EXPECT==1]</automated>
    <automated>grep -c '"insights.hero.noPrevDrinks"' drinkpulse/Localizable.xcstrings   # [HEAD=0 EXPECT==1]</automated>
  </verify>
  <done>With one drink logged today the Insights hero shows "No drinks in previous week" (no percent, no symbol), "... month" and "... year" after switching the period, and no trend line on All; the UI test failed before the change and passes after; the catalog is valid JSON; the project builds with zero warnings; committed.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 2: Band "0%" and same-elapsed-days windows, test first</name>
  <files>drinkpulseTests/Features/Insights/InsightsTrendTests.swift, drinkpulseTests/Features/Insights/InsightsViewModelTests+Trend.swift, drinkpulse/Features/Insights/InsightsTrend.swift, drinkpulse/Features/Insights/InsightsViewModel+TrendWindows.swift, drinkpulse/Features/Insights/InsightsViewModel.swift</files>
  <read_first>
    drinkpulse/Features/Insights/InsightsViewModel.swift (lines 149-187: `effectiveDateRange`, `activeDays`, `periodTotalGrams`, `prevPeriodTotalGrams`, `trendFraction`; `isCurrentPeriod`, `gramsForNormalizedDay`),
    drinkpulse/Features/Insights/InsightsPeriod.swift (`dateRange(offset:now:calendar:)` for week, month, year),
    drinkpulse/Domain/Calendar+Days.swift (read only; do NOT edit),
    drinkpulse/Features/Insights/InsightsTrend.swift (Task 1 output),
    drinkpulseTests/Features/Insights/InsightsViewModelTests.swift (helpers `makeContainer`, `makeVM`, `event`: the VM under test uses grams mode, density 0.789, so a requested gram value lands within about 1e-9; compare totals with a tolerance),
    drinkpulseTests/Features/Insights/InsightsViewModelTests+Slots.swift and +Aggregates.swift (existing `trendFraction` tests that must keep passing unchanged),
    drinkpulseTests/DesignSystem/DPPercentTests.swift (isolation and parameterized-test style),
    drinkpulse/DesignSystem/DPPercent.swift (read only: confirm it is not reused, see must_haves)
  </read_first>
  <behavior>
    Pure InsightsTrend (InsightsTrendTests, nonisolated; parameterized where the table is simple):
    - change(fraction: 0.01, ...) and (-0.01, ...) and (0, ...): symbolName "equal", percentText "0%" (inclusive band edges).
    - change(fraction: 0.0101): arrow.up.right, "1%"; change(fraction: -0.011): arrow.down.right, "-1%" (just outside).
    - change(fraction: 0.12): arrow.up.right, "12%"; 0.125: "13%" (existing `.rounded()` behaviour pinned, ties away from zero); -0.03: arrow.down.right, "-3%"; 2.0: "200%".
    - change(fraction: 1e300, ...) does not trap and yields a text ending in "%".
    - noPreviousDrinks: symbolName nil, percentText nil.
    Windows and trend (InsightsViewModelTests+Trend, `@MainActor` extension of the existing suite, in-memory container, events built through a local day-based helper that logs at noon of a given calendar day; never hard-code a weekday or a first-weekday: derive the week start from `Calendar.current.dateInterval(of: .weekOfYear, for: now)`):
    - Partial week, now = a Wednesday: windows.current.count == n (week start through today), windows.previous.count == n and starts at week start minus 7 days; an event on previous-week day index n-1 counts, on index n and on the previous week's last day does not; an event today counts in the current side; an event on a day after today in the current week is excluded from the compared current total but still in periodTotalGrams; trend is `.change` with the expected fraction and previousGrams.
    - Month, longer current than previous: now = Mar 31, 2026: current 31 days, previous 28 (all of Feb, clamped); Feb 1 and Feb 28 events count, a Jan 31 event does not.
    - Month, shorter current than previous: now = Feb 15, 2026: current 15, previous 15 (Jan 1-15); Jan 15 counts, Jan 16 does not.
    - Year, leap previous year: now = Mar 1, 2025: current 60, previous 60 = 2024-01-01...2024-02-29; an event on 2024-02-29 counts, on 2024-03-01 does not (a same-calendar-date implementation would wrongly include it).
    - Year, leap current year: now = Mar 1, 2028: current 61, previous 61 = 2027-01-01...2027-03-02.
    - Empty previous: previous 0 with current above 0 gives `.noPreviousDrinks`; no events at all gives `.noPreviousDrinks`; previous window empty while the rest of the previous period has drinks (partial week, drink only on the previous week's last day) gives `.noPreviousDrinks`.
    - Past periods are full-versus-full: week offset -1 gives 7 and 7 days; month offset -1 from Mar 15, 2026 gives current 28 (Feb) and previous 31 (Jan); year offset -1 from Jun 15, 2026 gives current 365 and previous 366 (2024, leap). Reach the offset with `navigatePrev()` after logging an older event so `minAllowedOffset` allows it.
    - All Time: `trend == nil`, windows empty, `prevPeriodTotalGrams == 0`, `trendFraction == 0`.
    - trendDisplay strings: Week, Month, Year for `.noPreviousDrinks` read "No drinks in previous week" / "month" / "year" with `symbolName` nil; for a flat change the text equals "0% vs previous week (" + vm.formattedValue(previous) + ")" and the symbol is "equal"; an up change carries "arrow.up.right".
    - Regression: the existing `trendFraction_isExactRatio`, `trendFraction_zeroWhenNoPrevData` and `test_emptyRange_hasZeroTotalAndNoTrend` pass unchanged.
  </behavior>
  <action>
    RED. Write InsightsTrendTests and InsightsViewModelTests+Trend from the behavior block, then run them (verify command) and record which fail for the right reason: the band text expectation "0%" for a 1.0%-inside change fails against Task 1's rounded text, and the window and leap expectations fail against the full-previous-period sum. If the trend extension file exceeds about 250 lines, split it into +TrendWindows and +TrendDisplay files (both under tests, one concept each; the 300-line ceiling is hard).

    GREEN.
    1. Band (D-01): in InsightsTrend derive both `symbolName` and `percentText` from one private classification of `change`: inside the band (`abs(fraction) <= 0.01`, written once as a static constant `unchangedBand = 0.01`) the symbol is `equal` and the text is exactly "0%"; outside, up and down arrows and the unchanged `.rounded()` text with its sign. Keep `Int(exactly:)` with the `Int.max` fallback. Do not call DPPercent (see must_haves).
    2. Windows (D-03): create InsightsViewModel+TrendWindows.swift. Move `prevPeriodTotalGrams` and `trendFraction` out of InsightsViewModel.swift into it (delete the two members and nothing else from the original file, leaving no orphan MARK) and redefine them on a new internal value `InsightsTrendWindows` (two `[Date]` arrays, `current` and `previous`) exposed as an internal property `trendWindows` so tests can assert lengths. All Time returns empty windows. Otherwise: let today = `cal.startOfDay(for: now)`; current = `activeDays.filter { $0 <= today }` (activeDays already ends at now for Year; for Week and Month the filter drops the future days; a completed past period keeps every day); previous days = `cal.days(in: period.dateRange(offset: activeOffset - 1, now: now, calendar: cal))` (existing helper, unchanged); previous = the first `current.count` of them when `isCurrentPeriod` (the prefix clamps to the previous period's length by itself), the whole list when the period is completed. Sum each side with `gramsForNormalizedDay`. `prevPeriodTotalGrams` is the previous-side sum (doc comment: the compared window, not necessarily the whole previous period); `trendFraction` is (current-side sum - previous-side sum) / previous-side sum, 0 when the previous-side sum is not above 0 (contract unchanged, `trend` is what tells the empty case apart). Do not change `periodTotalGrams`, `activeDays`, `effectiveDateRange`, `Calendar.days(in:)` or anything in Domain. Mark the new value type `nonisolated` if it is used from nonisolated contexts; otherwise follow the module default.
    3. `InsightsViewModel.trend` and `trendDisplay` from Task 1 need no change except that they now read the new windows through `prevPeriodTotalGrams` and `trendFraction`.
    4. Run the scoped unit tests until green. Then run the existing `ScreenComputePerformanceTests` compile path by building the test target (it still calls `trendFraction` and `prevPeriodTotalGrams`; no edit expected).
    REFACTOR if needed (names, doc comments, no behaviour change), re-run, then commit: `[quick-261205-twe] trend: 0% inside the band, same elapsed days for the running period (D-01, D-03)`.
  </action>
  <verify>
    <automated>xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" -only-testing:drinkpulseTests/InsightsTrendTests -only-testing:drinkpulseTests/InsightsViewModelTests   # or Xcode MCP RunSomeTests (use GetTestList to confirm the identifiers); unit only, no UI class</automated>
    <automated>wc -l drinkpulse/Features/Insights/InsightsViewModel.swift drinkpulse/Features/Insights/InsightsTrend.swift drinkpulse/Features/Insights/InsightsViewModel+TrendWindows.swift drinkpulseTests/Features/Insights/InsightsViewModelTests+Trend.swift drinkpulseTests/Features/Insights/InsightsTrendTests.swift   # every file under 300</automated>
    <automated>git diff --quiet 2301c5f9 -- drinkpulse/Domain drinkpulse/DesignSystem/DPPercent.swift; echo $?   # [HEAD=0 EXPECT==0 GUARD MUTATION: append a blank line to drinkpulse/Domain/Calendar+Days.swift, it prints 1] invariant guard (0 = no diff)</automated>
  </verify>
  <done>Inside the +-1% band the text is "0%" with the equal symbol and outside it is unchanged; the running Week, Month and Year compare the same number of elapsed days (Feb clamps, leap Feb 29 handled by day count), completed periods compare full against full, All Time has no trend; every behavior bullet is a passing test that also appears in the test log; the three pre-existing trendFraction tests pass unchanged; Domain and DPPercent are untouched; committed.</done>
</task>

<task type="auto">
  <name>Task 3: Living docs, todo and audit closure, final gates</name>
  <files>docs/domain.md, docs/architecture.md, README.md, docs/DEVLOG.md, .claude/context/current-focus.md, .claude/context/open-questions.md, .planning/AUDIT-BACKLOG-2026-11-30.md, .planning/todos/completed/2026-11-22-settle-insights-trend-semantics.md</files>
  <read_first>
    docs/domain.md (percent display rule section, around line 75-95, and the sentence about the Insights hero trend),
    docs/architecture.md (Insights bullet in the "Today and Insights" section, around line 112-119),
    README.md (the Insights feature line, around line 35),
    docs/DEVLOG.md (tail, to copy the entry style; append only),
    .claude/context/current-focus.md and .claude/context/open-questions.md,
    .planning/AUDIT-BACKLOG-2026-11-30.md (the M7 rows at lines 50, 95 and 126; the S11 row at line 35 shows how a finished item is marked: bold "Done <date> (quick <id>)" plus "Was: ..."),
    .planning/todos/pending/2026-11-22-settle-insights-trend-semantics.md
  </read_first>
  <action>
    Update, in this task and in English only (AGENTS.md: the docs are part of the change):
    1. docs/domain.md: add a short subsection "Insights period trend" right after the percent display rule and before the BAC section. State D-03 (compared windows, clamping, leap rule, completed periods full against full, All Time none), D-01 (band, "0%" with the equal symbol, outside unchanged, neutral colour), D-02 (empty compared previous total reads "No drinks in previous <period>", no percent, no symbol), and that the trend percent is not routed through DPPercent and why. Keep the existing sentence that the trend is a different quantity from the limit percent consistent with this.
    2. docs/architecture.md: in the Insights bullet name `InsightsTrend` (what the hero trend line says) and `InsightsViewModel+TrendWindows` (which days are compared). README.md: adjust the Insights feature line so it still reads true ("... trend vs the previous period, over the same elapsed days while the period is running").
    3. docs/DEVLOG.md: append one entry (date and time of the work, never edit older entries): what changed and why; the owner decisions D-01 to D-03; the Apple sources listed in the context block (re-run `DocumentationSearch` if anything there needs confirming) with availability and rationale; rejected alternatives (reuse DPPercent: returns 0 for decreases and has the limit guard; an `equal` or `minus` symbol on the empty-previous line; comparing by calendar date, which breaks on Feb 29; removing `trendFraction`; a new launch-argument seeding hook for the UI test); verification actually run (build warnings count, the scoped unit classes and the single UI class with counts and the confirmation that the new tests appear in the log); the full-suite proposal, stated as a proposal only (an Insights-only change touching about three test classes and no shared Domain code, so not recommended now; natural checkpoint is the owner's M4 run after the batch), the owner decides and the agent starts no full run; open points (next bullet).
    4. .claude/context/open-questions.md: add, as unresolved, that the empty-previous copy "No drinks in previous week" (owner's wording, kept verbatim) can read as false in a running period when only the compared first days of the previous period are empty, and the same imprecision of "vs previous week (<total>)" showing the compared window total; propose an alternative for the owner to pick (for example "No drinks in the same days of the previous week" while the period is running). Do not implement it. Update `.claude/context/current-focus.md`: M7 done in the audit batch, what comes next (M9 handled by its own item, then group 3 and the owner actions listed there).
    5. .planning/AUDIT-BACKLOG-2026-11-30.md: mark M7 done in the table (same style as S11, "Done 2026-12-05 (quick 261205-twe)" plus the three decisions in one sentence, keep "Was: ..."), and make the two other M7 mentions (the group-2 bullet and the order table) read as done instead of "blocked on owner decisions". Do not touch the M9 text (a separate item).
    6. Move `.planning/todos/pending/2026-11-22-settle-insights-trend-semantics.md` to `.planning/todos/completed/` with `git mv`, adding a short resolution note at the end (decisions D-01 to D-03, the commit ids once known, and the open copy question).
    7. Final gates, nothing skipped: BuildProject through Xcode MCP (or `xcodebuild build` in a worktree) with zero warnings in app-owned files (the four `appintentsmetadataprocessor` tool notes are accepted non-warnings, D11-34); run the file-size find command from AGENTS.md; rerun the scoped unit classes from Task 2 and the one UI class from Task 1 once more on the final tree (sequentially, one UI class); confirm no `print(` and no `Logger` call was added and no `UITestSeed` file changed. Do not run the full suite and do not start any push. Commit: `[quick-261205-twe] docs: Insights trend semantics, audit M7 closed`.
  </action>
  <verify>
    <automated>find drinkpulse drinkpulseTests drinkpulseUITests -name "*.swift" -not -path "*/Preview Content/*" | xargs wc -l | awk '$1 > 300 && $2 != "total" {print}' | wc -l   # [HEAD=0 EXPECT==0 GUARD MUTATION: pad any Swift file past 300 lines, it prints 1 or more] invariant guard</automated>
    <automated>git diff --quiet 2301c5f9 -- drinkpulse/UITestSeed.swift drinkpulse/UITestSeed+Fixtures.swift drinkpulse/Domain drinkpulse/DesignSystem/DPPercent.swift; echo $?   # [HEAD=0 EXPECT==0 GUARD MUTATION: add a dataset branch to drinkpulse/UITestSeed.swift, it prints 1] invariant guard (0 = no diff)</automated>
    <automated>grep -c "Insights period trend" docs/domain.md   # [HEAD=0 EXPECT==1]</automated>
    <automated>ls .planning/todos/completed/2026-11-22-settle-insights-trend-semantics.md .planning/todos/pending/2026-11-22-settle-insights-trend-semantics.md 2>/dev/null | grep -c completed/   # [HEAD=0 EXPECT==1] the todo exists under completed/ (and no longer under pending/)</automated>
    <automated>xcodebuild build -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" 2>&1 | grep -E "warning:" | grep -v appintentsmetadataprocessor | wc -l   # EXPECT=0 (or BuildProject + GetBuildLog at warning severity through Xcode MCP)</automated>
  </verify>
  <done>The docs describe the new trend semantics and nothing contradicts them; M7 is closed in the audit backlog and the todo is in completed/; the DEVLOG entry records sources, decisions, rejected alternatives, the evidence of the runs and the full-suite proposal; the open copy question is in open-questions.md; zero warnings, no file over 300 lines, scoped runs green; committed locally, nothing pushed.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| in-app data to screen | Derived consumption totals (health data) are rendered as text; no data leaves the device and no input crosses a trust boundary in this change |
| launch arguments to app (Debug only) | Existing UI-test seeding hooks; this item adds none and reuses the default seed |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-twe-01 | Denial of Service | `InsightsTrend.percentText` integer conversion of a pathological ratio (infinite or enormous) | low | mitigate | `Int(exactly:)` with an `Int.max` fallback instead of `Int(_:)`; the previous total must be above 0 before any division; a unit test feeds `fraction: 1e300` and asserts no trap (Task 2) |
| T-twe-02 | Information Disclosure | new accessibility identifier `insights.hero.trend` and the trend text | low | accept | Static identifier string, and the text shows totals the same card already shows; nothing is logged, exported or sent |
| T-twe-03 | Information Disclosure | logging of health data through new code | low | mitigate | No `print`, no `Logger` call added; Task 3 verifies by review of the diff; the privacy-first rule (no PII in logs) stays |
| T-twe-04 | Elevation of Privilege / Tampering | test-only seeding hook reachable in production | low | accept | No new hook; the UI test uses the existing default seed, gated on `-dp_uitest` and compiled out of Release (`#if DEBUG`); Task 3 asserts `UITestSeed` files are unchanged |
| T-twe-05 | Tampering | silent calculation drift in the trend windows (wrong day count, leap day) | medium | mitigate | Window rule implemented by elapsed-day count, never by calendar date; every boundary (week mid-week, Mar vs Feb, Feb vs Jan, leap previous and current year, past periods, All Time) is a named unit test; the owner hand-verifies the calculation per AGENTS.md before relying on it |
| T-twe-SC | Tampering | npm/pip/cargo installs | high | accept | No package-manager installs and no third-party SDK are added; nothing to audit, no `[ASSUMED]` or `[SUS]` package exists |
</threat_model>

<verification>
- Task 1 UI test passes (and failed before the change); Task 2 scoped unit classes pass with the new tests visible in the log; existing trend tests pass unchanged.
- Zero build warnings; no Swift file over 300 lines; `Calendar+Days.swift`, `drinkpulse/Domain`, `DPPercent.swift` and the UI-test seeding files unchanged.
- Hero total, chart and guideline comparison values unchanged for the same data (`periodTotalGrams`, `activeDays` untouched).
- Living docs, DEVLOG, current-focus, open-questions, audit backlog and the todo move are consistent with the code.
- Full suite not run by the agent; proposal recorded for the owner. Nothing pushed.
</verification>

<success_criteria>
- Inside +-1% the hero reads "0%" with the equal icon; outside it is unchanged (D-01).
- An empty compared previous total reads "No drinks in previous <period>" with no percent and no symbol, for week, month and year; All Time shows no trend (D-02).
- The running week, month and year compare the same number of elapsed days with the previous period (clamped, leap-safe), and the parenthesised total is that window; completed periods compare full against full (D-03).
- Unit tests for every branch and boundary plus one UI test, all green on the iPhone 18 Pro simulator; docs and audit backlog updated; M7 closed.
</success_criteria>

<output>
Create `.planning/quick/261205-twe-audit-m7-insights-trend-semantics-a-keep-the-1-unchanged-ba/261205-twe-SUMMARY.md` when done
</output>
