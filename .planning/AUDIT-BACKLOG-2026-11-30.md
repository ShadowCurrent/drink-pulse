# Audit backlog (2026-11-30)

Collected from `.planning/codebase/CONCERNS.md` (2026-11-27), `.claude/context/open-questions.md`
and `.planning/todos/pending/`. Key items were checked against the code on 2026-11-30
(`DataSection.swift`, `HealthWriteHooks.swift`, no `PrivacyInfo.xcprivacy`, personal data files in
the repo root).

Size: **S** = a few lines in 1–2 files plus a test. **M** = several files, quick task or small plan.
**L** = its own plan or milestone. When the size was unclear, the item went to the larger group
(marked "raised").

Priority: **[I]** important, **[L]** less important.

## S

### S-code (can be batched, no owner decision needed)

| ID | Pri | Item | Where |
|----|-----|------|-------|
| S1 | [I] | Export must not write an empty backup: propagate fetch errors into `exportError`, do not present the exporter unless both fetches succeed | `drinkpulse/Features/Settings/Components/DataSection.swift:152-160` |
| S2 | [L] | CSV import: set `importError` when `String(contentsOf:)` fails (same as `handleDPImport`) | `DataSection.swift:193` |
| S3 | [L] | Export screen: one-line warning that the file contains health data (user-facing: needs a UI test) | `DataSection.swift` |
| S4 | [L] | Deduplication: tests for equal `modifiedDate` and cross-device clock skew; log a fetch failure instead of `try?` | `Domain/Persistence/RecordDeduplicator.swift:26,49`, `UserProfileStore.swift` |
| S5 | [L] | Gauge: VoiceOver value through `String(localized:)`; the " ✓" guideline marker readable by VoiceOver | `LimitGaugeRow` (todo `2026-11-22-localize-gauge-voiceover-value-and-guideline-marker.md`) |
| S6 | [L] | Remove dead code: `InsightsViewModel.comparisonLabel`, unused `insights.metric.risk.*` keys; fix the `AlcoholUnit.units` mention in `docs/domain.md` / AGENTS.md | todo `2026-11-22-remove-dead-today-insights-code-and-keys.md` |
| S7 | [L] | Split test files over 300 lines (`InsightsViewModelTests+Aggregates.swift` 335, `DashboardViewModelTests+Metrics.swift` 327, `HealthServiceTests.swift` 302); widen the AGENTS.md `find` command to the test targets | todo `2026-11-22-split-test-files-over-300-lines.md` |
| S8 | [L] | Fix the doc comment: the guideline picker hides the bar at every size, the Preferences pickers only at AX sizes | `Features/Shell/TabBarVisibility.swift:6` |
| S9 | [L] | Close stale entries: todo `2026-09-15-migrate-project-to-ios-27-and-modernize-codebase.md` (target is already 27.0); cluster A in `.planning/todos/CLUSTERS.md` (claims Swift 5, project is `SWIFT_VERSION = 6.0`); check that docs describe CloudKit as planned, not enabled | `.planning/todos/`, README, `docs/architecture.md` |

### S-owner (needs the owner's action or decision first)

| ID | Pri | Item |
|----|-----|------|
| S10 | [I] | **Skipped 2026-12-05 (owner decision, not to be done).** Was: Move `drinkcontrol.csv` and `drinkpulse-backup-2026-06-12.json` (real drink history) out of the repo |
| S11 | [L] | **Done 2026-12-05 (quick 261205-9xc).** Owner decision variant B: one shared percent helper (DesignSystem/DPPercent.swift), round to nearest-even plus a guard on the shared limit rule; R13 wording acked unchanged. Was: Unify the percent rule: hero arc rounds (114 %), gauge rows truncate (113 %); ack R13 wording |
| S12 | [L] | **Done 2026-12-04 (quick 261205-9xd).** Owner decision: no ADR, DEVLOG 2026-11-29 16:55 is the record; pop-to-root code in TabReselect stays as is. Was: ADR for hiding the tab bar on pushed screens (HIG deviation); keep or remove pop-to-root code in `TabReselect` |
| S13 | [L] | **Done 2026-12-04 (quick 261205-9xd).** Local branch deleted with git branch -D (was 03fc1fb6, owner decision, nothing pushed). Was: Delete branch `trial/swiftui-tabview` |
| S14 | [L] | **Skipped 2026-12-05 (owner decision, not to be done).** Was: File the cancelled-swipe Back button bug with Feedback Assistant |

