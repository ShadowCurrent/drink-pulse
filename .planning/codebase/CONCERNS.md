---
last_mapped_commit: e8c676a0e51bc7398fe339dec5c2a73cb865fe92
last_mapped_at: 2026-12-22
---
# Codebase Concerns

**Analysis Date:** 2026-12-22

Method: static reading of the working tree on branch `gsd/v1.5-reliability-hardening`. No build, test run or device check was made. Statements marked "unverified" were not proven. Paths are relative to the repository root.

## AGENTS.md Rule Check

| Rule | Result | Evidence |
|------|--------|----------|
| 300-line file limit | Pass | Largest Swift files are 298 lines: `drinkpulse/UITestSeed.swift`, `drinkpulseTests/Domain/Persistence/RecordDeduplicatorTests.swift` |
| No force-unwraps / `try!` in production | Pass | `try!` appears in preview code and preview data. The only `!` unwraps found are in `drinkpulse/Features/Dashboard/DashboardView+Previews.swift:19,22` (search was pattern-based) |
| No `print` | Pass | No match in `drinkpulse/` |
| No PII or health values in logs | Pass | Sampled `Logger` calls log counts, durations, Bools and error types. `error.localizedDescription` interpolations carry no `.public` override |
| No network, no third-party SDK | Pass | Only `openURL`/`Link`/`mailto` hand-offs, e.g. `drinkpulse/Features/Shell/SupportLinks.swift` |
| CloudKit-safe models | Pass for the live schema | No `.unique` in `drinkpulse/Domain/*.swift`. `drinkpulse/Domain/Persistence/Schemas/SchemaV1.swift:17` keeps it as a historical snapshot |
| Frozen schema versions | Pass with a caveat | V1-V4 are snapshots. `SchemaV5` points at the live classes (`drinkpulse/Domain/Persistence/Schemas/SchemaV5.swift`), see Fragile Areas |
| Errors not swallowed with uncommented `try?` | Partial fail | See "Silent `try?`" under Tech Debt |

## Tech Debt

**No value validation on import (highest priority):**
- **Resolved 2026-12-22 for new imports** (quick 261222-i7l, `ImportValidation`). Values stored earlier no longer crash the app (quick 261222-iza).
- Issue: Both importers put file values straight into the store. `DataImporter` checks only the bundle version and category. `DrinkControlImporter` checks only that the fields parse and `count >= 1`. `Double("nan")`, `Double("inf")`, `1e300` and negative numbers all parse. JSON `quantity`, `volumeMl`, `abv`, `bodyWeightKg`, `weeklyGoalGrams` and `abvPrecisionPermille` are not range-checked.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift:42-86`, `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift:65-79`, `drinkpulse/Domain/DataTransfer/ProfileRecord.swift:30-40`
- Impact: Wrong totals, and possible crashes (see Known Bugs).
- Fix approach: One domain validator (finite, volume > 0 and bounded, ABV 0...1, quantity >= 1, precision step >= 1) used by both importers. Count rejected rows in `failed`. Add tests; no `nan`/`inf`/negative import case was found in `drinkpulseTests/Domain/DataTransfer/`.

**Imported drinks never reach Apple Health:**
- Issue: `HealthWriteHooks.write`/`update` are called from Add Drink, Edit and Log Again only. Import inserts new events, and overwrites existing ones by last-write-wins, without any Health call. Backfill is offered only when the toggle is turned on.
- Files: `drinkpulse/Features/Settings/Components/DataSection.swift:150-185`, `drinkpulse/Domain/DataTransfer/DataImporter.swift:45-86`, `drinkpulse/Features/Settings/Components/HealthSection.swift:80-90`
- Impact: With the toggle already on, Health misses imported drinks and keeps the old amount for updated ones.
- Fix approach: Return the inserted and updated events from the importers, then backfill or update them when `HealthWriteHooks.isEnabled`. Fits Phase 16 (Apple Health write reliability).

**Delete and edit leave Health samples while the toggle is off:**
- Issue: `HealthWriteHooks.remove` and `update` return early when the toggle is off. The doc comment on `EventActions.delete` says it "always removes its Apple Health sample". Delete All Data does ignore the toggle.
- Files: `drinkpulse/Services/HealthWriteHooks.swift:20-36`, `drinkpulse/Features/History/EventActions.swift:35-42`, `drinkpulse/Services/HealthService.swift` (`removeAllSamples`)
- Impact: A drink deleted or changed after opting out stays in Health with its old value.
- Note: The no-op is recorded in `docs/plans/0036-apple-health-write-back/execution.md:472`. ADR-0011 does not discuss it.
- Fix approach: Ask the owner. Either remove samples regardless of the toggle, or correct the comment and record the behaviour.

**Fire-and-forget saves after Health writes (known, Phase 16):**
- Issue: `try? context.save()` can lose `healthKitUUID` silently.
- Files: `drinkpulse/Services/HealthWriteHooks.swift:15,24`
- Impact: Low for duplicates, because the sample is found again by `dp_event_uuid`. The failure is invisible.
- Fix approach: Catch and log by category, as in Phase 16 of `.planning/ROADMAP.md`.

**Silent `try?` on fetch and save:**
- Issue: A failed duplicate-check fetch in an importer is treated as an empty store, so a re-import would duplicate records. Profile saves are dropped silently. No comment justifies either, against the AGENTS.md error rule.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift:30,122`, `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift:20`, `drinkpulse/Domain/Persistence/UserProfileStore.swift:12,17`
- Fix approach: Make the importers throw on fetch failure. Log profile save failures.

