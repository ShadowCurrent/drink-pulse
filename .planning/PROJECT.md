# DrinkPulse

## What This Is

DrinkPulse is a privacy-first iOS app for tracking personal alcohol
consumption and comparing it against international health guidelines
(WHO, DE, UK, US, AU, CA, or a custom limit). It requires no account, is
fully usable offline, and never sends data off the device unless the user
opts into their own iCloud sync. iPhone is the primary target (minimum
deployment iOS 27); iPad and an Apple Watch companion are planned for
later.

## Core Value

Every logged drink and every guideline comparison stays accurate and
private — on-device by default, with no account ever required.

<details>
<summary>✅ v1.1 Weekly Summary Notification — SHIPPED 2026-07-21</summary>

**Goal:** Notify the user weekly (first day of the new week per system
locale, 9am local time) how their alcohol consumption changed vs the
prior week.

**Delivered features:**
- Total pure-alcohol grams for the completed week vs the prior week
- Percentage-change messaging ("X% higher/lower than last week", or
  "about the same" within a ±5% band)
- Zero-last-week edge case: qualitative-only message (direction only,
  no exact numbers) to avoid a meaningless divide-by-zero percentage
- First-ever week (no prior-week data at all): skip the notification
- Opt-in, off by default, with an activation option surfaced during
  onboarding
- Tap-to-open routing to Insights (cold and warm launch)

Phases: 01 (Weekly Summary Notification, 5 plans), 01.1 (tech-debt
closure — onboarding toggle-off now calls `WeeklySummaryService.cancel()`,
1 plan). 7/7 requirements (ENGG-01–07) satisfied. See
`.planning/milestones/v1.1-ROADMAP.md` and
`.planning/milestones/v1.1-MILESTONE-AUDIT.md` for full detail.

</details>

<details>
<summary>✅ v1.2 Swift 6 + App-Target Hardening — SHIPPED 2026-07-28</summary>

**Goal:** Bring the app target to real Swift 6 strict concurrency, fix
onboarding's dual-source-of-truth fragility, and make model-container
startup async with a real user-facing error state.

**Delivered features:**
- Phase 02 (Swift 6 Language Mode Migration, 2 plans): app target builds
  under real `SWIFT_VERSION = 6.0` (Debug+Release), zero unjustified
  suppressions, zero deprecated APIs, SWIFT6-03 decision applied
  (kept XCTest for `measure {}` perf tests), coverage 93.14%
- Phase 03 (App Startup Hardening, 2 plans): onboarding gate has one
  authoritative source of truth (ADR-0012); `sharedModelContainer`
  creation is async via `ContainerLoadState`, no longer blocking
  `App.init`; both `fatalError` container-failure sites replaced with
  `StartupErrorView`. A post-execution code review found and fixed a
  critical gap (CR-01): the onboarding-completion insert path was still
  unsaved

This was Cluster A from the pending-todos triage
(`.planning/todos/CLUSTERS.md`) — internal hardening, not a new
user-facing feature. 6/6 requirements (SWIFT6-01–03, STARTUP-01–03)
satisfied. Full suite green (645 tests), coverage 93.31%. See
`.planning/milestones/v1.2-ROADMAP.md` and
`.planning/milestones/v1.2-MILESTONE-AUDIT.md` for full detail.

</details>

<details>
<summary>✅ v1.3 Native Feel — SHIPPED 2026-07-31</summary>

**Goal:** Make History, Insights, and cold-launch feel native iOS 26 —
chart scrubbing, directional slide transition, and a branded launch
screen (Cluster B from the pending-todos triage).

**Delivered features:**
- Phase 04 (Branded Static Launch Screen, 1 plan): `LaunchIcon`/
  `LaunchBackground` Asset Catalog entries wired through a standalone
  `Info.plist`'s `UILaunchScreen` dict, replacing the auto-generated
  blank launch screen. Took 19 real-device verification rounds (see
  `.planning/debug/slow-container-cold-start.md`) — root cause of the
  original "small/duplicate icon" report was iOS 26 SpringBoard's own
  app-icon launch-zoom animation, not the app's asset. Final shipped
  state: icon restored at 60pt (Home-Screen-icon-sized, D-03 spec),
  `.loading` state stays icon-free. One real-device quirk accepted as
  unresolved tech debt (see below).
- Phase 05 (Insights Chart Scrubbing, 4 plans): native `chartXSelection`
  drag-to-scrub on `AlcoholAreaChart` and `WeekdayBarChart`, hero-card
  headline follow/revert, full `AXChartDescriptorRepresentable` VoiceOver
  parity, plus 2 UAT-driven gap-closure rounds (callout clipping/flicker,
  marker height, illegible callout background)
- Phase 06 (History List↔Calendar Directional Transition, 1 plan):
  directional `.asymmetric` move transition on the segmented control,
  gated by `accessibilityReduceMotion`, 6 new automated tests

8/8 requirements (LAUNCH-01, CHART-01–04, HIST-01–03) satisfied. All 3
phases verified (goal-backward + security, `threats_open: 0`). See
`.planning/milestones/v1.3-ROADMAP.md` for full detail.

</details>