## M

| ID | Pri | Item |
|----|-----|------|
| M1 | [I] | **Done 2026-12-05 (quick 261205-fjy).** `DeleteAllData` helper: Health samples first (`HealthService.removeAllSamples`), one do/catch with per-object deletes and a single `save()`, rollback on failure, `RecoveredStores` cleared only after the save; error alert and Health-failure warning; unit tests plus `DeleteAllDataUITests` (3 tests, both alerts driven by `-dp_uitest_deleteall_failure`, added 2026-12-05 together with a fix for a History crash on detached events, see DEVLOG). Unit run 1176/1176 green (owner choice instead of the full suite). Was: Delete all data: remove HealthKit samples first, `do/catch` instead of `try?`, clear `RecoveredStores` only after the delete commits; unit + UI test (`DataSection.swift:206-221`) |
| M2 | [I] | **Done 2026-12-05 (gsd-fast).** `drinkpulse/PrivacyInfo.xcprivacy`: UserDefaults CA92.1 plus File Timestamp DDA9.1 (audit found `StoreBootstrap.trimRecoveredStores` reads `contentModificationDate` in Release); no tracking, no collected data; clean build, manifest in the simulator app bundle. Was: `PrivacyInfo.xcprivacy` with UserDefaults (CA92.1) and a required-reason API audit (raised) |
| M3 | [I] | **Done 2026-12-06 (quick 261206-jaa).** Owner approved Fix A after a Foundation run on macOS 27.2: `Calendar.days(in:)` normalises each step to the start of day, so zones where DST skips midnight (America/Santiago, America/Havana) keep one start of day per calendar day and the last day of a range is no longer dropped; Insights `monthlyBuckets` iterates `days(in:)` (Fix B, one day-iteration rule). Santiago and Havana `CalendarDaysTests` (red before the fix), Insights Year/All Time bucket guards and a Dashboard Santiago guard; scoped run on the iPhone 18 Pro simulator, full suite not run (proposed with M4). Was: DST-at-midnight in `Calendar.days(in:)`: proposal, owner hand-verification, midnight-skip test; Domain change, full suite (raised) |
| M4 | [I] | Full test suite, coverage report, the unrun plan 0044 gate classes |
| M5 | [I] | Owner device session: plans 0042–0048, History header, tab bar VoiceOver during fade-in, CHK-00/01/02/10, Settings AX5 picker exemption |
| M6 | [I] | **Done 2026-12-06 (quick 261206-k7q).** Cause (raw x key 816476400 s of merged Area+Line marks) was fixed by `3a885bae` (plan 11-19, G05); diagnosis in `.planning/debug/m6-insights-chart-voiceover-large-number.md`. The raw-key UI regression now covers Week, Month, Year and All, both charts, and label, identifier and value (`InsightsChartAccessibilityUITests`). Side findings fixed: future slots hidden from VoiceOver and the Audio Graph (B1, owner decision), weekday `Chart` labelled "Average per weekday" (B2), one value formatter and a unit-aware Audio Graph y axis in display units (B3; locale-aware formatting deferred to `.planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md`). Spoken-output proof stays with M5 (CHK-01/02). Was: OBS-A: VoiceOver reads ~816 million on Insights chart points (raised) |
| M7 | [L] | **Done 2026-12-05 (quick 261205-twe).** Owner decisions: keep the ±1 % band, inclusive, reading "0%" with the equal symbol (a); an empty compared previous total reads "No drinks in previous <period>" with no percent and no symbol (b); the running period compares the same number of elapsed days with the previous one (c). Was: Insights trend semantics: ±1 % threshold, empty previous period, partial current period (raised) |
| M8 | [L] | Design-system name and WCAG test for `dpSecondaryText`; Increase Contrast variants for accent and risk colours (raised) |
| M9 | [L] | **Done 2026-12-05 (quick 261205-twf).** Owner decision, option C: tapping the Dashboard guideline alert card does nothing; the card stays informational and non-tappable, as it already was. No code change, docs-only closure. Was: Guideline alert card tap action |
| M10 | [L] | **Tried and reverted 2026-12-05 (quick 261205-fjz).** `parallelizable = "YES"` for `drinkpulseUITests` (Xcode default clone count) was committed, then the full parallel UI run (250 tests: 220 passed, 12 failed, 18 skipped) had two tests that fail only in parallel (`DeleteAllDataUITests`: lost connection to the app; `ReminderSettingsUITests.test_reminderToggle_revealsAndHidesTimeRow`), so by the owner rule "nothing breaks" the scheme line was removed again. Reopen only after those parallel-only failures are understood. Was: Parallel UI tests |
| M11 | [L] | History list filtering |
| M12 | [L] | Name autocomplete scoped by drink category and ABV |
| M13 | [L] | **Done 2026-12-05 (gsd-fast, owner variant A).** `git.branching_strategy: milestone`, `git.base_branch: main` in the local gitignored `.planning/config.json`; push `main` before a new milestone (branch forks off `origin/main`). Was: Branch-per-milestone workflow in GSD config (raised) |