**Import does not save explicitly:**
- Issue: Both importers insert and return "imported N" without `context.save()`, relying on autosave.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift:96`, `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift:47`
- Impact: A later save failure is not reported to the user. A partial import has no rollback.
- Fix approach: Save once, roll back and report on failure, as `drinkpulse/Features/Settings/DeleteAllData.swift` does.

**Test hooks spread through production views:**
- Issue: `UITestSeed` is consulted in the app entry, shell, Settings, motion helpers and service factories. Release builds rely on a stub with the same API.
- Files: `drinkpulse/UITestSeed.swift`, `drinkpulse/UITestSeed+*.swift`, `drinkpulse/Features/Shell/RootShellView.swift:17-75,235-252`, `drinkpulse/Services/HealthService.swift:24`
- Impact: Every new hook needs a matching Release stub. `UITestSeed.swift` is 2 lines under the limit, so split it before adding a hook.
- Fix approach: Add hooks in `UITestSeed+<Area>.swift` extensions.

**Documentation drift:**
- `AGENTS.md` (CloudKit/HealthKit rule) names a `dietaryAlcohol` write. `docs/decisions/0011-health-write-back-and-device-local-sample-identity.md` states that type does not exist; the code writes `numberOfAlcoholicBeverages` (`drinkpulse/Services/HealthKitAdapter.swift:6`).
- ADR-0010 says live Settings edits do not bump `modifiedDate`; `drinkpulse/Features/Settings/UserProfile+TouchingBinding.swift:13` now does. ADRs are frozen, so record this elsewhere.
- `.claude/context/open-questions.md` still lists two test files over 300 lines (none is now) and "when does the native UI port start" for plan 0040.

## Known Bugs

All are found by code reading and are unverified at runtime.

**Imported extreme values can crash the app on every launch:**
- **Resolved 2026-12-22 for new imports** (quick 261222-i7l, `ImportValidation`). Values stored earlier no longer crash the app (quick 261222-iza).
- Symptoms: Swift `Int(Double)` traps on infinity, NaN or an out-of-range value.
- Files: `drinkpulse/Features/Dashboard/DashboardViewModel.swift:57` (shown at `drinkpulse/Features/Dashboard/DashboardView.swift:23`), `drinkpulse/Features/Insights/InsightsViewModel+HealthMetrics.swift:17`
- Trigger: Import a CSV or backup with volume `inf` or `1e300` dated today (Today tab) or inside an Insights period. The value is persisted, so the crash repeats.
- Workaround: None in the app, apart from reinstalling.
- How SwiftData persists NaN was not checked.

**Backup with `abvPrecisionPermille` 0 can trap in Add Drink:**
- **Resolved 2026-12-22 for new imports** (quick 261222-i7l, `ImportValidation`). Values stored earlier no longer crash the app (quick 261222-iza).
- Symptoms: `stride(from:through:by:)` requires a non-zero step.
- Files: `drinkpulse/Features/AddDrink/DrinkTypePreset.swift:63-64`, `drinkpulse/Features/AddDrink/DrinkDetailInputView.swift:55`
- Trigger: Restore an edited backup with that profile value, then open Add Drink step 2.

**Today and Insights use different kcal factors:**
- **Resolved 2026-12-24:** 7 kcal/g everywhere (`AlcoholUnit.kcalPerGram`), owner decision, documented in `docs/domain.md`.
- Symptoms: The same drinks give different calories: 7.1 kcal/g on Today, 7 kcal/g in Insights (about 1.4% apart).
- Files: `drinkpulse/Features/Dashboard/DashboardViewModel.swift:57`, `drinkpulse/Features/Insights/InsightsViewModel+HealthMetrics.swift:17`
- Trigger: Compare Today with an Insights period that holds only today's drinks.
- Fix approach: One constant in `drinkpulse/Domain/`, documented in `docs/domain.md`. This is a calculation change, so flag it to the owner first.

**Failing or flaky UI tests (tracked as L3 in `.planning/AUDIT-BACKLOG-2026-11-30.md`):**
- Settings and Edit Drink accessibility audits, `AddDrinkTypeListUITests` and others, as of 2026-12-05. Current state unverified.

## Release Blockers (already tracked)

**Placeholder support address:**
- `support@example.invalid` in `drinkpulse/Features/Shell/SupportLinks.swift:12-14`. "Email the Developer" on the store-failure screen cannot deliver.

**App Store ID not set:**
- `appStoreID: nil` in `drinkpulse/Features/Shell/SupportLinks.swift:14`. "Check for update" stays hidden, including for a store written by a newer build.

**Privacy manifest reason code:**
- Recheck `DDA9.1` in `drinkpulse/PrivacyInfo.xcprivacy` against the current uses of file attributes (`drinkpulse/Domain/Persistence/BuildIdentity.swift:19`), as noted in `.claude/context/open-questions.md`.

## Security Considerations

**Sensitive exports:**
- Risk: JSON backups and "Save a copy" store files hold full history in clear form.
- Files: `drinkpulse/Domain/DataTransfer/BackupDocument.swift`, `drinkpulse/Domain/Persistence/StoreCopyExport.swift`
- Current mitigation: A privacy note in Settings; temporary copies get file protection and `cleanUp`.
- Recommendations: Check that temporary copies are also removed after an app kill (only the system temp purge was seen; unverified).

**Untrusted import files:**
- Risk: Crash or corrupted data, see Tech Debt. The whole file is also read into memory on the main actor with no size limit.
- Files: `drinkpulse/Features/Settings/Components/DataSection.swift:150-175`

## Performance Bottlenecks

None is measured. Backlog L6 and `.claude/context/open-questions.md` cover part of this.

**Unbounded queries and main-actor recomputation:**
- Problem: Today and Insights load every event and filter it in several computed properties per body pass.
- Files: `drinkpulse/Features/Dashboard/DashboardView.swift:10`, `drinkpulse/Features/Dashboard/DashboardViewModel.swift:47-100`, `drinkpulse/Features/Insights/InsightsView.swift:14`
- Improvement path: Date-bounded descriptors; compute once per data change. The `consumptionDate` index is planned as Phase 17.

**Full-table fetch per logged drink and at launch:**
- Problem: `ensureUniqueIdentity` fetches all events to check one UUID. `sweep` fetches all events, templates and profiles.
- Files: `drinkpulse/Domain/Persistence/RecordDeduplicator.swift:47-53`, `drinkpulse/Features/Shell/ShellStartup.swift:16`
- Improvement path: Fetch with a `uuid` predicate and `fetchCount`.

**Import is O(rows x existing events):**
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift:101-111`, `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift:27-34`
- Improvement path: Build a set of duplicate keys once.

