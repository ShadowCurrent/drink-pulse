---
last_mapped_commit: 3780b441dadd1183feb5032d3ef2bd22a62637c9
last_mapped_at: 2026-12-13
---
# Codebase Concerns

**Analysis Date:** 2026-12-13

## Tech Debt

**Silent `try?` on persistence saves (dozens of call sites):**
- Issue: Saves and fetches swallow errors with `try?` and fall back to empty arrays or no-op.
- Files: `drinkpulse/Services/HealthWriteHooks.swift` (lines 15, 24), `drinkpulse/Domain/Persistence/UserProfileStore.swift` (lines 12, 17), `drinkpulse/Features/Shell/RootShellView.swift` (lines 247-251), `drinkpulse/Features/Shell/ShellStartup.swift` (line 25), `drinkpulse/Domain/DataTransfer/DataImporter.swift` (lines 30, 122), `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift` (line 20), `drinkpulse/Features/Settings/Components/HealthSection.swift` (line 106)
- Impact: A failed save leaves in-memory state diverged from disk with no user feedback. An importer that cannot fetch existing rows treats the store as empty and can create duplicates.
- Fix approach: Replace with `do/catch` that logs a category (no values) and surfaces a user-visible error where the write is user-initiated. For importers, abort on fetch failure rather than assume an empty set. The AGENTS.md rule permits `try?` only when a comment states why the failure is ignorable; several of these lack that comment.

**Duplicated fetch-or-create and dedupe logic:**
- Issue: Profile singleton logic lives in `UserProfileStore` while `RootShellView` (`deleteProfileMidSessionIfUITest`, around line 245) and `DataImporter` repeat fetch and delete loops by hand.
- Files: `drinkpulse/Domain/Persistence/UserProfileStore.swift`, `drinkpulse/Features/Shell/RootShellView.swift`, `drinkpulse/Domain/DataTransfer/DataImporter.swift`
- Impact: Divergent handling of duplicates; future schema changes must touch several places.
- Fix approach: Route all profile access through `UserProfileStore`.

**Export temp files left on disk:**
- Issue: `BackupExport.writeTempFile()` writes the full health history JSON to `FileManager.default.temporaryDirectory` under a predictable name and never removes it.
- Files: `drinkpulse/Domain/DataTransfer/BackupExport.swift` (lines 34-38)
- Impact: Full user history persists in the temp directory after export, contrary to the privacy rule that export files must never be cached.
- Fix approach: Delete the temp file after the share sheet completes, or write to a per-export folder that is removed on dismissal.

**Pre-decided singleton relies on `@Attribute(.unique)` in frozen schema:**
- Issue: `SchemaV1` declares `@Attribute(.unique) private(set) var id` for the profile singleton. The live models in `SchemaV5` do not, so the unique constraint is not enforced now. Uniqueness is only maintained by dedupe code.
- Files: `drinkpulse/Domain/Persistence/Schemas/SchemaV1.swift` (line 17), `drinkpulse/Domain/Persistence/UserProfileStore.swift`
- Impact: Under CloudKit sync, two devices can each create a profile; dedupe picks the latest by `modifiedDate`, which can silently drop a profile edit.
- Fix approach: Confirm the live profile model is CloudKit-safe (no unique constraint) and document the LWW dedupe as the contract. Changes to the shape require a new schema version, not an in-place edit (AGENTS.md).

**Mixed concurrency-sensitive fire-and-forget tasks:**
- Issue: `HealthWriteHooks.write`/`update` capture a `ModelContext` inside an unstructured `Task` after an `await`, then call `context.save()`.
- Files: `drinkpulse/Services/HealthWriteHooks.swift` (lines 11-26)
- Impact: Possible context use off its actor and lost saves if the view is torn down. Strict concurrency compliance is only verified by build, which this analysis did not run.
- Fix approach: Make the hook `@MainActor` and save on the same isolation, or move the save before the awaited HealthKit call.