## L

| ID | Pri | Item |
|----|-----|------|
| L1 | [I] | Store recovery: allowlist of recovery errors, user notice, restore from `RecoveredStores/`, OBS-C (missing profile spinner), onboarding flag |
| L2 | [I] | `HealthWriteHooks`: replace fire-and-forget `try? save` (`Services/HealthWriteHooks.swift:15,24`); needs an interleaved update/remove test (raised) |
| L3 | [I] | Failing / flaky UI tests: `HistoryInteractionUITests`, `ExportUITests`, History calendar and Today dark audits; cause unknown (raised). Added 2026-12-05 by owner decision (from the M10 full UI run, failing when run alone): `SettingsAccessibilityAuditUITests` (3 variants, contrast on `none#type=nil`, also fails before M1 at dbec0ecd), `AddDrinkTypeListUITests.test_step1_showsSections_andNoRecent_whenNoHistory`, `EditDrinkAccessibilityAuditUITests` dark (contrast on Price) and ax5 (Volume clipped) |
| L4 | [I] | Dashboard flash after Add Drink dismissal (device only, cause unknown) (raised). Closed 2027-01-02: not seen since the native UI, confirmed by the owner; the cause was never measured |
| L5 | [L] | Deferred Phase 09 findings WR-01..04, IN-01..04 (raised) |
| L6 | [L] | Performance: full-table fetches in import / sweep / view models, `seriesData` recomputed while scrubbing; measure first (raised) |
| L7 | [L] | Multi-currency spend (spend is not displayed anywhere yet) |
| L8 | [L] | Domain coverage to 100 % (decide on `SchemaVN` in the denominator first) (raised) |
| L9 | [L] | BAC |
| L10 | [L] | CloudKit sync (one-way step; `SchemaV1` has `@Attribute(.unique)`) |
| L11 | [L] | Apple Watch (depends on CloudKit) |

## Execution grouping (owner-agreed 2026-12-05)

How the remaining open S and M items are to be run. S10 and S14 are skipped (owner decision
2026-12-05) and are not part of any group. L items still need their own plans or milestones.

Rationale: token cost is driven mostly by the number of cold-started agents (each one reads
AGENTS.md, STATE, ROADMAP and the task files). `gsd-fast` runs inline with no agents, a quick batch
costs a planner plus an executor (plus a verifier) per item, and a phase only pays off when items share
context (one research and one planner for several items).

