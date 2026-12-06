---
phase: quick-261206-jaa
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - drinkpulse/Domain/Calendar+Days.swift
  - drinkpulse/Domain/AlcoholFreeDayRule.swift
  - drinkpulse/Features/Insights/InsightsViewModel+Charts.swift
  - drinkpulseTests/Domain/CalendarDaysTests.swift
  - drinkpulseTests/Features/Insights/InsightsViewModelTests+MonthlyBuckets.swift
  - drinkpulseTests/Features/Dashboard/DashboardViewModelTests+AlcoholFree.swift
  - docs/domain.md
  - docs/DEVLOG.md
  - .claude/context/current-focus.md
  - .claude/context/open-questions.md
  - .planning/AUDIT-BACKLOG-2026-11-30.md
autonomous: true
requirements:
  - QUICK-261206-jaa

estimate:
  tokens: 60000
  raw_tokens: 60000
  tasks: 3
  confidence: low

must_haves:
  truths:
    - "D-01 (owner-approved calculation change, 2026-12-06, Fix A): Calendar.days(in:) returns one start-of-day per calendar day, both ends inclusive, even where DST skips midnight. Each step is normalised to the start of day after adding one day. Every element satisfies startOfDay(for: element) == element."
    - "D-01 hand-verified expectations (owner ran Foundation on macOS 27.2): America/Santiago 2026-09-04 00:00 ... 2026-09-08 12:00 returns 5 days: Sep 4 00:00, Sep 5 00:00, Sep 6 01:00 (first moment of that day, DST jumps 00:00 to 01:00), Sep 7 00:00, Sep 8 00:00. Before the fix it returned Sep 4 00:00, Sep 5 00:00, Sep 6 01:00, Sep 7 01:00 (not a start of day) and dropped Sep 8. Santiago 2026-04-03 ... 2026-04-07 (fall back) returns 5 days all at 00:00, unchanged. America/Havana 2026-03-06 ... 2026-03-10 returns 5 days with Mar 8 at 01:00. Europe/Warsaw 2026-03-28 ... 03-30 and 2026-10-24 ... 10-26 return 3 days, unchanged."
    - "D-02 (owner-approved, Fix B): Insights monthlyBuckets (Year and All Time chart) iterates cal.days(in: range) instead of its own day loop, so one rule governs day iteration. Result is identical for time zones with no DST-at-midnight: the set of days is the same (start of the lower-bound day through the upper-bound day, inclusive)."
    - "Insights per-day lookups keyed by an element of days(in:) (gramsForNormalizedDay in periodTotalGrams and the sober / heavy day counts) no longer miss days in a DST-at-midnight zone. The Dashboard 'Alcohol-Free This Month' path already normalises each element inside AlcoholFreeDayRule.alcoholFreeDates, and before the fix only the last element (today, never counted as alcohol-free) was dropped, so its result does not change; it gets a Santiago guard test that is green before and after, not a RED test."
    - "D-03 (TDD): the new Santiago and Havana CalendarDaysTests fail before Fix A and pass after. The monthlyBuckets guard tests and the Dashboard guard are characterisation tests: green before and after, they pin the refactor. InsightsViewModel.cal is Calendar.current (computed, not injectable), so no Santiago test exists at the Insights VM level; the days(in:) tests carry the DST proof, and the Insights guards run in the simulator's time zone."
    - "D-04 (living docs, same task): the stale pointer comment in AlcoholFreeDayRule.swift is rewritten, docs/domain.md states the day-list rule, the open-questions entry is removed, M3 is marked done in the audit backlog (M table, Outside the groups, Remaining after 2026-12-05), DEVLOG gets an appended entry, current-focus 'Next' item 3 notes M3 done. All English."
    - "BuildProject has 0 warnings, the scoped Xcode MCP runs pass on the iPhone 18 Pro simulator (CalendarDaysTests, InsightsPeriodTests, InsightsViewModelTests, InsightsTrendTests, DashboardViewModelTests, AlcoholFreeDayRuleTests), RunAllTests is never started (a full-suite run is only proposed to the owner, recommended because Domain/ is shared), no Swift file exceeds 300 lines, nothing is pushed, no AI attribution in commit messages."
  artifacts:
    - path: "drinkpulse/Domain/Calendar+Days.swift"
      provides: "days(in:) with each loop step normalised to the start of day"
    - path: "drinkpulseTests/Domain/CalendarDaysTests.swift"
      provides: "Santiago spring-forward (5 days, every element a start of day, last element is the upper-bound day), Santiago fall-back, Havana tests"
    - path: "drinkpulse/Features/Insights/InsightsViewModel+Charts.swift"
      provides: "monthlyBuckets built from cal.days(in:)"
    - path: "drinkpulseTests/Features/Insights/InsightsViewModelTests+MonthlyBuckets.swift"
      provides: "Year and All Time bucket guard tests (first and last day of the range counted in the right month)"
  key_links:
    - from: "drinkpulse/Features/Insights/InsightsViewModel+Charts.swift"
      to: "drinkpulse/Domain/Calendar+Days.swift"
      via: "cal.days(in: range) in monthlyBuckets, same call as activeDays"
    - from: "drinkpulse/Features/Dashboard/DashboardViewModel.swift"
      to: "drinkpulse/Domain/Calendar+Days.swift"
      via: "calendar.days(in: monthStart...now) in soberDaysThisMonthDates (unchanged call site)"