**History search on device:**
- Matches in memory per keystroke; `matches` is computed and mapped repeatedly in `body` (`drinkpulse/Features/History/HistorySearchResultsQueryView.swift:41-81`). Device timing is an open question.

## Fragile Areas

**Schema versioning:**
- Files: `drinkpulse/Domain/ConsumptionEvent.swift`, `drinkpulse/Domain/UserProfile.swift`, `drinkpulse/Domain/DrinkTemplate.swift`, `drinkpulse/Domain/Persistence/Schemas/`, `drinkpulse/Domain/Persistence/MigrationPlan.swift`
- Why fragile: `SchemaV5` references the live classes, so any stored-property edit silently changes a shipped version's hash.
- Safe modification: Snapshot V5 first, add V6 and a stage, never edit in place.
- Test coverage: Migration and hash-guard tests exist in `drinkpulseTests/Domain/Persistence/`. The golden V5 digest is not yet compared on the device.

**Store open, backup and rollback pipeline:**
- Files: `drinkpulse/Domain/Persistence/StoreOpenCoordinator*.swift`, `StoreRollback.swift`, `PreMigrationBackup.swift`, `StoreProbe.swift`
- Why fragile: Moves and copies real user files; depends on measured iOS 27.2 error shapes. Probe and permission behaviour on a device is unverified.
- Safe modification: Follow `docs/decisions/0017-store-recovery-safety-net.md`; inject `StoreFileOps` in tests.