<details>
<summary>✅ v1.4 iOS 27 Migration & Modernization — SHIPPED 2026-11-18</summary>

**Goal:** Move DrinkPulse to an iOS 27 minimum and modernize existing
implementations using verified Apple guidance while preserving existing
data and behavior.

**Delivered:**
- Phase 08 (iOS 27 Baseline & API Inventory, 8 plans): app and both test
  targets require iOS 27.0; Xcode 27 / Swift 6.4 toolchain recorded; a
  source-backed inventory of every production and test area with
  change/retain/blocked dispositions and owner decisions C001–C012.
- Phase 09 (SwiftUI & Design System Modernization, 10 plans): Dashboard
  strict-concurrency fix, shared sheet-root `DismissAction` for Add Drink,
  `GuidelineLimits` isolation cleanup, VoiceOver dismissal test rewrite.
  Closed with the D1 exception (cross-tab Liquid Glass flicker and iOS 27
  simulator `glassEffect` crash deferred, not fixed).
- Phase 10 (Data & Platform Integration Modernization, 14 plans): V1–V3
  stores proven to migrate to V4 with every stored property; F2 Health
  query-first remove, F3 notification lifecycle epoch, weekly-summary copy
  update; notification delegate assigned synchronously in `App.init`
  (killed-app reminder taps fixed, owner device re-test 3/3); Thread
  Sanitizer clean; owner device upgrade with 214 events preserved.
- Phase 11 (iOS 27 Release Verification, 24 plans): warning-clean Debug
  and Release builds (app-owned deprecations 0), full suite on the final
  tree (888 tests, 4 known failures), accessibility audit classes per
  screen plus a gated audit passing 16/16, Reduce Motion gated through one
  seam, AX5 layouts fixed (ADR-0013).

13/13 requirements (PLAT-01–02, MOD-01–05, DATA-01, INT-01–02,
VER-01–03) checked off, several with named exceptions. Closed as an
override close: no milestone audit was run, and 10 open artifacts were
acknowledged as deferred (see `.planning/STATE.md` Deferred Items). See
`.planning/milestones/v1.4-ROADMAP.md` for full detail.

</details>

## Current State

**Shipped:** v1.4 iOS 27 Migration & Modernization (2026-11-18)

DrinkPulse now requires iOS 27, builds warning-clean on Xcode 27.2 /
Swift 6.4 in Swift 6 language mode, and has proven store upgrades,
notification tap routing and HealthKit behavior on iOS 27. All results
except the Phase 10 owner device sessions come from the iOS 27.2
simulator.

**Native UI port (plan 0040, merged into `main` 2026-11-27):** steps 2–11
are done as plans 0042–0051 (0041 abandoned). Every screen uses system
components (`List`, `Form`, `GroupBox`, system bars) with one card style,
the Frost accent and one risk palette; Liquid Glass stays on bars and
controls only (`docs/architecture.md` "Design system"). Merged into
`main` on 2026-11-27 without the planned checkpoint (owner decision): the
full test suite, the coverage report and the accessibility audit classes are
still open and now run on `main`. The onboarding audit class fails 3 of 4
(pre-existing contrast issues; `.claude/context/open-questions.md`).

**Known tech debt from v1.4 (accepted, non-blocking):**
- D1: cross-tab Liquid Glass flicker after Add Drink dismissal and the
  intermittent iOS 27 simulator `glassEffect` crash — closed 2027-01-02,
  not seen since the native UI
  (`.planning/todos/completed/2026-09-18-diagnose-dashboard-flash-after-sheet-dismissal.md`).
- Domain coverage 90.06% against the 100% target; overall coverage not
  re-measured at the final tree (historical 94.65% carried, D11-33).
- Known test failures DL-T01 to DL-T04 (History edit and export-dismiss UI
  tests; see the 2026-11-13 todos).
- Accessibility open items: VoiceOver rotor and both chart Audio Graphs
  need a device (CHK-00, CHK-01, CHK-02, CHK-10); CHK-03; CHK-07 (Add
  Drink step 2 placeholders at AX5); OBS-A and OBS-C briefs pending.
- Code-review debt DL-O26 to DL-O35 (D11-35); WR-06 (colliding weekday
  axis initials at accessibility sizes) is a live accessibility defect.
- Phase 10 WR-04 (store recovery fires on any `ModelContainer` open error) is
  resolved since v1.5 Phase 14: no open error moves the store.

**Older known tech debt (accepted, non-blocking):**
- `DrinkTypePreset` `nonisolated` marking incomplete/inconsistent across
  sibling methods (Phase 02, quality-only)
- `InsightsDataGenerator` / `DrinkTypePreset` lack explicit `Sendable`
  conformance — harmless, auto-synthesized (Phase 02)
- Pre-existing Domain sub-layer coverage gap (`DrinkTemplate`,
  `SchemaV1`/`V2`/`V3`, `BackupExport`/`BackupDocument`,
  `ConsumptionEvent` below literal 100% target) — predates Phase 02,
  logged in `WINDOWS.md`
- `StartupErrorView.swift:33` — empty-string `accessibilityValue` when
  not retrying; VoiceOver may announce empty value (INFO, no functional
  impact)