---

<objective>
M3 (audit backlog): fix DST-at-midnight in `Calendar.days(in:)`. In zones where DST skips midnight (America/Santiago, America/Havana) every step after the change lands on 01:00, so per-day lookups keyed by start of day miss days and the last day of a range is dropped. Owner approved the exact change on 2026-12-06 after a proposal and a Foundation run on macOS 27.2: Fix A normalises each step to the start of day in `Calendar.days(in:)` (D-01). Fix B makes Insights `monthlyBuckets(in:)` iterate `cal.days(in: range)` so one rule governs (D-02). Do not revisit the decision.

Purpose: Insights totals, charts, sober and heavy day counts stay correct for users in those zones; one day-iteration rule instead of two.
Output: a one-line Domain fix, a shorter `monthlyBuckets`, new tests, a corrected code comment, updated living docs.

Apple source (AGENTS.md policy, Xcode MCP DocumentationSearch, Foundation, Calendar, "Scanning Dates"): `startOfDay(for:)` "Returns the first moment of a given Date". No Apple API is added or replaced, only the existing `startOfDay(for:)` is used per step. Availability: Foundation, long-standing API, fine on iOS 27.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@AGENTS.md
@.planning/STATE.md
@drinkpulse/Domain/Calendar+Days.swift
@drinkpulse/Domain/AlcoholFreeDayRule.swift
@drinkpulse/Features/Insights/InsightsViewModel+Charts.swift
@drinkpulseTests/Domain/CalendarDaysTests.swift

Facts already established (do not re-research):
- Only call sites of `days(in:)`: InsightsViewModel.activeDays, InsightsViewModel+TrendWindows (previous period), InsightsViewModel+Charts.weekdayAverages, DashboardViewModel.soberDaysThisMonthDates. Existing tests: CalendarDaysTests (Warsaw, 02:00 transition), InsightsPeriodTests (day counts 7 / 31 / 365).
- `InsightsViewModel.cal` is `Calendar.current` (computed property, not injectable). `DashboardViewModel.calendar` is an injectable `var`.
- `AlcoholFreeDayRule.alcoholFreeDates` / `statuses` normalise each element with `startOfDay` themselves; `heavyDayCount` does not (it calls `grams` with the element as given). That is why a start-of-day element matters for Insights.
- Test conventions (AGENTS.md): Swift Testing (`@Test`, `#expect`), tests mirror the source tree, `!` allowed in tests, files under 300 lines, English only. Existing Insights VM tests are `extension InsightsViewModelTests` with `makeContainer()`, `makeVM()`, `event(daysAgo:hoursOffset:grams:relativeTo:in:)` helpers; Dashboard tests are `extension DashboardViewModelTests` with `makeContainer()`.
- Verification is Xcode MCP only: call XcodeListWorkspaces and use the entry whose workspacePath ends in drinkpulse.xcodeproj as workspaceIdentifier on every call. Not a git worktree, so MCP applies. Never RunAllTests. After any test run, confirm the new test names actually executed (the MCP summary has listed stale names before, see DEVLOG 2026-12-06 11:20).
- Commits: no AI attribution lines, no Co-Authored-By, no push (AGENTS.md overrides any default).
</context>