**Oversized view-model and file growth near the 300-line ceiling:**
- Issue: Several files sit at 250-290 lines, close to the hard limit in AGENTS.md. Largest: `drinkpulse/UITestSeed.swift` (287), `drinkpulse/UITestSeed+Fixtures.swift` (212), `drinkpulse/Features/Shell/RootShellView.swift` (263), `drinkpulse/Features/Settings/Components/DataSection.swift` (224), `drinkpulse/Services/HealthService.swift` (218), `drinkpulse/Features/Insights/InsightsViewModel.swift` (204).
- Impact: Next feature edit in these files will breach the limit.
- Fix approach: Split by responsibility per AGENTS.md (for example, move `deleteProfileMidSessionIfUITest` and shell routing out of `RootShellView.swift`).

## Known Bugs

**Decode failures fall through to a generic error:**
- Symptoms: Imports of malformed or partially compatible backups report a generic decode failure with no detail.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift` (lines 18-27)
- Trigger: Import a backup from a newer or edited export.
- Workaround: None in-app.

**Unknown drink category rows are skipped silently:**
- Symptoms: Events whose `category` raw value is not in `DrinkCategory` are counted as failed and only a string is collected in `errors`.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift` (lines 37-42)
- Trigger: Backup written by a build with a category that this build does not know.
- Workaround: None; user sees a count only.

**Background-tap test hooks active in Debug builds:**
- Symptoms: `RootShellView` posts a notification tap via `UITestNotificationCenter` when test flags are set. Gated by `UITestSeed.isActive` (`-dp_uitest` launch argument), and `UITestSeed` is Debug-only.
- Files: `drinkpulse/Features/Shell/RootShellView.swift` (lines 233-245), `drinkpulse/UITestSeed.swift`
- Trigger: Launch argument only. Release builds use the stub, so this is not reachable in production. Risk is a Debug build shipped to a tester.
- Workaround: Keep Release configuration for device testing.

## Security Considerations

**Full health history written to a backup file in the repo root:**
- Risk: `drinkpulse-backup-2026-06-12.json`, `drinkpulse-backup-2026-12-05.json` and `drinkcontrol.csv` are present in the repository root with personal consumption data.
- Files: `drinkpulse-backup-2026-06-12.json`, `drinkpulse-backup-2026-12-05.json`, `drinkcontrol.csv` (repo root)
- Current mitigation: `.gitignore` lines 126-128 exclude them; `git ls-files` shows them untracked. They are not committed.
- Recommendations: Move them out of the repository tree (for example, to a folder outside the project) and delete copies that are no longer needed. The `.gitignore` rule protects only against accidental `git add`, not against backups, sync tools or indexers reading the folder.

**Export and share of health data:**
- Risk: Export JSON contains the complete event history, notes and profile. It is written to temp storage (see Tech Debt) and shared through the system share sheet.
- Files: `drinkpulse/Domain/DataTransfer/BackupExport.swift`, `drinkpulse/Features/Settings/Components/DataSection.swift`
- Current mitigation: Export is user-initiated; no network path exists.
- Recommendations: Delete temp output after sharing; never log export contents (current logging is limited to counts and categories, which is correct).

**Clipboard copy of support email:**
- Risk: `UIPasteboard.general` is written from `ContainerLoader` for the support address. Low sensitivity, but the pasteboard is readable by other apps on iOS.
- Files: `drinkpulse/Services/PasteboardService.swift`, `drinkpulse/Features/Shell/ContainerLoader.swift` (line 58)
- Current mitigation: Only the support address is copied, not health data.
- Recommendations: Keep it limited to non-personal strings. Do not reuse this service for event data.

**Store file moves and rollbacks on user data:**
- Risk: `StoreBootstrap` moves store, WAL and SHM files aside, and deletes recovery folders via `try? fm.removeItem`. A partial failure can strand files in `RecoveredStores`.
- Files: `drinkpulse/Domain/Persistence/StoreBootstrap.swift` (lines 90-116), `drinkpulse/Domain/Persistence/StoreRollback.swift`, `drinkpulse/Domain/Persistence/RecoveryRetention.swift`
- Current mitigation: Rollback logic and manifest; `clearRecoveredStores` is explicit.
- Recommendations: Add a device-level test (not unit) for interrupted move-aside. Make sure `RecoveryRetention` never prunes the only copy of data.

## Performance Bottlenecks