- Warm-launch notification-tap path (ENGG-07, from v1.1) still has no
  automated UI test — only cold-launch covered; owner-accepted non-goal
- Launch icon (Phase 04): on real hardware, two content-verified
  opposite-direction size edits (60pt → 120pt → back to 60pt, including
  a filename change to rule out an asset-catalog recompile-skip)
  produced no visible on-device size difference. Root cause not found;
  owner accepted the current 60pt (D-03 spec) state rather than continue
  chasing it. See `.planning/debug/slow-container-cold-start.md` rounds
  18–19.
- 04-01-SUMMARY.md's Deviation 14 narrative ("icon removed from launch
  screen entirely") describes an intermediate state (round 12) that was
  reversed by round 17 — the actual shipped code retains `LaunchIcon` at
  60pt. Flagged by the retroactive Phase 04 verifier (2026-07-31); the
  shipped state is correct, only the SUMMARY's blow-by-blow narrative is
  stale on this one point. Not corrected in place per the append-only
  SUMMARY convention.

## Current Milestone: v1.5 Reliability Hardening

**Goal:** No store-open or migration failure and no Health write ends in
silent data loss or divergence; the known failing and flaky UI tests and
the Dashboard flash are diagnosed and fixed.

**Target features:**
- Store recovery hardening (audit L1): the app never moves the store aside
  automatically; a failed open is diagnosed read-only and shows a blocking
  screen (functional only, visual design deferred); a failed migration
  restores the pre-migration backup (ADR-0017); the user is told when an
  earlier recovery happened, data can be
  restored from `RecoveredStores/`, Settings no longer spins forever without
  a profile (OBS-C), and the onboarding flag is consistent after recovery
  and after Delete Drinks and Profile (ADR-0018, ADR-0020). Built in Phases 14 and 15; the
  rehearsal on real data and the owner's acceptance of the restore are
  still open, and Phase 15.1 remains
- `HealthWriteHooks` (audit L2): no fire-and-forget `try? save`; interleaved
  update/remove covered by a test
- Failing and flaky UI tests (audit L3) diagnosed and fixed
- Dashboard flash after Add Drink dismissal (audit L4, D1) diagnosed on a
  device and fixed (closed 2027-01-02: it no longer occurs)
- A3-1: `#Index` on `ConsumptionEvent.consumptionDate` as a new `SchemaV8`
  plus `MigrationStage`, after the recovery hardening (`SchemaV6` is the time zone of a drink, plan 0055;
  `SchemaV7` is drink templates, plan 0057)

**Key context:** the owner's device store was already lost once ("Cannot use
staged migration with an unknown model version" after an amended
`VersionedSchema`). Schema changes only as a new version plus a
`MigrationStage`; the model stays CloudKit- and HealthKit-safe.

## Standing Rules and v1.4 Reference

**Documentation rule (owner, 2026-09-15):** Always consult official Apple Documentation through Xcode MCP or developer.apple.com before choosing or implementing API changes. Record source links, availability, and rationale; compiler diagnostics complement documentation. Do not infer deprecation or replacement from API age alone.

**Confirmed baseline:** Xcode 27.2 (build 27B52) with Apple Swift 6.4.2 in Swift 6 language mode (`SWIFT_VERSION = 6.0`) and the iOS 27.2 SDK (iphoneos and iphonesimulator). The deployment target stays 27.0 for the app, unit-test and UI-test targets. Phase 11 evidence ran on the iPhone 18 Pro simulator (primary) and the iPhone 18 Pro Max simulator (secondary), both on the iOS 27.2 runtime; no physical device was used. See [Phase 11 evidence](phases/11-ios-27-release-verification/11-EVIDENCE.md) for the exact commands, versions and results. The [Phase 08 baseline record](phases/08-ios-27-baseline-api-inventory/08-BASELINE.md) is the historical toolchain (Xcode 27.0, 27A266a). Xcode MCP workspace access and DocumentationSearch verified.

**Phase 11 verification outcome (2026-11-18, plan 11-24):** MOD-04 is complete: Debug and Release device-SDK builds of the final tree (build hash 3f70ff6) have app-owned deprecation warnings 0. VER-01 is complete with named exceptions: Domain coverage 90.06 percent against its 100 percent target stays recorded debt, and coverage was not re-measured at the final tree (the historical 94.65 percent of plan 11-05 is carried, owner accept-debt, D11-33); the final full run had 888 tests with 4 known failures (DL-T01 to DL-T04). VER-02 is complete with named limitations (no backup-import UI test, partial edit coverage, historical device proof, in-memory UI-test store, interrupted-migration residuals). VER-03 is complete with open items (owner confirmation): the gated accessibility audit class passed 16 of 16 after the gap-closure fixes (Reduce Motion gated through one seam, AX5 layouts, audit groups G01 to G09), and no checklist item has the effective result fail. Open items remain: the VoiceOver rotor and both chart Audio Graphs and History row actions need a device (CHK-00, CHK-01, CHK-02, CHK-10), CHK-03 (no visible callout difference), CHK-07 (Add Drink step 2 placeholders only), and OBS-A and OBS-C (owner briefs pending). See [Phase 11 evidence](phases/11-ios-27-release-verification/11-EVIDENCE.md). Phase 11 UAT (2026-11-18) closed the last two owner items: D11-34 accepts the four `appintentsmetadataprocessor` build-tool notes as non-warnings under MOD-04 (DL-W12 closed), and D11-35 carries code-review 2 items WR-05, WR-06, WR-07, WR-09 and IN-01 to IN-06 as debt DL-O26 to DL-O35 (WR-06, colliding weekday axis initials at accessibility sizes, is a live accessibility defect). Re-verification: passed, 28/28 truths.