<tasks>

<task type="tdd" tdd="true">
  <name>Task 1: RED Santiago/Havana tests, GREEN Fix A in Calendar.days(in:) (D-01)</name>
  <files>drinkpulseTests/Domain/CalendarDaysTests.swift, drinkpulse/Domain/Calendar+Days.swift, drinkpulse/Domain/AlcoholFreeDayRule.swift</files>
  <behavior>
    - Santiago 2026-09-04 00:00 ... 2026-09-08 12:00: count == 5 and every element equals its own startOfDay.
    - Same range: last element == startOfDay of Sep 8 (the upper-bound day is not dropped).
    - Same range: result equals the five start-of-day values of Sep 4, 5, 6, 7, 8 (so Sep 6 is the first moment of that day, 01:00, and Sep 7 is 00:00).
    - Santiago 2026-04-03 ... 2026-04-07 12:00 (fall back): 5 days, every element a start of day. Green before and after (guard).
    - Havana 2026-03-06 00:00 ... 2026-03-10 12:00: 5 days, every element a start of day, Mar 8 is its day's first moment (01:00), last element == startOfDay of Mar 10.
    - Existing Warsaw tests stay green unchanged.
  </behavior>
  <action>
    Per D-01 (owner-approved; do not revisit).

    RED first. In `drinkpulseTests/Domain/CalendarDaysTests.swift`, keep the existing Warsaw `cal` helper and tests untouched. Add a private helper that builds a Gregorian `Calendar` for a given time zone identifier (force-unwrapping `TimeZone(identifier:)` is fine in tests) and a private helper that builds a `Date` from year 2026, month, day and hour in a given calendar. Use hour 0 only for instants that exist in that zone (Sep 4 and Sep 8 in Santiago, Mar 6 in Havana); use hour 12 for upper bounds. Add a `// MARK: - DST at midnight` section with the five tests from the behavior list, named by behavior (for example `days_santiagoSpringForwardAtMidnight_returnsFiveStartsOfDay`, `..._includesLastDay`, `..._matchesStartOfDayOfEachDate`, `days_santiagoFallBack_keepsFiveStartsOfDay`, `days_havanaSpringForwardAtMidnight_returnsFiveStartsOfDay`). Build the expected values with `startOfDay(for:)` on a noon instant of each day, never by adding a day. Keep the file well under 300 lines.

    Run the scoped tests (Xcode MCP RunSomeTests, target drinkpulseTests, identifier CalendarDaysTests; confirm the identifier with GetTestList first). Expected: the Santiago spring-forward tests and the Havana test FAIL, the fall-back guard and the three Warsaw tests pass. If a Santiago or Havana test passes before the fix, the test is wrong: fix the test, not the code. Record the red result for the SUMMARY.

    GREEN. In `drinkpulse/Domain/Calendar+Days.swift`, in the loop of `days(in:)`, assign the start of day of `next` to `current` instead of `next` itself, and add one short comment saying why (where DST skips midnight, adding a day lands on 01:00, which is not a start of day). Change nothing else in the function: the lower bound is already normalised, `end` is already `startOfDay(for: range.upperBound)`, the `guard let next` stays. Re-run CalendarDaysTests: all pass.

    Comment fix in `drinkpulse/Domain/AlcoholFreeDayRule.swift`, doc comment of `heavyDayCount` (about lines 30-33): keep the sentence that `grams` is called with each element exactly as given and that callers must pass dates keyed the same way as their grams lookup; replace the sentence that points at the DST entry in open-questions (plan 0051, D0051-5) with a statement that `Calendar.days(in:)` returns normalised start-of-day dates, including where DST skips midnight (the day then starts at 01:00), so its output can be used directly as lookup keys. English, no new references to a plan or question entry.

    Do not commit yet: Tasks 1 and 2 go into one code+tests commit at the end of Task 2.
  </action>
  <verify>
    <automated>Xcode MCP RunSomeTests (workspaceIdentifier from XcodeListWorkspaces), tests: drinkpulseTests / CalendarDaysTests. Run once after writing only the tests (expect the Santiago spring-forward and Havana tests RED), once after Fix A (expect all green). Confirm the new test names appear in the result.</automated>
    <automated>grep -c 'current = startOfDay(for: next)' drinkpulse/Domain/Calendar+Days.swift   # [HEAD=0 EXPECT==1]</automated>
    <automated>grep -c 'open question' drinkpulse/Domain/AlcoholFreeDayRule.swift   # [HEAD=1 EXPECT==0]</automated>
  </verify>
  <done>CalendarDaysTests shows the new DST tests red before Fix A and every test green after. `days(in:)` returns start-of-day elements for the Santiago, Havana and Warsaw cases of D-01. The AlcoholFreeDayRule comment states the new guarantee and no longer points at the DST entry in the questions file.</done>
