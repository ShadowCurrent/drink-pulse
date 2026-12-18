---
last_mapped_commit: d8b14cf15044e792ad5292ab1e29375c0d4537d4
last_mapped_at: 2026-12-18
---
# Codebase Concerns

**Analysis Date:** 2026-12-18

## Tech Debt

**Silent `try?` on persistence saves and fetches (about 15 call sites):**
- Issue: Saves and fetches swallow errors and fall back to empty arrays, counts or no-op. Some are commented as ignorable; most are not.
- Files: `drinkpulse/Services/HealthWriteHooks.swift` (lines 15, 24: `try? context.save()` after the HealthKit call), `drinkpulse/Domain/Persistence/UserProfileStore.swift` (lines 12, 17: `try? context.save()`), `drinkpulse/Features/Shell/RootShellView.swift` (lines 247, 251, `deleteProfileMidSessionIfUITest`), `drinkpulse/Features/Shell/ShellStartup.swift` (line 25, UI-test seed count), `drinkpulse/Domain/DataTransfer/DataImporter.swift` (lines 30, 122: existing-row fetches), `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift` (line 20), `drinkpulse/Features/Settings/Components/HealthSection.swift` (line 106)
- Impact: A failed save leaves in-memory state diverged from disk with no user feedback. An importer whose existing-row fetch fails treats the store as empty and can create duplicates.
- Fix approach: Replace with `do/catch` that logs a category (no values) and surfaces an error where the write is user-initiated. For importers, abort on fetch failure rather than assume an empty set. Fetch failures in the profile and de-dup path are now logged through `PersistenceFetch` (quick 261130-e6q), so the remaining gap is the save path and the importers (`.planning` record: `docs/` open-questions "Deduplication tie-break and fetch failures").

**Profile fetch failure inserts a default profile that can win de-dup:**
- Issue: `UserProfileStore.fetchOrCreate` inserts a new `UserProfile` with `modifiedDate` set to now when the fetch yields nothing. `deduplicated` keeps the latest `modifiedDate`, so the default can replace the user's real profile on the next de-dup.
- Files: `drinkpulse/Domain/Persistence/UserProfileStore.swift` (lines 8 to 19, 27 to 44)
- Impact: Silent loss of profile settings (weight, sex, guideline, unit system) after a transient fetch failure.
- Fix approach: Do not insert when the fetch failed; surface the error. Recorded by the owner as open (`.claude/context/open-questions.md`, quick 261130-e6q item b).

**Duplicated fetch-or-create and dedupe logic:**
- Issue: Profile singleton logic lives in `UserProfileStore`, while `RootShellView.deleteProfileMidSessionIfUITest` (lines 245 to 253) and the importers repeat fetch and delete loops by hand.
- Files: `drinkpulse/Domain/Persistence/UserProfileStore.swift`, `drinkpulse/Features/Shell/RootShellView.swift`, `drinkpulse/Domain/DataTransfer/DataImporter.swift`
- Impact: Divergent handling of duplicates; future schema changes must touch several places.
- Fix approach: Route all profile access through `UserProfileStore`. The `RootShellView` copy is UI-test only and can move to a test helper.

**Equal-timestamp tie in de-dup is not deterministic:**
- Issue: `RecordDeduplicator` keeps the existing record on an equal `modifiedDate` (`record.modifiedDate > current.modifiedDate`, line 31), so the survivor depends on fetch order.
- Files: `drinkpulse/Domain/Persistence/RecordDeduplicator.swift` (line 31), `drinkpulse/Domain/Persistence/UserProfileStore.swift` (`max(by:)`)
- Impact: With CloudKit sync on, two devices can keep different copies of an equal-stamp pair and both deletes can sync, removing both. Sync must not be enabled before a deterministic tie-break exists.
- Fix approach: Add a stable tie-break (for example `uuid` string order) and tests. Owner decision pending (`.claude/context/open-questions.md`, quick 261130-e6q item a).