**Former known issue (D1, closed 2027-01-02):** in the UI before the native port, the whole screen flickered for about a second after Add Drink was dismissed and the tab changed, and the iOS 27 simulator crashed intermittently in `glassEffect` in the same cycle. The owner has not seen the flicker since the port. The cause was never measured. Record: `.planning/todos/completed/2026-09-18-diagnose-dashboard-flash-after-sheet-dismissal.md`.

**Modernization discussion rule (owner, 2026-09-16):** If official documentation or iOS 27 diagnostics reveal a substantial opportunity to replace an API or rewrite an existing implementation, prepare a concrete analysis and discuss scope with the owner before adding the rewrite to an execution plan. Include benefits, costs, alternatives, data and behavior risks, and source links. Reopen this discussion for later discoveries during the milestone. Routine, already-scoped API replacements continue under approved plans.

## Future Milestone Ideas

Not yet scoped: BAC estimate (gated on owner design approval), spending
tracker, monthly trend charts, Watch
companion, Lock Screen widgets (Today and Drinks by Day on the Home Screen are built, plans 0058 and 0059), AI natural-language entry, PDF export, iPad layout, SwiftData
performance work. Also outstanding from Cluster B triage but not in
v1.3 scope: reserve vs-prev row height in Insights all-time hero card,
suppress entrance animation on first render of progress indicators (see
`.planning/STATE.md` Deferred Items).

## Requirements

### Validated

<!-- Shipped prior to GSD adoption. Delivered across 36 completed plans
     (docs/plans/0001–0036); see docs/plans/INDEX.md for the full delivery
     history. Requirements below were extracted from the now-retired
     docs/product.md and docs/roadmap.md (superseded by this file and
     .planning/ROADMAP.md as of 2026-07-18; see .planning/INGEST-CONFLICTS.md
     for the historical extraction record). -->

- ✓ REQ-quick-log-drink — Log a drink by type, volume, and strength (Add Drink flow v2)
- ✓ REQ-log-multiple-servings — Log multiple servings at once via a count multiplier (plan-0025)
- ✓ REQ-backdate-entry — Back-date an entry to yesterday or earlier
- ✓ REQ-optional-price — Optional price per entry, with currency (plan-0034)
- ✓ REQ-today-vs-guideline — Today's intake vs weekly guideline (Dashboard progress bars)
- ✓ REQ-history-by-day — Browse history grouped by day (History screen; plan-0013 calendar view)
- ✓ REQ-units-and-grams-per-entry — Alcohol units and pure-alcohol grams shown per entry
- ✓ REQ-sex-and-age-setting — Set biological sex and date of birth (plan-0009); date of birth removed 2026-11-27 (quick 261127-l7y), only biological sex remains
- ✓ REQ-guideline-choice-setting — Choose WHO / DE / UK / US / AU / CA / custom guideline (plan-0028 adds AU/CA)
- ✓ REQ-volume-unit-preference — Preferred volume unit: ml / US fl oz / Imperial fl oz (plan-0030, plan-0031)
- ✓ REQ-alcohol-display-unit-preference — Display unit: grams / standard drinks (UK reads "units") (plan-0029, ADR-0006)
- ✓ REQ-abv-precision-setting — ABV picker precision: 0.1% or 0.5%
- ✓ REQ-currency-preference-and-override — Preferred currency + per-drink override (plan-0034)
- ✓ REQ-first-launch-onboarding — 4-step onboarding incl. optional Health opt-in (plan-0009, plan-0036); biological sex is required, shown as a cover over the shell (plan-0048)
- ✓ REQ-apple-health-writeback — Opt-in, off-by-default Apple Health write-back, dedup by UUID (plan-0036, ADR-0011)
- ✓ REQ-insights-screen — Insights: area chart, weekday patterns, health metrics, guideline comparison (plan-0012)
- ✓ REQ-your-drinks — Insights card and screen with statistics from the logged drinks; Guideline Comparison on the
      weekly limit with six guidelines (plan-0053)
- ✓ REQ-alcohol-free-drinks — 0 % and low-alcohol drinks: one-tap strengths in the forms, a label in History, an
      alcohol-free count in Your Drinks, no Apple Health sample at 0 % (plan-0054)