</task>

<task type="tdd" tdd="true">
  <name>Task 2: Fix B monthlyBuckets uses days(in:), guard tests, scoped run, code+tests commit (D-02)</name>
  <files>drinkpulse/Features/Insights/InsightsViewModel+Charts.swift, drinkpulseTests/Features/Insights/InsightsViewModelTests+MonthlyBuckets.swift, drinkpulseTests/Features/Dashboard/DashboardViewModelTests+AlcoholFree.swift</files>
  <behavior>
    Insights guards (simulator time zone, `Calendar.current`; characterisation, green before and after Fix B):
    - Year, previous year via navigatePrev, now 2026-06-15 noon: events on 2025-01-01 (10 g), 2025-01-31 (5 g) and 2025-12-31 (20 g), all at noon. seriesData has 12 points; point 0 date is the start of January 2025 with 15 g; point 11 date is the start of December 2025 with 20 g (last day of the range counted); the sum of all points is 35 g.
    - All Time: events on 2025-01-31 noon (10 g) and 2025-03-01 noon (20 g), now = 2025-03-01 noon (the last event day): three monthly points (Jan, Feb, Mar) with grams [10, 0, 20]; the upper-bound day is included.
    Dashboard guard (green before and after, see the truth about why):
    - Santiago calendar injected into `DashboardViewModel.calendar`, now 2026-09-09 12:00 Santiago, drinks (non-zero grams) at 2026-09-04 12:00 and 2026-09-07 12:00 Santiago: `soberDaysThisMonthDates` equals the start-of-day values of Sep 5, Sep 6 and Sep 8 (Sep 6 is 01:00) and `soberDaysThisMonth == 3`. Sep 7 (drinking) and Sep 9 (today) are not counted.
  </behavior>
  <action>
    Per D-02 (owner-approved; do not revisit) and D-03.

    Guards first, so the refactor is bracketed by green runs.
    1. Create `drinkpulseTests/Features/Insights/InsightsViewModelTests+MonthlyBuckets.swift` as `@MainActor extension InsightsViewModelTests` (same header imports as `InsightsViewModelTests+Slots.swift`). Build events directly with `ConsumptionEvent(consumptionDate:volumeMl:abv:category:icon:)`, abv derived as grams / (500 * 0.789) like the existing `event(...)` helper, inserted into `makeContainer().mainContext`, dates from `Calendar.current.date(from:)` at hour 12. Use `makeVM()` (grams mode, WHO). Assert grams with a small tolerance (for example `abs(a - b) < 0.0001`), not `==`. Write the two Insights tests from the behavior list, named by behavior (for example `seriesData_year_bucketsCountFirstAndLastDayOfRange`, `seriesData_allTime_includesUpperBoundDay`). Add a one-line doc comment saying these pin `monthlyBuckets` across the refactor onto `Calendar.days(in:)`, and that the VM calendar is `Calendar.current` so DST-at-midnight is covered in `CalendarDaysTests`, not here.
    2. In `drinkpulseTests/Features/Dashboard/DashboardViewModelTests+AlcoholFree.swift` add the Santiago guard (about 20 lines). Construct events directly (the shared `event(...)` helper uses `Calendar.current`), insert them into `makeContainer().mainContext`, set `vm.calendar` to a Santiago Gregorian calendar and `vm.now` to the Sep 9 instant. Compare against `santiago.startOfDay(for:)` of noon instants of Sep 5, 6, 8. The file stays far below 300 lines.
    3. Run the scoped guards now (Xcode MCP RunSomeTests: drinkpulseTests / InsightsViewModelTests and DashboardViewModelTests). They must be GREEN before touching production code; if a guard is red, the expectation is wrong, fix the test.

    Fix B. In `drinkpulse/Features/Insights/InsightsViewModel+Charts.swift`, in `monthlyBuckets(in:)`, replace the hand-rolled day-stepping loop (the `var current`, the `while` and the `guard let next`) with a `for day in cal.days(in: range)` loop that does `buckets[ms, default: 0] += gramsForDay(day)` after resolving the month start with `cal.dateInterval(of: .month, for: day)?.start`, exactly as the body does today. Keep `gramsForDay` (it normalises by itself, harmless on already-normalised days). The sorting and `ChartPoint(slot:date:grams:)` mapping below the loop stay unchanged. Do not touch `weekdayAverages` or anything else in the file.

    Gates, then commit:
    - BuildProject (Xcode MCP, workspaceIdentifier from XcodeListWorkspaces): 0 warnings (GetBuildLog severity warning to confirm).
    - Check the active run destination with XcodeListRunDestinations; it must be the iPhone 18 Pro simulator, else XcodeSwitchRunDestination first. Never the physical iPhone.
    - Scoped RunSomeTests on drinkpulseTests: CalendarDaysTests, InsightsPeriodTests, InsightsViewModelTests, InsightsTrendTests, DashboardViewModelTests, AlcoholFreeDayRuleTests (confirm identifiers via GetTestList). All pass; the two Insights guards and the Dashboard guard appear in the executed list. No UI test class is run (no UI change, nothing user-facing is edited), and RunAllTests is never started.
    - Run the file-size check from AGENTS.md; the output must be empty apart from the `total` line.
    - Commit once, staging only the six code and test files by explicit path (never `git add -A`; not the docs): message `[quick-261206-jaa] fix: Calendar.days(in:) normalizes each step to start of day (M3)`. No attribution lines. Do not push.
  </action>
  <verify>
    <automated>Xcode MCP BuildProject, then GetBuildLog severity=warning returns no warnings.</automated>
    <automated>Xcode MCP RunSomeTests on drinkpulseTests: CalendarDaysTests, InsightsPeriodTests, InsightsViewModelTests, InsightsTrendTests, DashboardViewModelTests, AlcoholFreeDayRuleTests; all pass, new test names present in the executed list, active destination is the iPhone 18 Pro simulator.</automated>
    <automated>grep -c 'date(byAdding' drinkpulse/Features/Insights/InsightsViewModel+Charts.swift   # [HEAD=1 EXPECT==0]</automated>
    <automated>grep -c 'cal.days(in: range)' drinkpulse/Features/Insights/InsightsViewModel+Charts.swift   # [HEAD=0 EXPECT==1]</automated>
    <automated>find drinkpulse drinkpulseTests drinkpulseUITests -name "*.swift" -not -path "*/Preview Content/*" | xargs wc -l | awk '$2 != "total" { if ($1 > 300) print }'   # [HEAD=empty EXPECT=empty]; the AGENTS.md command also prints wc's total line, filtered here</automated>
  </verify>
  <done>`monthlyBuckets` iterates `cal.days(in:)`; the Insights and Dashboard guards are green before and after the refactor; the six scoped classes pass with 0 build warnings on the iPhone 18 Pro simulator; one commit with the owner's message contains the three production files and the three test files and nothing else; nothing pushed.</done>