**Export temp file left on disk:**
- Issue: `BackupExport.writeTempFile()` writes the full health history JSON to `FileManager.default.temporaryDirectory` under a predictable name (`drinkpulse-backup-<date>.json`) and never removes it.
- Files: `drinkpulse/Domain/DataTransfer/BackupExport.swift` (lines 34 to 37)
- Impact: Full user history persists in the temp directory after export, against the rule that export files are never cached.
- Fix approach: Delete the temp file after the share sheet completes, or write to a per-export folder that is removed on dismissal.

**Pre-decided singleton relies on `@Attribute(.unique)` in a frozen schema:**
- Issue: `SchemaV1` declares `@Attribute(.unique) private(set) var id` (line 17). The live models do not use `.unique` (grep finds no other occurrence), so uniqueness is maintained only by de-dup code.
- Files: `drinkpulse/Domain/Persistence/Schemas/SchemaV1.swift` (line 17), `drinkpulse/Domain/Persistence/UserProfileStore.swift`
- Impact: Under CloudKit sync, two devices can each create a profile; the LWW de-dup then decides which edit survives.
- Fix approach: Keep the live shape CloudKit-safe; document LWW de-dup as the contract. Any shape change needs a new `VersionedSchema`, never an in-place edit (AGENTS.md).

**Fire-and-forget HealthKit tasks ignore save failures:**
- Issue: `HealthWriteHooks.write` and `update` return an unstructured `Task` that awaits the HealthKit call and then calls `try? context.save()`. The enum is `@MainActor`, so the task runs on the main actor, but nothing awaits or reports the save result, and a failed save is dropped.
- Files: `drinkpulse/Services/HealthWriteHooks.swift` (lines 11 to 26)
- Impact: A HealthKit sample written without its local `healthKitUUID` saved (or the reverse) leaves the two stores out of step with no error. Strict-concurrency isolation is not the problem here.
- Fix approach: Log the save failure category and retry or surface it; keep the write and the `healthKitUUID` update in one save.

**Locale-blind number formatting (owner decision pending):**
- Issue: `AlcoholUnit.formattedValue` and about 33 other `String(format:)` call sites in about 18 production files ignore the user's locale, so Polish and German users see "2.5".
- Files: `drinkpulse/Domain/AlcoholUnit.swift` (line 42, `formattedValue`), `drinkpulse/Features/Insights/InsightsViewModel+Formatting.swift` (line 7); the other call sites are listed in `.planning/todos/pending/2026-12-06-app-wide-locale-aware-number-formatting.md` (recorded, not re-counted in this run)
- Impact: Inconsistent number display across locales; a Domain formatting change needs 100% Domain coverage and UI test updates.
- Fix approach: Owner decision first (`.claude/context/open-questions.md`, "Locale-aware number formatting").

**Oversized files near the 300-line ceiling:**
- Issue: Production Swift files are all under 300 lines, but several sit at 200 to 293 lines. Largest: `drinkpulse/UITestSeed.swift` (293), `drinkpulse/Features/Shell/RootShellView.swift` (263), `drinkpulse/Services/HealthService.swift` (218), `drinkpulse/UITestSeed+Fixtures.swift` (212), `drinkpulse/Features/Settings/Components/DataSection.swift` (206), `drinkpulse/Features/Insights/InsightsViewModel.swift` (204). Test file `drinkpulseTests/Domain/Persistence/RecordDeduplicatorTests.swift` is at 298.
- Impact: The next feature edit in these files will breach the limit.
- Fix approach: Split by responsibility per AGENTS.md. Example: move `deleteProfileMidSessionIfUITest` and the warm-tap helpers out of `RootShellView.swift`; move seed fixtures out of `UITestSeed.swift`.

**Preview helpers create `try!` containers:**
- Issue: Many previews and preview helpers build an in-memory `ModelContainer` with `try!`.
- Files: `drinkpulse/Features/Settings/SettingsView.swift` (lines 57, 68, 80), `drinkpulse/Features/Settings/Components/HealthSection.swift` (line 112), `drinkpulse/Features/Settings/Components/DataSection.swift` (line 199), `drinkpulse/Features/Settings/Components/DeleteAllDataSection.swift` (line 90), `drinkpulse/Features/AddDrink/DrinkTypeListView.swift` (line 101), `drinkpulse/Features/AddDrink/Components/HistoryMatchesSection.swift` (line 62), `drinkpulse/Features/History/EditEventView.swift` (line 202), `drinkpulse/Features/Shell/RootShellView.swift` (line 257)
- Impact: None in production. AGENTS.md allows `try!` only in previews and tests, so this is compliant; it only adds repetition.
- Fix approach: One shared preview container helper.