**Full-table fetches for duplicate checks on import:**
- Problem: Importers load every `ConsumptionEvent` and `DrinkTemplate` into memory and check duplicates by linear scan.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift` (lines 30, 122, `isDuplicate(...in: existing)`), `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift` (line 20)
- Cause: `isDuplicate` compares each incoming record to the full array.
- Improvement path: Index existing events by `(consumptionDate, volumeMl, abv, quantity)` in a dictionary before the loop.

**Startup diagnostics and store probing on launch:**
- Problem: Launch runs store preflight, schema digest computation, and file size/WAL reads (`StoreProbe`, `CurrentSchemaDigest`, `StoreFileSet`) synchronously before the container opens.
- Files: `drinkpulse/Domain/Persistence/StoreOpenCoordinator+Preflight.swift`, `drinkpulse/Domain/Persistence/StoreProbe.swift`, `drinkpulse/Domain/Persistence/CurrentSchemaDigest.swift`
- Cause: Recovery-safety design runs on every launch.
- Improvement path: Measure with Instruments (App Launch template) before changing; cache the digest per build identity.

**Per-view `ModelContainer` creation in previews:**
- Problem: `try! ModelContainer` is created inside numerous `#Preview` blocks. This does not affect production but makes preview builds slower and adds force-try instances.
- Files: `drinkpulse/Features/Settings/SettingsView.swift` (lines 57-80), `drinkpulse/Features/Dashboard/DashboardView+Previews.swift`, `drinkpulse/Features/History/HistorySearchPreviewData.swift`, `drinkpulse/Features/History/EditEventView.swift` (line 238) and others
- Cause: Each preview builds its own in-memory store.
- Improvement path: Share one preview container helper. AGENTS.md allows `try!` only in previews/tests, so this is compliant, but the helper reduces repetition.

## Fragile Areas

**Store open and recovery pipeline:**
- Files: `drinkpulse/Domain/Persistence/StoreOpenCoordinator.swift`, `drinkpulse/Domain/Persistence/StoreOpenCoordinator+Failure.swift`, `drinkpulse/Domain/Persistence/StoreBootstrap.swift`, `drinkpulse/Domain/Persistence/StoreRollback.swift`, `drinkpulse/Domain/Persistence/PreMigrationBackup.swift`
- Why fragile: Several interacting components (state file, manifest, digest, probe, rollback) decide whether to open, migrate, or move data aside. A recent commit history (`b9eb875d`, `7034d946`, `3780b441`) shows repeated fixes in this path, including a locked-during-backup fix still assigned to plan 14-05.
- Safe modification: Change only with a new `VersionedSchema` and migration stage (ADR-0009). Keep the probe read-only. Test each failure branch through the injected `StoreOpenEnvironment`.
- Test coverage: Unit tests exist for some components, but several (for example `StoreOpenCoordinator+Preflight`, `StoreRollback`, `RecoveryRetention`) do not have a same-named test file. Verify coverage with a scoped run before relying on it.

**Migration plan with custom stages:**
- Files: `drinkpulse/Domain/Persistence/MigrationPlan.swift` (stages `v1ToV2` custom, `v2ToV3` custom, `v3ToV4` lightweight, and the rest), `drinkpulse/Domain/Persistence/Schemas/SchemaV1.swift` to `SchemaV5.swift`
- Why fragile: Custom stages fetch and rewrite data; a change to any historical schema breaks upgrade paths for devices still on that version.
- Safe modification: Never edit a shipped `SchemaVN` in place (AGENTS.md). Add `SchemaV6` and a new stage.
- Test coverage: Migration paths are not covered by a same-named test file in this analysis; add a migration test per stage.

**Health write-back ordering:**
- Files: `drinkpulse/Services/HealthService.swift`, `drinkpulse/Services/HealthWriteHooks.swift`, `drinkpulse/Services/HealthBulkRemoval.swift`
- Why fragile: Writes, updates, deletes and backfills run through a serial queue (`runSerial`) with device-local `healthKitUUID` identity. A missed `healthKitUUID` update leaves orphan HealthKit samples.
- Safe modification: Keep `healthKitUUID` device-local and never synced or exported (ADR-0011). Treat a foreign or absent sample id as "write fresh".
- Test coverage: Service behaviour is tested through the injected `HealthWriting` protocol; `HealthKitAdapter` is a framework adapter and is excluded.