</task>

<task type="auto">
  <name>Task 3: Living docs, backlog and DEVLOG (D-04)</name>
  <files>docs/domain.md, docs/DEVLOG.md, .claude/context/current-focus.md, .claude/context/open-questions.md, .planning/AUDIT-BACKLOG-2026-11-30.md</files>
  <action>
    Per D-04. All text English. DEVLOG is append-only; the other files are living documents. Get the date and time from `date` (the plan was written on 2026-12-06).

    1. `docs/domain.md`, section on `AlcoholFreeDayRule` (near the paragraph starting "A day is a calendar day"): add one or two sentences stating that day lists come from `Calendar.days(in:)` (`Domain/Calendar+Days.swift`), which returns one start of day per calendar day with both ends inclusive, and that where DST skips midnight (for example America/Santiago on 2026-09-06) the day starts at 01:00 and that first moment is the element, never a later time. Do not touch any calculation text.
    2. `.claude/context/open-questions.md`: remove the whole section headed by the DST-at-midnight entry for `Calendar.days(in:)` (heading, Question, Current state, To resolve) together with exactly one adjacent `---` separator so the file keeps one separator between sections. Change nothing else.
    3. `.planning/AUDIT-BACKLOG-2026-11-30.md`: follow the style of the M7 and M1 done entries. (a) M table row M3: prefix with `**Done 2026-12-06 (quick 261206-jaa).**`, add what was done (owner approved Fix A, `days(in:)` normalises each step to the start of day; `monthlyBuckets` uses `days(in:)`; Santiago and Havana tests, Dashboard and Insights guards; scoped run on the iPhone 18 Pro simulator, full suite not run, proposed with M4) and finish with `Was: <original item text>`. (b) The "Outside the groups" bullet for M3: mark done in the style of the M7 bullet above it. (c) The "Remaining after 2026-12-05" table row for M3: set the How column to `**Done 2026-12-06 (quick 261206-jaa)**` and Blocked on to `n/a` in the style of the M7 row. Do not renumber or reorder anything else.
    4. `.claude/context/current-focus.md`: in the "Next (owner-agreed 2026-12-05)" list, item 3, note that M3 is done (2026-12-06, quick 261206-jaa, local commit, nothing pushed) and that M6 and M8 remain. Leave the "Historical" sections as they are (history).
    5. `docs/DEVLOG.md`: append a new entry at the end with the heading style `## YYYY-MM-DD HH:MM — <title>`: what changed and why (zones where DST skips midnight lose days; Fix A and Fix B; owner approved the exact change on 2026-12-06 after a Foundation run on macOS 27.2), the verified outcomes (Santiago 5 days with Sep 6 at 01:00, Havana, Warsaw unchanged), the finding that the Dashboard path already normalised each element so only today was dropped and its number is unchanged (guard test only), the limit that the Insights VM calendar is not injectable so the DST proof lives in `CalendarDaysTests`, rejected alternatives (making `InsightsViewModel.cal` injectable: scope growth; normalising in `AlcoholFreeDayRule.heavyDayCount` instead: leaves two day-iteration rules), tests and runs (scoped list, simulator, 0 warnings), and `Full suite: not started`. State plainly that a full-suite run is recommended because the change is in shared Domain code used by Insights and Today, and that the choice (full suite, unit only, or skip) is the owner's. Nothing pushed.
    6. Living docs audit per the AGENTS.md checklist: README.md, .planning/PROJECT.md, docs/architecture.md do not describe `days(in:)` or DST iteration (verified by grep during planning); confirm with one grep and leave them unchanged. If a hit shows up, update it.
    7. Commit the five docs files by explicit path: `[quick-261206-jaa] docs: M3 closed (DEVLOG, backlog, domain, focus, open-questions)`. No attribution lines, no push.
  </action>
  <verify>
    <automated>grep -c 'Calendar.days(in:)' .claude/context/open-questions.md   # [HEAD=2 EXPECT==0]</automated>
    <automated>grep -c 'quick 261206-jaa' .planning/AUDIT-BACKLOG-2026-11-30.md   # [HEAD=0 EXPECT>=3]</automated>
    <automated>grep -c 'days(in:)' docs/domain.md   # [HEAD=0 EXPECT>=1]</automated>
    <automated>grep -c '^## 2026-12-06' docs/DEVLOG.md   # [HEAD=1 EXPECT==2] the new entry is appended with today's date</automated>
    <automated>git status --short   # clean after the docs commit; git log -2 --format=%s shows the two [quick-261206-jaa] subjects and git log -2 --format=%B contains no Co-Authored-By line</automated>
  </verify>
  <done>The DST entry is gone from open-questions; M3 reads done in all three backlog places; domain.md states the day-list rule; DEVLOG has an appended English entry with the full-suite proposal left to the owner; current-focus item 3 notes M3 done; two local commits exist, nothing pushed, working tree clean.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| in-app data to screen | Pure Foundation date arithmetic on consumption dates and the device time zone; no input crosses a trust boundary, no network, no new API surface |