## Known Bugs

**Settings shows an endless spinner without a profile (OBS-C):**
- Symptoms: Settings shows only a `ProgressView` when no `UserProfile` exists, so a missing profile looks like loading and offers no way out.
- Files: `drinkpulse/Features/Settings/SettingsView.swift` (lines 9 to 16)
- Trigger: A store with events but no profile. Reachability by a real user is not established (ties to the store recovery item below).
- Workaround: None in-app. Owner decision pending (`.claude/context/open-questions.md`, OBS-C).

**Dashboard whole-screen flicker after Add Drink dismissal and tab change (D1):**
- Symptoms: The whole screen flickers for about a second after Add Drink is dismissed and the user switches tabs, reported on an iPhone 15 Pro Max (iOS 27), light and dark. The same area had an intermittent iOS 27 simulator crash in `glassEffect`.
- Files: Dashboard and Insights screens with `glassEffect` cards (`drinkpulse/Features/Dashboard/`, `drinkpulse/Features/Insights/`); cause not located.
- Trigger: Add Drink sheet dismissed, then a tab switch. Simulator evidence only; flicker never measured.
- Workaround: None. Recorded as deferred to a todo (`.claude/context/open-questions.md`, "Dashboard flash"; the simulator-only evidence is in the diagnosis branches).

**Decode failures show one generic message:**
- Symptoms: Any decode failure in an import shows "The file could not be read. It may be corrupted or in an unsupported format." with no detail, so a damaged file and a file with an unexpected field shape look the same. An unsupported version number has its own message (`ImportError.unsupportedVersion`).
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift` (lines 17 to 20), `drinkpulse/Domain/DataTransfer/ImportError.swift` (lines 11 to 12), `drinkpulse/Features/Settings/Components/DataSection.swift` (lines 154 to 155)
- Trigger: Import an edited or damaged backup, or one with a changed field shape.
- Workaround: None in-app.

**Unknown drink category rows are counted as failed, with no detail:**
- Symptoms: Events whose `category` raw value is not in `DrinkCategory` are counted as failed; only a string is added to `errors`, and the user sees a count.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift` (lines 35 to 38)
- Trigger: Backup written by a build with a category this build does not know.
- Workaround: None.

**Background-tap test hooks compiled into Debug builds:**
- Symptoms: `RootShellView` routes a notification tap through `UITestNotificationCenter` when test flags are set (`deliverArmedWarmTapIfNeeded`, lines 233 to 240).
- Files: `drinkpulse/Features/Shell/RootShellView.swift` (lines 233 to 240), `drinkpulse/UITestSeed.swift` (`#if DEBUG` at line 6)
- Trigger: `-dp_uitest` launch argument on a Debug build. The Release build uses a stub, so this is not reachable in production. Risk: a Debug build shipped to a tester.
- Workaround: Keep the Release configuration for device testing.

**Recorded UI test failure with no confirmed cause:**
- Symptoms: `InsightsUITests.test_heroCard_holdsHeight_whenSwitchingToAllTimeScope` failed on the pre-10-13 baseline too (`.planning/STATE.md` history, 2026-11-13 entry).
- Files: `drinkpulseUITests/Features/Insights/InsightsUITests.swift`
- Trigger: Switching the Insights scope to All Time.
- Workaround: None; not re-verified in this run.

## Security Considerations

**Full health history in backup files in the repo root:**
- Risk: `drinkpulse-backup-2026-06-12.json`, `drinkpulse-backup-2026-12-05.json` and `drinkcontrol.csv` sit in the repository root with personal consumption data (file modes are owner-only).
- Files: `drinkpulse-backup-2026-06-12.json`, `drinkpulse-backup-2026-12-05.json`, `drinkcontrol.csv` (repo root)
- Current mitigation: `.gitignore` lines 126 to 128 exclude them (`drinkcontrol.csv`, `drinkpulse-backup-*.json`). They are not tracked.
- Recommendations: Move them out of the repository tree and delete copies no longer needed. The `.gitignore` rule only prevents accidental `git add`; it does not stop backup tools, sync clients or indexers that read the folder.