- ✓ REQ-history-calendar-view — History calendar with clickable days, inline detail panel (plan-0013)
- ✓ REQ-edit-entry-name-notes-category — Edit entry: custom name, notes, category change (plan-0014)
- ✓ REQ-log-reminders — Opt-in daily log reminder notification (plan-0016, ADR-0008)
- ✓ REQ-risk-language-rename — "Low / Moderate / High Risk" language (plan-0015)
- ✓ ENGG-01..07 — Weekly summary notification: Settings + onboarding opt-in
      (off by default), locale-aware 9am week-boundary scheduling,
      week-over-week % change vs ±5% band, zero-last-week and no-prior-week
      edge cases, tap-to-open routing to Insights. Validated in Phase 01:
      Weekly Summary Notification.
      Since plan 0049 (2026-11-25) the notification body is one neutral line,
      "Your weekly summary is ready." (no health data on the lock screen); the
      notification is scheduled only when something was logged before last
      week; the week-over-week comparison is still computed but not shown.
- ✓ SWIFT6-01 — App target builds clean under `SWIFT_VERSION = 6.0` (Debug+Release)
      with zero data-race errors/warnings; 21 `nonisolated`/`Sendable` fixes applied
      at the source, 4 pre-existing `@unchecked Sendable` sites justified with
      inline comments. Validated in Phase 02: Swift 6 Language Mode Migration.
- ✓ SWIFT6-02 — Deprecated/soft-deprecated APIs surfaced by the Swift 6 flip
      migrated (13-pattern sweep: zero hits). Validated in Phase 02.
- ✓ SWIFT6-03 — Decision made and applied on the 2 remaining XCTest unit files:
      kept on XCTest (dated decision comment; `measure {}` has no Swift Testing
      equivalent). Validated in Phase 02.
- ✓ STARTUP-01 — Onboarding gate has a single authoritative source of truth
      (`onboardingDone`); the `.onChange(of: profiles.isEmpty)` reverse-write is
      deleted (ADR-0012). Post-review fix (2026-07-28): the real
      onboarding-completion insert path (`OnboardingViewModel.complete(into:)`)
      now saves immediately too — the original fix had landed on an uncalled
      function. Validated in Phase 03.
- ✓ STARTUP-02 — `sharedModelContainer` creation no longer blocks `App.init`;
      a 3-case `ContainerLoadState` populated from a post-first-frame `.task`
      gates the root view. Validated in Phase 03.
- ✓ STARTUP-03 — Both `fatalError` container-failure call sites replaced with
      `StartupErrorView` (Retry + Share Diagnostic Details, non-PII, no
      destructive option). Validated in Phase 03.
- ✓ LAUNCH-01 — Cold launch shows a branded static launch screen (app icon on
      matching background color, no text/spinner) instead of the
      auto-generated blank one. Validated in Phase 04.
- ✓ CHART-01..04 — Drag-to-scrub selection + callout on `AlcoholAreaChart` and
      `WeekdayBarChart`, hero card follow/revert, VoiceOver
      `AXChartDescriptorRepresentable` parity, Reduce Motion gating (no
      sliding transition on the callout). Validated in Phase 05.
- ✓ HIST-01..03 — History List↔Calendar segmented switch slides directionally
      (opposite edges each way), honors `reduceMotion` (no slide when on),
      no layout pop/flash/`@Query` re-fetch flicker across
      List/Calendar/empty-state switches on a real device. Validated in
      Phase 06.
- ✓ A1-1, C13-1 (blockers) — History row `ForEach` identity switched to
      `ConsumptionEvent.uuid`; context-menu Delete gated by a confirmation
      dialog instead of firing immediately. Validated in Phase 07.
- ✓ A4-1, A4-2, A6-1, A7-1, A7-2, B8-1, B9-1, B10-1, C14-1, C14-2, C14-3,
      C14-4, C14-7 (worth-fixing) — `EventRow` reduced to plain-data inputs
      (`RowUnitContext`, `EventRowStrings`) and made AX5-safe; explicit
      `accessibilityActions` give VoiceOver a Duplicate/Delete rotor path
      without a long-press; `GuidelineChoice.selectable` + shared
      `GuidelineChoiceRow` replace divergent picker lists; day-section
      building (`daySections(_:now:calendar:)`) is a pure function with a
      midnight-safe refresh cache; empty-window History shows a loading
      state instead of a blank list. Validated in Phase 07.
- ✓ PLAT-01, PLAT-02 (iOS27-BASE) — iOS 27.0 minimum on all targets and a
      documented Xcode 27 toolchain — v1.4 (Phase 08)
- ✓ MOD-01, MOD-05 — Complete source-backed modernization inventory and
      owner discussion gate for substantial rewrites — v1.4 (Phase 08)
- ✓ MOD-02 — SwiftUI/design-system behavior preserved after approved
      replacements — v1.4 (Phase 09), with the D1 flicker exception
- ✓ MOD-03, DATA-01, INT-01, INT-02 — Domain/service modernization with
      isolation reasoning; store upgrades without reset; notifications and
      HealthKit preserved on iOS 27 — v1.4 (Phase 10)
- ✓ MOD-04 — App-owned deprecation warnings 0 in Debug and Release — v1.4
      (Phase 11)
- ✓ VER-01, VER-02, VER-03 — Builds, regression suites, core flows and
      accessibility checks on iOS 27 — v1.4 (Phase 11), with named
      exceptions, limitations and open items (see Current State)

### Active

<!-- Current scope. Building toward these. -->

Milestone v1.5 Reliability Hardening (scoped requirements in
`.planning/REQUIREMENTS.md`):