| test-only code | New tests build in-memory SwiftData containers and fixed dates; no launch-argument hook is added or changed |

ASVS level 1, block on high. No new attack surface: no schema change, no persistence change, no new dependency, no logging added.

## STRIDE Threat Register

Threat IDs are unique within the phase; prior quick plans in this repo numbered per plan (`T-twe-NN`), so this plan uses `T-jaa-NN`.

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-jaa-01 | Tampering | silent calculation drift in `Calendar.days(in:)` (wrong day count or element, infinite loop) | medium | mitigate | Each step is normalised with `startOfDay(for:)` which is strictly later than the previous element, so the loop always advances and terminates; named tests pin Santiago spring-forward and fall-back, Havana and Warsaw; the owner hand-verified the expected values before this plan and the old tests stay green |
| T-jaa-02 | Tampering | `monthlyBuckets` refactor changing chart totals in non-DST zones | low | mitigate | Characterisation guards written and run green before the refactor, same assertions after; same set of days by construction (start of lower-bound day through upper-bound day, inclusive) |
| T-jaa-03 | Information Disclosure | logging of health data by new code | low | mitigate | No `print`, no `Logger` call added; the diff is reviewed for this in Task 3 and the DEVLOG states it |
| T-jaa-04 | Denial of Service | `days(in:)` on a very long range (All Time) | low | accept | Behaviour and cost unchanged: one extra `startOfDay` call per day on a list that already costs one add-a-day call per day; `activeDays` caches its result |
| T-jaa-SC | Tampering | npm/pip/cargo installs | high | accept | No package-manager installs in this plan (no dependency added, Swift/Foundation only); the legitimacy gate does not apply |
</threat_model>