**Export and share of health data:**
- Risk: Export JSON contains the complete event history, notes and profile. It is written to temp storage (see Tech Debt) and shared through the system share sheet.
- Files: `drinkpulse/Domain/DataTransfer/BackupExport.swift`, `drinkpulse/Features/Settings/Components/DataSection.swift`
- Current mitigation: Export is user-initiated; the app makes no network request for it. The Data section footer warns that exports contain health data (quick 261130-e6p).
- Recommendations: Delete temp output after sharing. Logging is limited to counts and categories, which is correct; keep it that way.

**Clipboard copy of support email:**
- Risk: `UIPasteboard.general` is written for the support address (Copy address on the startup error screen). The pasteboard is readable by other apps on iOS.
- Files: `drinkpulse/Services/PasteboardService.swift` (line 17), `drinkpulse/Features/Shell/ContainerLoader.swift` (line 58)
- Current mitigation: Only the support address is copied, not health data.
- Recommendations: Keep it to non-personal strings.

**Store rollback moves user data files aside:**
- Risk: Only the failed-migration rollback moves store, WAL and SHM files into a `RecoveredStores` snapshot (`StoreBootstrap.recoverStore`). A partial failure can leave files there. The earlier automatic move-aside on any open error is gone (ADR-0017, plan 14-01).
- Files: `drinkpulse/Domain/Persistence/StoreBootstrap.swift` (`recoverStore`, lines 60 to 116; `try? fm.removeItem` at lines 102 and 114), `drinkpulse/Domain/Persistence/StoreRollback.swift`, `drinkpulse/Domain/Persistence/RecoveryRetention.swift` (prunes by age and build, not by count)
- Current mitigation: Journal and state file, failed-move rollback that keeps the snapshot if restore fails, explicit `clearRecoveredStores` on Delete All Data.
- Recommendations: Device-level test of an interrupted move-aside (listed under Test Coverage Gaps).

**Release blockers in the support path (placeholders in code):**
- Risk: The support address is a placeholder and the App Store ID is unset, so "Email the developer" and "Check for update" cannot reach the real destinations.
- Files: `drinkpulse/Features/Shell/SupportLinks.swift` (line 11 `placeholderSupportEmail = "support@example.invalid"`, line 13 `appStoreID: nil`; the update link is hidden while it is nil, lines 16 to 18)
- Current mitigation: Check for update is hidden until the ID is set.
- Recommendations: Set both constants before release. Recorded as release blockers in `.claude/context/open-questions.md`.

## Performance Bottlenecks