- [ ] Store recovery hardening (audit L1) — safety net done in Phase 14
      (REC-01..06, REC-11, REC-15, REC-16; 2026-12-20); restore, surfacing and
      the complete Delete All Data built in Phase 15 (plans 15-01 to 15-05).
      Still open: rehearsal on real data and the owner's acceptance (15-05,
      Tasks 4 and 5), then Phase 15.1
- [ ] `HealthWriteHooks` save error handling (audit L2)
- [x] Failing and flaky UI tests (audit L3) — Phase 13 (UIT-01..03; 2026-12-11)
- [x] Dashboard flash after Add Drink dismissal (audit L4, D1) — closed 2027-01-02: not seen since the native UI, confirmed by the owner; the cause was never measured
- [x] Drink list and drink templates (plan-0057, outside the milestone) — own
      drinks as templates; types, templates and Recent can be hidden in Add
      Drink (2026-12-31)
- [x] Today widget on the Home Screen (plan-0058, outside the milestone;
      2027-01-01)
- [ ] The store in the App Group and the configurable widget Drinks by Day
      (plan-0059, outside the milestone) — code complete on a local branch;
      open: the owner's checks on the iPhone
- [ ] A3-1 — `#Index` on `ConsumptionEvent.consumptionDate` as a new
      `SchemaV8` + `MigrationStage` (`SchemaV5` is already used by quick
      261127-l7y, `SchemaV6` by plan 0055, `SchemaV7` by plan 0057). Deferred out of Phase 07 by owner decision D-04.

### Out of Scope

<!-- Explicit boundaries. Includes reasoning to prevent re-adding. -->

- React Native, Flutter, or a web frontend — stack is SwiftUI-only (CLAUDE.md); native iOS is the product
- Backend services beyond CloudKit — privacy-first, on-device-only architecture; no custom backend
- Third-party analytics, crash reporters, or ad/attribution SDKs — no telemetry ever leaves the device
- Login / account systems — "no account, ever" is a core product value
- AI-generated drink recognition from photos — explicitly excluded; natural-language text entry (v2 backlog, on-device only) is the only AI feature under consideration

## Context

- **Maturity**: this is not a greenfield start — DrinkPulse already has 36
  completed delivery plans (`docs/plans/0001`–`0036`) predating GSD
  adoption. This ingest backfills `.planning/` to reflect that reality;
  it does not re-plan already-shipped work.
- **Architecture**: SwiftUI + SwiftData, MVVM; views own data access via
  `@Query` / `@Environment(\.modelContext)`, view models are
  `@Observable @MainActor` and stateless w.r.t. persistence (ADR-0004,
  supersedes the repository-layer design in ADR-0003). Platform
  capabilities (notifications, HealthKit, file IO) sit behind a
  `Services/` layer of protocol-wrapped adapters (ADR-0008).
- **Domain model**: grams of pure alcohol is the sole unit of truth;
  standard drinks / UK units / BAC are always derived, never stored.
  Volume→mass density depends on display mode **and** guideline
  (ADR-0006, amending/superseding ADR-0005); physical mass (calories,
  future BAC) always uses 0.789 g/ml regardless of display mode.
- **Data safety posture**: an explicit `VersionedSchema` + `MigrationPlan`
  baseline is in place (ADR-0009); every model change must additionally
  stay CloudKit- and HealthKit-compatible even while both integrations
  are off (CLAUDE.md forward-compat rule, established during plan-0036).
- **Sync status**: CloudKit Phase A (CloudKit-ready schema — stable
  `uuid` identity, `modifiedDate` LWW clock, `UserProfileStore`
  singleton, `RecordDeduplicator`) shipped under ADR-0010; CloudKit
  itself stays **OFF**. Phase B (flip it on) is blocked on a provisioned
  iCloud container (paid Apple Developer account) plus an explicit
  one-way approval from the owner.
- **Apple Health**: write-back shipped (plan-0036, ADR-0011) — mirrors
  logged drinks to `numberOfAlcoholicBeverages`, deduplicated via a
  durable `dp_event_uuid` sample-metadata key; opt-in, off by default,
  best-effort/non-blocking.
- **Open threads** (owner decision pending, see
  `.claude/context/open-questions.md`): BAC formula/UI (needs explicit
  design approval before implementation — never build without it),
  multi-currency spend aggregation on the Dashboard, guideline-alert-card
  tap action.
- **In draft, not yet approved**: `docs/plans/0037-apple-watch-companion/`
  (today glance + quick-log, Watch Connectivity transport, phone =
  source of truth) exists as a draft plan — not frozen, not scoped into
  any GSD milestone yet.
- **Testing regime**: ≥90% overall coverage enforced (100% Domain, ≥90%
  view models, ≥85% services), plus a mandatory XCUITest for every
  user-facing feature. v1.4 added per-screen accessibility audit UI test
  classes (Home, Add Drink, Insights, Settings, Onboarding, History) and a
  gated full audit class; device-only VoiceOver checks remain open.
- **Deployment target**: raised to iOS 26 on 2026-06-23, then to iOS 27
  in v1.4 (2026-09 to 2026-11); toolchain Xcode 27.2, Swift 6.4.2 in
  Swift 6 language mode. The UI uses system components, with Liquid Glass
  only on bars and controls (per `docs/architecture.md`), and has no
  backward-compat shims.