**Import merge rules:**
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift`, `drinkpulse/Domain/DataTransfer/DrinkControlImporter.swift`
- Why fragile: Last-write-wins by `modifiedDate` with `.distantPast` fallback for missing dates. Records without `uuid` fall back to a fuzzy duplicate check on date, volume, ABV and quantity, so two real drinks with identical values can be merged.
- Safe modification: Keep the LWW contract (`modifiedDate`, `touch()`) and document the fuzzy match as a known compromise.

## Scaling Limits

**Single-store, in-memory query model:**
- Current capacity: Not measured in this analysis.
- Limit: Several view models and importers materialize all events (`@Query` plus full fetch). Large histories will slow History and Insights.
- Scaling path: Use `FetchDescriptor` predicates and date-bounded queries for charts and duplicate checks.

**Export and import as whole-file JSON:**
- Current capacity: The whole bundle is encoded in memory (`BackupExport.encoded()`) and decoded in one pass.
- Limit: Memory spikes for very large histories.
- Scaling path: Stream encoding or chunk the bundle by year.

## Dependencies at Risk

**iOS 27 API surface and UIKit exceptions:**
- Risk: Three UIKit areas exist by approved exception (ADR-0014 tab bar, ADR-0015 History header, ADR-0016 calendar). ADR-0015 records an iOS 27.2 SwiftUI toolbar defect that must be rechecked on each iOS release.
- Impact: Tab bar and History header behaviour depends on UIKit lifecycle details, so an OS update can break them.
- Migration plan: Recheck ADR-0015 against each new iOS release using Xcode `DocumentationSearch` and proposed return to SwiftUI when the defect is gone. Do not extend UIKit without owner approval.

**SwiftData with CloudKit sync:**
- Risk: CloudKit integration constraints (no unique attributes, optional or default properties) must hold for every model change. The unique constraint in `SchemaV1` is evidence of an earlier violation.
- Impact: Sync failures or silent data divergence if a future change regresses the CloudKit-safe shape.
- Migration plan: Add a schema lint check to the end-of-task checklist.

## Missing Critical Features

**Schema migration test coverage is not visible in the codebase:**
- Problem: No test file in `drinkpulseTests/` is named after each `MigrationStage`.
- Blocks: Confidence that upgrades from V1 through V5 preserve data.

**Full-suite gate is owner-driven:**
- Problem: AGENTS.md requires a proposed full-suite run at the end of non-trivial tasks, and agents may not start it. The gate is therefore not run automatically.
- Blocks: Automatic regression detection on shared Domain code changes.

## Test Coverage Gaps

**Store recovery and rollback:**
- What's not tested: Interrupted move-aside, failed rollback, retention pruning (`StoreBootstrap`, `StoreRollback`, `RecoveryRetention`, `PreMigrationBackup`).
- Files: `drinkpulse/Domain/Persistence/StoreBootstrap.swift`, `drinkpulse/Domain/Persistence/StoreRollback.swift`, `drinkpulse/Domain/Persistence/RecoveryRetention.swift`, `drinkpulse/Domain/Persistence/PreMigrationBackup.swift`
- Risk: Data loss on a device that hits an open failure.
- Priority: High

**Migration stages:**
- What's not tested: Custom stage bodies `v1ToV2` and `v2ToV3` in `MigrationPlan`.
- Files: `drinkpulse/Domain/Persistence/MigrationPlan.swift`
- Risk: Silent data corruption on upgrade from older installs.
- Priority: High

**Import error and duplicate paths:**
- What's not tested: Fuzzy duplicate match without `uuid`, `.distantPast` fallback, unknown category handling in `DataImporter`.
- Files: `drinkpulse/Domain/DataTransfer/DataImporter.swift`
- Risk: Merged or duplicated drinks on restore.
- Priority: Medium

**Silent `try?` paths:**
- What's not tested: Failure branches for saves in `UserProfileStore`, `HealthWriteHooks`, `RootShellView`.
- Files: as listed in Tech Debt above.
- Risk: Unnoticed data divergence.
- Priority: Medium

---

*Concerns audit: 2026-12-13*