**Full-table fetches for duplicate checks on import:**
- Problem: Importers load every `ConsumptionEvent` and `DrinkTemplate` into memory and check duplicates by linear scan.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift` (lines 30, 122; `isDuplicate(...in: existing)` at lines 89 to 99), `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift` (line 20)
- Cause: `isDuplicate` compares each incoming record to the full array (linear per record, so quadratic overall).
- Improvement path: Index existing events in a dictionary before the loop, keyed on the match fields, or fetch by a date window.

**Startup diagnostics and store probing on launch:**
- Problem: Launch runs store preflight, schema digest and file size and WAL reads (`StoreProbe`, `CurrentSchemaDigest`, `StoreFileSet`, `QuiescentStoreReader`) before the container opens.
- Files: `drinkpulse/Domain/Persistence/StoreOpenCoordinator+Preflight.swift`, `drinkpulse/Domain/Persistence/StoreProbe.swift`, `drinkpulse/Domain/Persistence/CurrentSchemaDigest.swift`, `drinkpulse/Domain/Persistence/QuiescentStoreReader.swift`
- Cause: Recovery-safety design runs on every launch.
- Improvement path: Measure with Instruments (App Launch template) before changing. Cache the digest per build identity. Launch timing on the owner device was recorded as near container-load time (`.planning/STATE.md`, Phase 10 entry).

**Single-store, in-memory query model:**
- Problem: Several view models and importers materialize all events (`@Query` plus full fetch). Large histories slow History, Insights and the Add Drink history search.
- Files: `drinkpulse/Features/Insights/InsightsViewModel.swift`, `drinkpulse/Domain/DataTransfer/DataImporter.swift`
- Cause: No date-bounded or predicate fetches.
- Improvement path: `FetchDescriptor` predicates and date-bounded queries. Not measured in this analysis.

**Export and import as whole-file JSON:**
- Problem: The whole bundle is encoded in memory (`BackupExport.encoded()`) and decoded in one pass.
- Files: `drinkpulse/Domain/DataTransfer/BackupExport.swift` (lines 27 to 33), `drinkpulse/Domain/DataTransfer/DataImporter.swift` (lines 17 to 20)
- Cause: Single-document format.
- Improvement path: Stream encoding or chunk the bundle by year. Only matters for very large histories.

## Fragile Areas

**Store open and recovery pipeline:**
- Files: `drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift`, `drinkpulse/Domain/Persistence/StoreOpenCoordinator+Failure.swift`, `drinkpulse/Domain/Persistence/StoreOpenCoordinator+Preflight.swift`, `drinkpulse/Domain/Persistence/StoreBootstrap.swift`, `drinkpulse/Domain/Persistence/StoreRollback.swift`, `drinkpulse/Domain/Persistence/PreMigrationBackup.swift`, `drinkpulse/Domain/Persistence/StoreState.swift`, `drinkpulse/Domain/Persistence/StoreStateFile.swift`
- Why fragile: State file, journal, manifest, digest, probe and rollback interact to decide whether to open, migrate or roll back. ADR-0017 (Phase 14) replaced the earlier automatic move-aside, and the path is new: it has had fixes in the last commits.
- Safe modification: Change only with a new `VersionedSchema` and migration stage (ADR-0009, ADR-0017). Keep the probe read-only. Test each failure branch through the injected `StoreOpenEnvironment`.
- Test coverage: Dedicated tests now exist (`StoreOpenCoordinatorTests`, `StoreOpenCoordinatorFailureTests`, `StoreOpenCoordinatorEndToEndTests`, `StoreBootstrapTests+Rollback`, `PreMigrationBackupTests`, `RecoveryRetentionTests`) in `drinkpulseTests/Domain/Persistence/`. Coverage was not measured in this run. Device checks for the locked variant and the copy protection class are open (`.claude/context/open-questions.md`, "Store recovery").

**Migration plan with custom stages:**
- Files: `drinkpulse/Domain/Persistence/MigrationPlan.swift` (`v1ToV2` at line 24 and `v2ToV3` at line 50 are `.custom`; `v3ToV4` at line 66 and `v4ToV5` at line 73 are `.lightweight`), `drinkpulse/Domain/Persistence/Schemas/SchemaV1.swift` to `SchemaV5.swift`
- Why fragile: Custom stages fetch and rewrite data. A change to a historical schema breaks upgrade paths for devices still on that version. The last custom stage's `didMigrate` runs after the metadata names the new schema (measured on iOS 27.2).
- Safe modification: Never edit a shipped `SchemaVN` in place (AGENTS.md). Add `SchemaV6` and a new stage.
- Test coverage: Chain and property tests exist (`MigrationChainV1Tests`, `MigrationChainV2V3Tests`, `MigrationV4ToV5Tests`, `MigrationPropertyCoverage*`, `MigrationSweepTests`, `GoldenSchemaTable`). The golden V5 digest is confirmed on the simulator only.

**Health write-back ordering:**
- Files: `drinkpulse/Services/HealthService.swift`, `drinkpulse/Services/HealthWriteHooks.swift`, `drinkpulse/Services/HealthBulkRemoval.swift`
- Why fragile: Writes, updates, deletes and backfills run through a serial queue (`runSerial`) with device-local `healthKitUUID` identity. A missed `healthKitUUID` update leaves orphan HealthKit samples.
- Safe modification: Keep `healthKitUUID` device-local, never synced or exported (ADR-0011). Treat a foreign or absent sample id as "write fresh".
- Test coverage: Behaviour is tested through the injected `HealthWriting` protocol (`HealthServiceTests*.swift`, `HealthWriteHooksTests.swift`); `HealthKitAdapter` is excluded as framework glue.

**Import merge rules:**
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift`, `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift`
- Why fragile: Last-write-wins by `modifiedDate` with `.distantPast` fallback for missing dates (`DataImporter` line 42). Records without `uuid` fall back to a fuzzy duplicate check on date (within 1 second), volume, ABV (within 0.001) and quantity, so two real drinks with identical values can merge.
- Safe modification: Keep the LWW contract (`modifiedDate`, `touch()`). Document the fuzzy match as a known compromise; do not tighten it without a migration path for old backups.