<verification>
1. CalendarDaysTests: the new Santiago spring-forward and Havana tests were RED before Fix A and are green after; the fall-back and Warsaw tests are green throughout.
2. BuildProject: 0 warnings.
3. Scoped Xcode MCP run on the iPhone 18 Pro simulator: CalendarDaysTests, InsightsPeriodTests, InsightsViewModelTests, InsightsTrendTests, DashboardViewModelTests, AlcoholFreeDayRuleTests all pass; new test names confirmed executed.
4. File-size check from AGENTS.md prints nothing beyond the `total` line.
5. Docs gates in Task 3 pass; two local commits; nothing pushed; RunAllTests never started.
</verification>

<success_criteria>
- `Calendar.days(in:)` returns only start-of-day elements and includes the upper-bound day in DST-at-midnight zones (D-01).
- `monthlyBuckets` uses `days(in:)`; Year and All Time chart results are unchanged in non-DST-midnight zones (D-02).
- Tests: TDD red-then-green for `days(in:)`, characterisation guards for the refactor and the Dashboard path; the Insights VM limitation (non-injectable calendar) is stated in the test file and DEVLOG (D-03).
- Living docs and backlog reflect M3 done; the open-questions entry is removed (D-04).
- Quality gates met except the full suite, which is proposed to the owner with a "recommended" statement and not run.
</success_criteria>

<output>
Create `.planning/quick/261206-jaa-m3-dst-at-midnight-normalize-calendar-da/261206-jaa-SUMMARY.md` when done. Record there: the RED result before Fix A, the scoped run results, the Dashboard finding, and the full-suite proposal (recommended: shared Domain code; owner decides).
</output>