**UIKit bridges:**
- Files: `drinkpulse/Features/Shell/` (tab bar, `TabReselect.swift`, `TabBarVisibility.swift`), `drinkpulse/Features/History/Header/`
- Why fragile: Depends on view-controller hierarchy and transition behaviour that can change with each iOS release. Some branches cannot be UI-tested.
- Safe modification: Recheck on every new iOS (ADR-0014, ADR-0015, ADR-0016). Do not extend UIKit without approval.

**iPad is built but not designed:**
- Files: `drinkpulse.xcodeproj` (`TARGETED_DEVICE_FAMILY = "1,2"`), `drinkpulse/Info.plist` (multiple scenes enabled, iPad orientations)
- Why fragile: AGENTS.md puts iPad later, and ADR-0014 did not examine the regular-width tab bar. iPad layout and multi-window behaviour are unverified.
- Safe modification: Ask the owner whether 1.0 ships for iPad.

## Scaling Limits

**History size:**
- Current capacity: Not measured.
- Limit: The queries and fetches under Performance grow linearly; import grows quadratically.
- Scaling path: Predicates, fetch limits and the Phase 17 index.

**Recovery snapshots:**
- Folders under `Application Support/RecoveredStores/` are deliberately not trimmed by count (ADR-0017). Restore and visibility are Phase 15.

## Dependencies at Risk

**Third-party packages:** Not detected. The risk is Apple platform behaviour: the workarounds in `drinkpulse/Features/History/Header/` and the XCUIAutomation second-launch defect (FB25692723) that keeps UI tests on XCTest. Recheck both on each new Xcode and iOS.

## Missing Critical Features

**Restore from recovery snapshots (planned, Phase 15):**
- Problem: A rolled-back or moved store is kept but the app offers no restore or notice.
- Blocks: User self-recovery.

**CI pipeline:**
- Problem: No `.github/` or other CI configuration. Zero-warning, test, coverage and file-size gates are manual.
- Blocks: Automatic enforcement of the AGENTS.md gates.

**Sync and BAC:** Out of current scope (backlog L9, L10). Not defects.

## Test Coverage Gaps

**Invalid import input:**
- **Resolved 2026-12-22 for new imports** (quick 261222-i7l, `ImportValidation`). Values stored earlier no longer crash the app (quick 261222-iza).
- What's not tested: Non-finite, negative, huge or out-of-range values (no such case found).
- Files: `drinkpulse/Domain/DataTransfer/`
- Risk: Crash loop or corrupted totals.
- Priority: High

**Health consistency with the toggle off and after import:**
- What's not tested: `remove`/`update` with the toggle off after a sample was written; Health state after import. `drinkpulseTests/Services/HealthWriteHooksTests.swift` covers removal when enabled.
- Files: `drinkpulse/Services/HealthWriteHooks.swift`, `drinkpulse/Features/Settings/Components/DataSection.swift`
- Risk: Health and the app diverge.
- Priority: Medium

**Coverage figures and accessibility audit:**
- What's not tested: Current coverage was not measured. `drinkpulseUITests/Features/Shell/AccessibilityAuditUITests.swift` is skipped unless `DP_RUN_A11Y_AUDIT=1`.
- Priority: Medium

**Device-only behaviour:**
- What's not tested: VoiceOver escape gesture, tab bar reveal, Large Content Viewer, store probes (see `.claude/context/open-questions.md`).
- Priority: Medium

---

*Concerns audit: 2026-12-22*