**Concurrent-looking tab and bar code (UIKit exception areas):**
- Files: `drinkpulse/Features/Shell/TabReselect.swift`, `drinkpulse/Features/Shell/TabBarVisibility.swift`, `drinkpulse/Features/Shell/UIKitTabShell.swift`
- Why fragile: `TabReselect.pushedNavigationController` keeps the last found controller breadth first, so with two sibling pushed controllers the later one wins; a nested controller under a pushed screen also counts for `TabBarVisibility`. No screen has this layout today (recorded in `.claude/context/open-questions.md`, quick 261129-thz item b).
- Safe modification: Narrow the doc comment or return the deepest controller on the visible path before adding a nested or sibling navigation controller.
- Test coverage: `TabBarVisibilityTests`, `TabReselectTests`, `TabReselectScrollerTests` cover the paths; the Reduce Motion branch and the mid-swipe fade are excluded UIKit glue (checked by hand on device).

**Accessibility audits with narrowed exemptions:**
- Files: `drinkpulseUITests/Features/Settings/` and `drinkpulseUITests/Features/History/` audit classes; exemptions for `dynamicType` on `Strength Step` (D13-07) and on the History search no-results texts (D13-08) are recorded in `.claude/context/open-questions.md`
- Why fragile: The same audit passed and failed on the same build; the cause is open. Audits read frames while text size changes, more often on a long simulator session (recorded 2026-12-10 and 12-11).
- Safe modification: Restart the simulator before audit gates. If a cause is found, fix it and remove both exemptions.
- Test coverage: Gated accessibility audit (`AccessibilityAuditUITests`) is opt-in and was run 16 of 16 on the Phase 11 build; not re-run on the latest changes.

## Scaling Limits

**History and Add Drink history search over the full store:**
- Current capacity: Not measured. The owner has no device numbers yet for row-build cost while scrolling many pages (`.claude/context/open-questions.md`, "History device checks").
- Limit: Unknown. History pages in 50-event steps (`drinkpulse/Features/History/`), but the search and the day totals read the whole store.
- Scaling path: Date-bounded fetches and predicate-based search for the Add Drink "From your history" list (capped at 10 results, but the scan is full).

## Dependencies at Risk

**iOS 27 UIKit exceptions:**
- Risk: Three UIKit areas exist by approved exception (ADR-0014 tab bar, ADR-0015 History header, ADR-0016 calendar). ADR-0015 records an iOS 27.2 SwiftUI toolbar defect that must be rechecked on each iOS release.
- Impact: Tab bar and History header behaviour depends on UIKit lifecycle details, so an OS update can break them.
- Migration plan: Recheck ADR-0015 against each new iOS release using Xcode `DocumentationSearch`; propose a return to SwiftUI when the defect is gone. Do not extend UIKit without owner approval.

**SwiftData with CloudKit sync (not yet enabled):**
- Risk: CloudKit integration constraints (no unique attributes, optional or default properties, LWW tie-break) must hold for every model change. The unique constraint in `SchemaV1` is evidence of an earlier violation; the tie-break is open (see Tech Debt).
- Impact: Sync failures or silent data divergence once sync is enabled.
- Migration plan: Add a schema lint check to the end-of-task checklist; settle the tie-break before enabling sync.

## Missing Critical Features