### Group 1: `gsd-fast`, one session, one after another

1. **M13**: branch-per-milestone workflow in the GSD config (config only, no build).
2. **M2**: `PrivacyInfo.xcprivacy` with UserDefaults (CA92.1) plus the required-reason API audit
   (one new file, Apple documentation check, clean build with zero warnings).

### Group 2: `gsd-quick-batch`

- **M1**: **Done 2026-12-05 (quick 261205-fjy).** Delete all data (HealthKit samples first, `do/catch`,
  clear `RecoveredStores` after the commit); unit + UI test.
- **M10**: parallel UI tests. Tried and reverted 2026-12-05 (quick 261205-fjz): two tests fail only in parallel.
- **M7**: **Done 2026-12-05 (quick 261205-twe).** Insights trend semantics: band kept and shown as "0%", empty previous reads "No drinks in previous <period>", running period compares the same elapsed days.
- **M9**: guideline alert card tap action. **Done 2026-12-05 (quick 261205-twf).** Owner chose option C (no action), docs-only closure.

Run M1 + M10 first; add M7 to the same or a second batch once decided (M9 is closed). Batch items must not
run UI tests on the simulator at the same time: one UI class per run, as in batch 261205-9xa.

### Group 3: one phase, "Search and suggestions"

- **M11**: History list filtering.
- **M12**: name autocomplete scoped by drink category and ABV.

Both query drink history by name, category and ABV: one research, one planner, one shared UI-SPEC.

### Outside the groups

- **M3**: **Done 2026-12-06 (quick 261206-jaa).** DST at midnight in `Calendar.days(in:)`: each step
  normalised to the start of day (owner-approved), Insights `monthlyBuckets` uses `days(in:)`; full suite proposed with M4.
- **M6** (VoiceOver reads ~816 million on Insights chart points): **Done 2026-12-06 (quick
  261206-k7q).** Cause fixed by `3a885bae` (plan 11-19, G05); the regression now covers all periods
  and `value`; side findings B1 to B3 fixed (future slots hidden, weekday chart labelled, shared
  formatter and unit-aware Audio Graph axis). Spoken proof stays with M5 (CHK-01/02).
- **M8** (`dpSecondaryText` naming, WCAG test, Increase Contrast variants): its own accessibility
  phase; cross-cutting, unrelated to M11/M12.
- **M4** (full suite + coverage) and **M5** (owner device session): owner actions. Run M4 once,
  after the batch and the phase.

### Remaining after 2026-12-05

Done and pushed (`origin/main` d1df8393): group 1 (M13, M2) and M1. M10 was tried and reverted. M9 closed 2026-12-05 (quick 261205-twf): owner chose option C, no action.

| Order | Item | How | Blocked on |
|-------|------|-----|------------|
| 1 | M7 Insights trend semantics | **Done 2026-12-05 (quick 261205-twe)** | n/a |
| 2 | M11 History list filtering + M12 name autocomplete | one phase "Search and suggestions" (group 3) | nothing |
| 3 | M3 DST at midnight in `Calendar.days(in:)` | **Done 2026-12-06 (quick 261206-jaa)** | n/a |
| 3 | M6 VoiceOver reads ~816 million on Insights chart points | **Done 2026-12-06 (quick 261206-k7q)**; spoken proof in M5 | n/a |
| 3 | M8 `dpSecondaryText` naming, WCAG test, Increase Contrast | own accessibility phase | nothing |
| 4 | M4 full suite + coverage, plan 0044 gate classes | owner action, once, after the batch and the phase | owner |
| 4 | M5 device session | owner action | owner |
| opt. | M10 parallel UI tests, retry | re-enable `parallelizable`, one full parallel UI run | `ReminderSettingsUITests` toggle failure still unexplained; the `DeleteAllDataUITests` one likely fixed by `ConsumptionEvent.isDetached` |

Known failing UI tests are tracked in L3 (serial failures from the M10 run added 2026-12-05).