- **Codebase size** (as of v1.4 close): ~11,096 lines of Swift across
  `drinkpulse/` (production code only, excludes tests and Preview
  Content); ~16,054 lines of test Swift.

## Constraints

- **Tech stack**: SwiftUI + SwiftData + CloudKit (via SwiftData's built-in
  integration) only — no UIKit unless unavoidable (exceptions: the History
  calendar wrapper, the shell tab bar, ADR-0014, and the History header, ADR-0015), no `ObservableObject`
  / `@Published` / `@StateObject`, no CoreData, no third-party DI or
  database. Non-negotiable per CLAUDE.md.
- **Platform**: iPhone first; minimum deployment iOS 27. iPad and an
  Apple Watch companion are later-phase targets, not yet built.
- **Privacy**: on-device only; the sole permitted network traffic is
  SwiftData's CloudKit sync (currently off); no analytics, crash
  reporters, or third-party SDKs; consumption events, notes, and body
  metrics are treated as health data — never logged, never leave the
  device. The store is in an App Group that only the app and its widgets
  can read; the widgets never write to it (ADR-0025).
- **Domain integrity**: grams of pure alcohol is the canonical unit;
  every other measure is derived and never stored as primary data;
  guideline limits stay in physical grams; BAC (when built) and calories
  must always use the physical density (0.789 g/ml), never the
  display-unit density.
- **Schema evolution**: SwiftData model shape changes require a new
  `VersionedSchema` + `MigrationStage` — amending an already-shipped
  schema version is forbidden (it has already cost real data once);
  every schema/model change must remain CloudKit- and HealthKit-ready.
- **Testing**: ≥90% overall test coverage (100% Domain, ≥90% view
  models, ≥85% services) plus a required UI test for every user-facing
  feature; below-threshold coverage blocks task completion.