**Full UI suite has not run on recent work:**
- Problem: AGENTS.md requires a proposed full-suite run at the end of non-trivial tasks, and agents may not start it. The last several tasks (exact strength, Duo tab bar, Settings colour lists, search highlight) ran scoped UI tests only. The whole unit target ran green on 2026-12-18 at 14:22 (1351 tests, `docs/DEVLOG.md`), before the search highlight change. The full suite last ran green on 2026-12-11 (`.claude/context/current-focus.md`, Phase 13).
- Blocks: Detection of UI regressions outside the scoped classes.

**Owner hand-verification of the alcohol-free day rule is pending:**
- Problem: The seven spec examples for `AlcoholFreeDayRule` (`drinkpulseTests/Domain/AlcoholFreeDayRuleTests.swift`) are recorded as passing but not yet hand-verified by the owner.
- Blocks: Sign-off of the Domain change; AGENTS.md requires owner hand-verification of every calculation change.

**Release blockers:** support address and App Store ID (see Security Considerations).

## Test Coverage Gaps

**Store recovery on a real device:**
- What's not tested: Interrupted move-aside and failed rollback on a device file system, the locked-device variant, and copy protection class. The simulator and host results are recorded; the sidecar-dependent probe results (`-wal`, `-shm`) and the golden V5 digest against the owner's store are unverified on a device.
- Files: `drinkpulse/Domain/Persistence/StoreBootstrap.swift`, `drinkpulse/Domain/Persistence/StoreRollback.swift`, `drinkpulse/Domain/Persistence/QuiescentStoreReader.swift`
- Risk: Data loss on a device that hits an open failure.
- Priority: High

**Custom migration stage bodies on real upgrade data:**
- What's not tested: Upgrade from a real V1 or V2 install. Unit and property tests exist; no device upgrade from V1 or V2 is recorded in the project files (the 2026-11 device session covered the in-place upgrade of the owner's store, `.planning/STATE.md`).
- Files: `drinkpulse/Domain/Persistence/MigrationPlan.swift`
- Risk: Silent data corruption on upgrade from older installs.
- Priority: High

**Import error and duplicate paths:**
- What's not tested: The `.distantPast` fallback for a record with a `uuid` but no `modifiedDate`, two distinct drinks that the fuzzy match merges, and the existing-row fetch failure in `DataImporter`. The basic fuzzy match (`DataImporterUpsertTests.swift`, `legacyBackupWithoutUUID_fallsBackToHeuristic`) and the unknown category count (`DataImporterEdgeCaseTests.swift`) are tested.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift`, `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift`
- Risk: Merged or duplicated drinks on restore.
- Priority: Medium

**Silent `try?` failure branches:**
- What's not tested: Save failure branches in `UserProfileStore`, `HealthWriteHooks` and `RootShellView`.
- Files: as listed in Tech Debt above.
- Risk: Unnoticed data divergence.
- Priority: Medium

**Domain coverage below the 100% target:**
- What's not tested: The last measured Domain figure is 90.06% (2026-11-15, Phase 11), below the 100% target; the owner accepted this debt on 2026-11-18. The figure was not re-measured after later Domain changes (`AlcoholFreeDayRule`, `Calendar+Days`, `DPPercent`).
- Files: `drinkpulse/Domain/` (listed in `.claude/context/open-questions.md`, "Domain-layer test coverage")
- Risk: Calculation regressions go unnoticed in Domain files with low coverage (`DrinkTemplate.swift` was 46% in the 2026-08-04 run).
- Priority: Medium

**Device-only behaviour:**
- What's not tested: Stale hidden tab bar after a long background (not reproduced; the `Shell` log category records visibility changes), VoiceOver focus on the tab bar during its fade-in, weekly summary natural delivery, Large Content Viewer on the tab bar, and the `iPhone Duo` vertical bar mid-swipe. All recorded in `.claude/context/open-questions.md`.
- Files: `drinkpulse/Features/Shell/TabBarVisibility.swift`, `drinkpulse/Features/Shell/UIKitTabShell.swift`, `drinkpulse/Services/WeeklySummaryService.swift`
- Risk: Visible regressions that simulator tests cannot show.
- Priority: Medium

---

*Concerns audit: 2026-12-18*