- **File size**: 300-line hard ceiling per Swift file.
- **Reversibility**: CloudKit enablement, data deletion, and other
  outward-facing or destructive actions need explicit per-action owner
  approval; nothing is pushed to a remote without an explicit,
  in-message "push" instruction for that specific push.

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| ADR-0001: SwiftData + CloudKit for persistence/sync | No custom backend; last-write-wins conflict resolution handled by SwiftData/CloudKit | ✓ Good — Phase A (CloudKit-ready schema) shipped; CloudKit itself still OFF pending Phase B approval |
| ADR-0002: `@Observable` over `ObservableObject` | Modern Observation framework; avoids `@Published`/`@StateObject` boilerplate under Swift 6 strict concurrency | ✓ Good |
| ADR-0003: MVVM with a repository layer | Superseded by ADR-0004 before the repository layer was ever built | — Superseded (historical record only, not active) |
| ADR-0004: `@Query` + stateless view models, no repository layer | Views own data access; view models stay pure/testable without owning a `ModelContext` | ✓ Good — current architecture |
| ADR-0005: Density depends on the display unit (3-case `AlcoholUnit`) | Superseded by ADR-0006 (2026-07-18) | — Superseded (historical record only, not active) |
| ADR-0006: Density depends on display mode **and** guideline (2-case `AlcoholUnit`) | Collapses `.units` into `.standardDrinks`; matches WHO/DE/UK/AU vs. US/CA standard-drink definitions exactly | ✓ Good — sole authoritative density rule |
| ADR-0007: Store the entered unit (`enteredUnit`) on each event | Serving names stay stable across future unit-preference switches | ✓ Good |
| ADR-0008: `Services/` layer for platform capabilities | Protocol-wrapped platform access (notifications, Health, file IO); testable via injected fakes | ✓ Good — pattern reused for `HealthService` |
| ADR-0009: Versioned schema baseline + migration plan | Explicit `SchemaV1` / `MigrationPlan` unblocks CloudKit and future migrations safely | ✓ Good |
| ADR-0010: CloudKit-ready identity (`uuid` + `modifiedDate` LWW) | Drops `.unique`, adds stable identity + LWW clock so CloudKit can be enabled later without a rewrite | ✓ Good — Phase A done, CloudKit OFF |
| ADR-0011: Apple Health write-back + device-local sample identity | Dedup via `dp_event_uuid` sample metadata; `healthKitUUID` is device-local only, never synced/exported | ✓ Good — shipped, opt-in, off by default |
| ADR-0012: Onboarding gate single source of truth (`onboardingDone`) | Dual-source gate (`@AppStorage` + live `@Query`) let a transient empty query kick a fully onboarded user back to `OnboardingView`; `onboardingDone` alone now authoritative | ✓ Good — shipped Phase 03, closes `sheet-closes-reopens-loses-state` fragility |
| Phase 07 D-01: History `ForEach` identity → `ConsumptionEvent.uuid` | Row identity audit finding A1-1; index-based identity risked SwiftUI misattributing rows across mutations | ✓ Good — shipped Phase 07 |
| Phase 07 D-02: Context-menu Delete gated by confirmation dialog, not undo | Destructive-action audit finding C13-1; confirmation is simpler and matches existing History edit-flow conventions | ✓ Good — shipped Phase 07 |
| Phase 07 D-04: A3-1 (`#Index` on `consumptionDate`) deferred to its own future phase | Requires a new `SchemaV5` + `MigrationStage`; out of scope for a UI/gesture-audit phase per CLAUDE.md schema-evolution rule | ⏳ Deferred — not yet planned |
| Phase 07 D-05: B9-3 guideline-picker Liquid Glass conversion runs inside 07-04 (not its own plan) | Small enough to sequence as 07-04's Task 4 rather than a separate wave | ✓ Good — shipped Phase 07 |
| Phase 10 R1-WR-01: `HealthService.performUpdate` resolves the current Health sample by event uuid before updating (`e3359cd`) | Round-1 review found the update path could keep a stale sample; the F2 query-first fix had only been applied to remove | ✓ Good — owner accepted against prohibitions 10-05 P1 and 10-08 P1 (UAT round 2, 2026-11-10) |
| Phase 10 WR-02/WR-03: weekly-summary scheduling skips the reschedule on fetch failure and uses a half-open week boundary (`f4e7e03`, `130589d`) | `try?` fetch failures produced wrong notification content or a silent cancel; the closed boundary left a 1-second gap | ✓ Good — owner accepted against prohibitions 10-06 P1 and 10-09 P1 (UAT round 2) |
| Phase 10 WR-04: store recovery still fires on any `ModelContainer` open error | Collision and partial-move parts fixed (`cebe16b`); narrowing the trigger to an allowlist is a product decision | ✓ Resolved — v1.5 Phase 14 (ADR-0017): no open error moves the store |
| v1.5 Phase 14 (ADR-0017): diagnose a failed open, never move the store aside; verified backup before every migration; restore on the next launch | A failed container may still hold SQLite handles, so a restore in the same process can damage the files | ✓ Good — owner accepted the timing 2026-12-19 |
| v1.5 Phase 14: an unreadable state file never costs an existing backup; the next migration with a readable state returns to one copy | A damaged state file alone must not lock out a healthy store | ✓ Good — owner accepted 2026-12-19 and 2026-12-20 |
| v1.4 MOD-05: substantial API replacements need an owner-discussed decision brief before planning | Prevents silent rewrites during a platform migration; later discoveries return to the same gate | ✓ Good — C001–C013 and F2–F4 all went through briefs |
| Phase 09 C013: revert the Dashboard container only; defer D1 | Root cause of the cross-tab glass flicker stayed inconclusive; no cure proposed | ⚠️ Revisit — flicker and simulator crash still open |
| Phase 10 F2/F3: Health remove queries the current sample first; notification services use a lifecycle epoch | Edit-then-delete orphaned a Health sample; cancel-while-scheduling could remove a later request | ✓ Good — regression tests and Thread Sanitizer clean |
| Phase 10 plan 10-13: assign the notification delegate synchronously in `App.init` | The detached hop missed killed-app taps (0 of 1 on device) | ✓ Good — owner device re-test 3 of 3, cost 5–7 ms |
| Phase 11 D11-22: gate the full accessibility audit class; fix findings instead of allow-listing | An allow-list would hide 311 distinct issues | ✓ Good — gated class 16/16 after fixes; ADR-0013 |
| Phase 11 D11-33: accept unmeasured final-tree coverage and the 90.06% Domain shortfall as debt | No Domain file changed since the last measurement | ⚠️ Revisit — re-measure at the next milestone |
| Quick 261129-0u3: UIKit tab bar with outline icons and a filled selected icon (exception to SwiftUI-only; HIG Tab bars deviation) | The stock bar fills every icon; the owner verified the flattened-bitmap mechanism on a device | ⚠️ Revisit — owner device check and AGENTS.md wording pending; ADR-0014 (branch `try/uikit-tab-lens`) |
| Quick 261129-ggr: UIKit-owned History header (segmented control, native search with scope bar, push and pop) replaces the 350 ms segment-swap delay (exception to SwiftUI-only) | A SwiftUI toolbar control loses the thumb animation when the content swap changes the bar; the owner approved the UIKit prototype on a device | ⚠️ Revisit — owner device checks and AGENTS.md wording pending; ADR-0015 |
| Plan 0055 (ADR-0022): a drink keeps the time zone it was logged in; `SchemaV6` | The day of a drink must not change when the owner travels; the day is derived from the stored zone | ✓ Built, on the owner's iPhone since 2026-12-25 (one-way); the Phase 17 index becomes `SchemaV8`, because plan 0057 took `SchemaV7` |
| Plan 0057 (ADR-0023): drink list settings in the profile, templates under an existing type; `SchemaV7` | The settings belong to the backup and a later sync; own categories would change the statistics and give only a name and an icon | ✓ Built, on the owner's iPhone since 2026-12-31 (one-way) |
| Plan 0059 (ADR-0025): the store moves to the App Group by itself, with a lock between the processes; the old store is kept for 3 days | Widgets that the user can configure have to query the history, and a widget cannot read the app container | Built, not on the owner's iPhone yet; protection classes, suspension and iPhone backups can only be checked there |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2027-01-02, plan 0059*
