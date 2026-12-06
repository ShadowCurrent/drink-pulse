# Domain Pitfalls

**Domain:** Reliability hardening of an offline SwiftUI + SwiftData iOS 27 app (store recovery, migrations, HealthKit write hooks, XCUITest stability, sheet-dismissal rendering)
**Milestone:** v1.5 Reliability Hardening (L1, L2, L3, L4, A3-1)
**Researched:** 2026-12-06
**Overall confidence:** MEDIUM-HIGH. Apple documentation for SwiftData error and index semantics is thin (symbol pages with empty discussions), so the most important findings below come from direct experiments (section "Experiments run during this research") plus Apple Developer Forums DTS replies. Every experiment ran on the macOS 27.2 host SwiftData, not on the iOS 27 simulator. They must be re-pinned as repository tests on the iOS 27 simulator before anyone relies on them.

Confidence tags used below: [DOC] Apple documentation read through Xcode MCP DocumentationSearch or developer.apple.com; [EXP] reproduced by experiment in this research (host macOS 27.2); [DTS] Apple DTS reply on the Developer Forums; [3P] third-party blog or forum post; [INF] inference, not verified.

---

## Headline findings (read these first)

1. **A3-1 as planned will silently do nothing on existing installs.** Adding `#Index` does not change the model version hash. A lightweight or a custom stage from V5 to V6 never runs for a store that is already on V5, the store metadata keeps saying "5.0.0", and the index is only created on fresh installs. [EXP] Fix: put `@Attribute(hashModifier:)` on the indexed property so the hash changes, then the stage runs and the index is built. Pin the result with a test that reads `sqlite_master`. See Pitfall A3-1-a.
2. **The recovery allowlist planned in open-questions cannot be built on the thrown error.** On iOS 27 SwiftData throws `SwiftDataError.unknownDataStoreSchema` (documented, iOS 27 only) or `SwiftDataError.loadIssueModelContainer`. The thrown error carries no underlying `NSCocoaErrorDomain` 259 / `NSSQLiteErrorDomain` 26 value, so the "observed signature" in open-questions WR-01 is only visible in the Core Data console log, not in the error. `loadIssueModelContainer` is one bucket for corrupt file, unreadable file, cannot-create-file and malformed database. [EXP] The existing log line (`domain`, `code`) therefore always prints `SwiftData.SwiftDataError` / `1`. Classify with a separate read-only probe instead. See Pitfall L1-b.
3. **`unknownDataStoreSchema` is also what a newer store looks like to an older build.** A store written by V6 and opened by a build that knows only V1 to V5 throws the same error as an amended-in-place schema. [EXP] Allowlisting only that error still moves a healthy newer store aside. For the owner's workflow (device store written by a v1.5 branch build, then an older `main` build installed) this is the data-loss path. See Pitfall L1-c.
4. **The count-based retention (keep last 3) can evict the only snapshot that contains real data.** Every recovery of an already-empty store pushes out older snapshots. See Pitfall L1-f.
5. **L2 has a real orphan-sample race, not only a swallowed error.** If a remove is queued before a pending update for the same event, the update re-creates a Health sample for an event that no longer exists. See Pitfall L2-a.

---

## Critical Pitfalls

### Pitfall L1-a: Treating a transient or environmental failure as store corruption
**What goes wrong:** `StoreBootstrap.makeContainerReportingRecovery` catches every error from `ModelContainer.init` and calls `recoverStore`, which moves the main file, `-wal` and `-shm` into `RecoveredStores/`. A healthy store is then replaced by an empty one and the user sees an empty app with no notice.
**Why it happens:** `loadIssueModelContainer` hides the real reason. In experiments the same error category was thrown for a garbage file (Core Data 259 / SQLite 26), a truncated file (SQLite 11 "database disk image is malformed"), an unreadable file (257, "No access to file; code = 13") and a read-only directory (513, "No access to create file"). [EXP] None of the causes is visible in the thrown value.
**Known real-world triggers for a healthy store failing to open:**
- Device locked before first unlock after a reboot. iOS app files default to `completeUntilFirstUserAuthentication`, which cannot be accessed until the user unlocks once after boot. [DOC] https://developer.apple.com/documentation/foundation/fileprotectiontype/completeuntilfirstuserauthentication. The project does not set the Data Protection entitlement (`drinkpulse.entitlements` contains only HealthKit keys), so the default applies. A launch before first unlock (for example a system-initiated background launch) is rare for this app but cannot be excluded. Whether a rename succeeds while the file is protected is not documented; renames are directory operations and probably succeed, which would turn a transient lock into a silent move. [INF]
- Disk full: opening a store that needs migration writes to disk and can fail with SQLite "full" (13). [INF] from SQLite behaviour; not reproduced.
- An OS update that changes how SwiftData derives the model from unchanged code. iOS 26.1 changed array attributes from Binary Data to Transformable and unchanged apps could no longer open existing stores ("Persistent store migration failed, missing mapping model", Code 134140). [DTS] https://developer.apple.com/forums/thread/806161. DrinkPulse has no array attributes today (checked in `SchemaV5.swift`), but the lesson is that "error after an OS update" must never mean "move the store".
- Another opener of the same file (future widget, Watch, second scene). See Pitfall L1-i.
**Consequences:** Irreversible-looking data loss for a healthy store (the data still sits in `RecoveredStores/`, but there is no UI to restore it and only three snapshots are kept).
**Prevention:**
- Move aside only after a positive diagnosis, never on "any error". Build a pure `StoreDiagnosis` (typed enum) from probes that run after the open failed and before any file operation (see Pitfall L1-b).
- Block the decision while `UIApplication.shared.isProtectedDataAvailable == false`; wait for `UIApplication.protectedDataDidBecomeAvailableNotification` and retry. [DOC] https://developer.apple.com/documentation/uikit/uiapplication/isprotecteddataavailable
- Check free space (`volumeAvailableCapacityForImportantUsage`) before treating a migration failure as fatal; a disk-full failure goes to the existing retry screen.
- Everything not positively classified goes to `.failed` and the existing retry screen. The retry path must stay one tap and must re-run the whole probe sequence.
**Detection / warning signs:** `log.error("Store open failed — attempting non-destructive recovery")` followed by a recovery for an error that is not unknown-schema; a `RecoveredStores/` folder whose snapshot opens fine in a probe; recoveries clustered right after a reboot or OS update.
**Phase:** L1 (store recovery). Must land before the V6 schema ships.

### Pitfall L1-b: Classifying by error domain/code that SwiftData does not expose
**What goes wrong:** The open-questions plan is an allowlist keyed on `NSCocoaErrorDomain` 259 with underlying `NSSQLiteErrorDomain` 26. In experiments the thrown `SwiftDataError` has domain `SwiftData.SwiftDataError`, code 1 for every failure, and `NSUnderlyingErrorKey` is absent. [EXP] The Core Data detail appears only in the console. A `switch` on `NSError.code` would therefore either never match or always match.
**What works:**
- Match with the documented `~=` operator: `SwiftDataError.unknownDataStoreSchema ~= error`. [DOC] https://developer.apple.com/documentation/swiftdata/swiftdataerror lists `unknownDataStoreSchema` (Schema errors), `backwardMigration` and `unknownSchema` (Migration errors), `loadIssueModelContainer` (Container errors). `unknownDataStoreSchema` is documented as thrown only by processes linked on or after iOS 27; on earlier OS versions `loadIssueModelContainer` is thrown instead. [DOC] https://developer.apple.com/documentation/swiftdata/swiftdataerror/unknowndatastoreschema. The project minimum is iOS 27, so the new case is always available.
- For everything else probe the file yourself with `NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at:, options: [NSReadOnlyPersistentStoreOption: true])`. [DOC] https://developer.apple.com/documentation/coredata/nspersistentstorecoordinator/metadataforpersistentstore(type:at:options:). In experiments it returned a precise `NSCocoaErrorDomain` 259 for a non-database file and 260 for a missing or (here) unreadable file, and it returned `NSStoreModelVersionIdentifiers` (for example `["3.0.0"]`) for a valid store. [EXP]
- Caveat: that read checkpointed the WAL (the `-wal` file went from 57 KB to 0 bytes in the experiment). It is harmless for data but it means the probe is not byte-neutral. If a forensic copy is wanted, copy all three files before probing.
**Prevention:** Characterization tests on the iOS 27 simulator that create each failure (garbage file, truncated file, unreadable file, read-only directory, newer-version store, amended-in-place store) and assert the diagnosis enum. Do not trust this research's host results for the simulator until those tests exist.
**Warning signs:** Log lines with `domain: SwiftData.SwiftDataError, code: 1` for every failure; an allowlist that has never been executed in a test against a real failing store.
**Phase:** L1.

### Pitfall L1-c: A newer (or unknown-newer) store is moved aside as if it were broken (downgrade)
**What goes wrong:** A store at schema 3.0.0 opened by a build whose plan knows only 1.0.0 and 2.0.0 throws `unknownDataStoreSchema`, the same error as an amended-in-place shipped schema. [EXP] With the current code this moves the newer, healthy store aside. Realistic paths: the owner installs an older `main` or TestFlight build over a branch build that already wrote V6; an iCloud/Finder backup written by a newer app version is restored onto a device that then runs an older app; a rollback after a bad release.
**Why it happens:** SwiftData has no public "store is newer" signal. `backwardMigration` exists but its semantics are undocumented (empty symbol page) and it was not thrown in the downgrade experiment. [DOC] https://developer.apple.com/documentation/swiftdata/swiftdataerror/backwardmigration, [EXP]
**Prevention:**
- Before any move, read `NSStoreModelVersionIdentifiers` through the metadata probe and compare with the highest `MigrationPlan.schemas` version. Newer than known means "this app is too old": show an "Update DrinkPulse" screen, never move, never offer reset.
- Known identifier but unknown hash means a schema was amended in place (a developer defect): surface it as a distinct diagnosis and keep the store in place; this is the case the owner's AGENTS rule forbids and the one that cost real data once.
- Treat `backwardMigration` as non-recoverable (do not move) until its meaning is established on the simulator.
- Unit-test the plan: version identifiers unique and strictly increasing; the last entry of `MigrationPlan.schemas` is the live schema typealias.
**Detection:** `NSStoreModelVersionIdentifiers` in the store higher than the build's newest schema; recovery log lines right after switching branches.
**Phase:** L1. This pitfall is a hard prerequisite for shipping A3-1.

### Pitfall L1-d: Moving only the `.sqlite` file, or copying a live database
**What goes wrong:** In WAL mode committed transactions can live only in `-wal`. In an experiment, copying just the main file of a store whose process had exited cleanly produced 0 rows, the full three-file set produced 1. [EXP] SQLite documents this: "If a database file is separated from its WAL file, then transactions that were previously committed to the database might be lost, or the database file might become corrupted." [DOC] https://www.sqlite.org/wal.html. The same page says the WAL "should be kept with the database if the database is copied or moved."
**Current state:** `recoverStore` already moves all three files in order and has a rollback path (good, pinned by `StoreBootstrapTests+Rollback`). The risk is in the new code around it: restore-from-snapshot, an "export snapshot" for diagnostics, or a future `copyItem` instead of `moveItem`.
**Prevention:**
- Treat `{store, store-wal, store-shm}` as one unit everywhere (a `StoreFileSet` value type used by recover, restore, probe, delete-all).
- Never copy a store that any connection may have open. For a backup of a live container use SQLite's backup API or `VACUUM INTO`, or close the container first. [DOC for the hazard] https://www.sqlite.org/wal.html says the backup API is the place to look but gives no procedure; the exact API choice is [INF] and needs a phase-time check.
- Restore must copy (not move) the snapshot into a temporary directory, open it there, validate, and only then swap into place.
- Never delete `-wal` by hand: "The only safe way to remove a WAL file is to open the database ... then immediately close" it. [DOC] https://www.sqlite.org/wal.html
- Related: a `destroyPersistentStore` call was reported to leave `-shm` and `-wal` behind on macOS. [3P] https://developer.apple.com/forums/thread/741362
**Phase:** L1 (recovery, restore), L1 test fixtures.

### Pitfall L1-e: Restoring a snapshot in place, into a store that already has new data
**What goes wrong:** After a recovery the app is usable: the user adds drinks, onboarding or the profile fallback creates a `UserProfile`. A later "restore from RecoveredStores" that swaps files loses that new data, or a merge creates duplicates and two profiles. The snapshot itself can be on an older schema (needs migration) or a newer one (cannot be opened).
**Prevention:**
- Restore as an import, not a file swap: open the snapshot with a migration plan on a temp copy, read it with a throwaway `ModelContext`, then merge by `uuid` with last-writer-wins on `modifiedDate` (the identity contract from ADR-0010 and `RecordDeduplicator`). Show a summary ("N drinks found") before applying and keep the snapshot until the user confirms.
- A snapshot on a newer schema must be reported as "needs a newer app", not moved or deleted.
- Never delete the source snapshot in the same step as the merge; delete only on explicit user action or after a later successful run.
- Test with: snapshot older than live, newer than live, same-uuid conflict, snapshot with its own `UserProfile`.
**Phase:** L1 (restore UI), after the diagnosis work.

### Pitfall L1-f: Count-based retention evicts real data
**What goes wrong:** `trimRecoveredStores` keeps the last three folders by modification date. Each recovery creates a new snapshot of whatever store was there. If the first recovery moved the real data and the fresh store was empty when a second failure happened (for example the owner flipping between a V6 and a V5 build, each flip throwing `unknownDataStoreSchema`), snapshots 2 and 3 are empty stores and the fourth recovery deletes the only snapshot containing the user's drinks.
**Prevention:**
- Do not create a snapshot for a store that is empty or brand new (probe row counts via the metadata/sqlite probe, or file size heuristics plus a read-only count).
- Trim by value, not recency: never delete the newest snapshot that contains events; prefer a size cap plus "keep the largest/most recent non-empty".
- Never trim in the same call that creates a snapshot after a failure; trim only after a later successful launch.
- Unit-test: three empty recoveries after one real one must keep the real one.
**Related:** the trim sorts by `contentModificationDateKey` of the snapshot folders (a file timestamp read; already declared for the privacy manifest per DEVLOG). A folder's mtime changes whenever its contents change, so touching a snapshot (restore, probe) reorders retention. Store the creation date in the folder name (already there) and sort by that.
**Phase:** L1.

### Pitfall L1-g: Snapshots and backups: iCloud backup contains full health history
**What goes wrong:** `Application Support` is included in iCloud and device backups. [DOC] https://developer.apple.com/documentation/foundation/using-the-file-system-effectively ("The system also includes the contents of this folder as part of regular backups."). `RecoveredStores/` lives there, so up to three extra full copies of the user's drinking history are backed up, and each restore of a backup resurrects them. This is a privacy and backup-size effect, not only a disk-use one.
**Trade-off to decide with the owner:** Exclude `RecoveredStores/` from backup (`isExcludedFromBackup`) to keep the backup small and avoid copies of old health data in backups, at the cost that a restored device loses its safety net. If chosen, set the resource value on the directory after every snapshot creation, because "certain file operations can reset resource values" and the value "exists only to provide guidance." [DOC] https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup
**Prevention:** Decide explicitly, document in an ADR, and test that the flag is set on the folder after `recoverStore`. Keep the snapshots inside the app container with default file protection; do not copy them to `tmp` or Caches.
**Phase:** L1.

### Pitfall L1-h: Onboarding flag and Health flag diverge from a reset store (ADR-0012)
**What goes wrong:** After a recovery `onboardingDone == true` (UserDefaults) while the store has no `UserProfile`. ADR-0012 deliberately keeps the flag the sole authority and forbids any `@Query` observer writing it, and records "onboardingDone = true with zero UserProfile rows" as an accepted risk with no recovery path. This is the OBS-C "missing profile spinner" item in the L1 backlog line. The same divergence exists for `healthWriteEnabled` (true while the store has no events).
**Consequences:** Screens that expect `profiles.first` hang or show defaults; a new `UserProfile` created by `UserProfileStore.fetchOrCreate` has default weight and sex, so guideline percentages and later BAC are silently wrong; resetting `onboardingDone = false` blindly forces onboarding but then `complete(into:)` would insert a second profile.
**Prevention:**
- The recovery result (`didRecover == true`) must travel to the shell as an explicit state ("store recovered, profile missing"), not be inferred from query emptiness (that is the pattern ADR-0012 removed).
- Choose one remedy and write it into ADR-0012's successor: either re-run a profile-only onboarding step that reuses the existing profile path, or restore the profile from the snapshot first. Do not flip `onboardingDone` from an observer.
- Test both flag states (true and false) against an empty store, and the interplay with a rehearsal onboarding.
- Keep the flag in step with deliberate resets: "Delete all data" already sets the contract; recovery must either follow it or document why not.
**Phase:** L1 (notice and profile fallback). Needs an owner decision (open-questions item already exists).

### Pitfall L1-i: Concurrent or repeated container creation (per-scene `@State`)
**What goes wrong:** `drinkpulseApp` loads the container from `.task` on the `WindowGroup` content using `@State private var containerState`. `@State` is per scene instance; the `guard case .loading` protects only that instance. On iPad (planned) each additional window starts its own `ModelContainer` on the same file; the second open can fail on locking and the failure goes through the recovery branch, moving a store the first window just opened.
**Prevention:** Create the container once at process level (a single `Task`/actor-owned value shared by all scenes) and make the recovery branch single-flight. Never run recovery while another container for the same URL exists in the process.
**Related, today:** the whole open (including staged migration) runs synchronously on the main actor (`@MainActor static func makeContainerReportingRecovery`). A large migration blocks launch and risks the launch watchdog. `ModelContainer` is documented as `Sendable`, so creating it off the main actor is allowed; `ModelContext` and model objects are not Sendable and must be created and used on one actor. [DOC] https://developer.apple.com/documentation/swiftdata/modelcontainer. Move the open into a nonisolated async function that returns the container, and keep every context on the main actor. `MigrationPlan`'s static members are already `nonisolated`, and migration closures must not capture main-actor state.
**Phase:** L1 (design), iPad later.

---

## Critical Pitfalls: A3-1 (`#Index` as SchemaV6)

### Pitfall A3-1-a: `#Index` does not change the version hash, so existing stores never get the index
**What goes wrong:** Experiments with a three-version plan (V1 to V2 to V3, where V3 differs from V2 only by `#Index` on a date attribute):
- The entity version hash stored in `Z_METADATA` is identical with and without `#Index`. [EXP]
- A store written under V2, opened with a plan containing `.lightweight(V2 to V3)` or `.custom(V2 to V3, didMigrate: ...)`, opens without error but no stage runs: `didMigrate` never prints, `NSStoreModelVersionIdentifiers` stays `["2.0.0"]`, and the table has no index. [EXP]
- A fresh install on the V3 plan does create the index (`Z_Ev_SwiftDataIndexOnBinaryd`). [EXP]
- Adding `@Attribute(hashModifier: "...")` to the indexed property changes the hash. The same V2 store then migrates, the identifier becomes `["3.0.0"]`, the index exists and existing rows are kept. [EXP]
So the plan "SchemaV6 + MigrationStage" passes all migration tests that only check "opens, data preserved", and still ships without the performance benefit to every existing user, while new installs differ from upgraded installs.
Apple documents the macro and the `hashModifier` parameter only as symbol pages with no discussion. [DOC] https://developer.apple.com/documentation/swiftdata/index(_:)-74ia2, https://developer.apple.com/documentation/swiftdata/schema/attribute/hashmodifier. No Apple text says whether an index participates in the hash. Treat the experiment as the evidence and pin it.
**Prevention:**
- Put `@Attribute(hashModifier: "<stable string>")` on `consumptionDate` in the V6 live class. Keep it in every later schema that carries the index; changing the string later is a hash change and needs a new stage.
- Use a lightweight stage (verified sufficient for index creation once the hash differs). A custom stage adds no value here.
- Pin with a test: seed a V5 store from the frozen snapshot, open with the live plan, then assert (a) `didRecover == false`, (b) stored `NSStoreModelVersionIdentifiers == ["6.0.0"]`, (c) `sqlite_master` contains an index on the `ZCONSUMPTIONDATE` column, (d) row counts and sampled values unchanged.
- Also test a fresh install and compare its index set with the upgraded store's.
**Warning signs:** `NSStoreModelVersionIdentifiers` still `5.0.0` after launching the V6 build; `EXPLAIN QUERY PLAN` for a date-range fetch still scans; no `Z_..._SwiftDataIndexOn...` index in an upgraded store.
**Phase:** A3-1, after L1.

### Pitfall A3-1-b: Reading the (accidental) harmlessness of an in-place `#Index` amend as permission
**What goes wrong:** In the experiment, amending a shipped V2 with only `#Index` (same version, no new stage) opened without `unknown model version`. Amending the same shipped V2 with a new attribute reproduced exactly the owner's incident: `Cannot use staged migration with an unknown model version.` (Core Data 134504). [EXP] The first result exists only because the hash is unchanged; it does not make an in-place edit safe and it creates the A3-1-a silent no-op.
**Prevention:** Keep the AGENTS rule as written: any change to the `@Model` shape or attribute options is a new version plus a new stage. Because `hashModifier` is an attribute option, adding it to a shipped class is also a hash change, so it belongs only in the new V6 class, and V5 must be frozen as a self-contained snapshot first.
**Phase:** A3-1.

### Pitfall A3-1-c: Duplicate checksum crash and shared unversioned models
**What goes wrong:** Developers report `NSInvalidArgumentException: Duplicate version checksums across stages detected` when a newer `VersionedSchema` has content identical to an older one (typically a V2 declared with the same model types as V1). [DTS/3P] https://developer.apple.com/forums/thread/788198, https://blakecrosley.com/blog/swiftdata-migrations-guide. This matters here because a V6 without `hashModifier` has the same hash as V5. In this research's macOS 27.2 experiments an identical-hash V2 did not crash (it silently opened), so the crash is not reproduced on iOS 27; it may appear on other OS versions or stage shapes. [EXP]
A second DTS-confirmed trap: models shared between two versions without being wrapped in each `VersionedSchema` break migration when a related model changes ("Versioning Session and Team by wrapping them with their schema ... fixes the issue"). [DTS] https://developer.apple.com/forums/thread/826633
**Prevention:** V6 must (1) differ in hash (`hashModifier`), (2) contain a complete, self-contained copy of every model, (3) freeze V5 as its own snapshot types, not as typealiases to live types. Add a unit test that computes the hash per `VersionedSchema` and asserts all hashes in the plan are distinct.
**Phase:** A3-1.

### Pitfall A3-1-d: Frozen-snapshot fixtures are synthetic, so they cannot catch snapshot drift
**What goes wrong:** `drinkpulseTests/Domain/Persistence/MigrationFixtures*.swift` seeds legacy stores from the frozen `SchemaV1..V4` snapshot classes. That proves "the snapshot migrates", not "the store the shipped binary wrote migrates." If a snapshot ever differs by one attribute option from what was shipped (exactly the amended-V2 failure), every test is green and devices still break.
**Prevention:**
- Add a schema fingerprint test per shipped version: build a store from each snapshot and compare the stored entity version hashes (readable from `Z_METADATA`, key `NSStoreModelVersionHashes`) with values recorded at ship time in a committed constants file. Any drift fails the build. [EXP] shows how to read them.
- Capture real store files (main, `-wal`, `-shm`, sanitized or synthetic content) from each tagged release build before shipping the next schema, and commit them as fixtures. Test by copying the fixture to a temp directory first; opening a store mutates it (WAL checkpoint, version stamp).
- Keep `MigrationSweepTests` / `MigrationChainV1Tests` style chain tests, but include "V1 straight to live" and "each version straight to live".
**Phase:** A3-1 (and the L1 test foundation, since L1 reuses the harness).

### Pitfall A3-1-e: Index build time and migration on the main thread
**What goes wrong:** Building an index touches every row; the open runs synchronously on the main actor at launch. For a personal drink log (thousands of rows) this is milliseconds, but the same code path will also host later heavy stages, and the launch watchdog does not care about intent.
**Prevention:** Measure the V5 to V6 open on a store with the largest realistic dataset (several years of daily entries) using the existing performance test folder; move container creation off the main actor (Pitfall L1-i).
**Phase:** A3-1.

---

## Critical Pitfalls: L2 (HealthWriteHooks)

### Pitfall L2-a: Interleaved update and remove recreate an orphan Health sample
**What goes wrong:** `HealthWriteHooks.update` starts `Task { await service.update(event); try? save }` and `remove` starts a separate `Task` with captured values. `HealthService.runSerial` serializes per `event.uuid`, but the order in which two unstructured tasks reach it is not documented. If the remove runs first, `performRemoveSample` deletes the sample, then the pending `performUpdate` resolves "no sample", then `performWrite` writes a fresh sample for an event that no longer exists. The Health store now holds an orphan with `dp_event_uuid` of a deleted event, visible in Apple Health and not removed by anything (later "Delete all data" removes only samples reachable from existing events). [INF], matches the backlog's "needs an interleaved update/remove test".
**Prevention:**
- Make deletion sticky inside `HealthService`: record removed `eventUUID`s (in memory is enough within a session) and make `performWrite`/`performUpdate` check it after each `await` suspension point.
- In `performWrite`/`performUpdate`, re-check that the model still exists (a deleted model has `modelContext == nil`, the repository already has `ConsumptionEvent.isDetached`) before calling Health and before setting `healthKitUUID`.
- Test with a fake `HealthWriting` whose `save`/`delete` suspend on a continuation so the test controls the interleaving: update-then-remove, remove-then-update, double update, write-then-remove, all asserting the final fake store has zero samples for a removed event.
**Phase:** L2.

### Pitfall L2-b: `try? context.save()` hides failures and flushes unrelated pending changes
**What goes wrong:** After the await, `try? context.save()` saves the whole main context. (1) A save error (disk full, validation) is swallowed, contradicting the "typed errors, no `try?` unless a comment says why" rule. (2) Because the save is context-wide it also persists any other pending edit at that moment, for example a half-edited event in a screen that binds directly to the model. (3) The main context already autosaves; `autosaveEnabled` is true for `mainContext`. [DOC] https://developer.apple.com/documentation/swiftdata/modelcontext/autosaveenabled. The explicit save is therefore only needed to persist `healthKitUUID` promptly, and the value is a device-local cache by design (ADR-0011), so a lost save costs one extra Health query, not data.
(4) The task can outlive the model: `performWrite` assigns `event.healthKitUUID` after suspension. If the user deleted the event meanwhile, the assignment targets an invalidated model. SwiftData's behaviour for that is a runtime trap for deleted-and-saved models [INF]; verify with a test.
**Prevention:**
- Replace `try?` with `do/catch` that logs a category-only error through `Logger` (no event values, `privacy` defaults) and does not rethrow into the UI.
- Prefer writing the cache value back on the main actor in the same continuation after verifying the model is still attached, and rely on autosave or save only when `context.hasChanges` and nothing else is pending for the Edit screen. Decide with the owner whether the cache needs an explicit save at all.
- Keep the hooks `@discardableResult` handles only if tests await them; otherwise return the `Task` for tests via an injection point rather than relying on sleeps.
**Phase:** L2.

### Pitfall L2-c: HealthKit orphans after a store reset or recovery
**What goes wrong:** Health samples outlive the SwiftData store. After a recovery or app delete the samples remain, tagged with `dp_event_uuid` (ADR-0011). Re-adding or restoring events relinks by that metadata (good, idempotent). But samples whose events are gone cannot be removed by "Delete all data", which iterates existing events (`removeAllSamples(of: events)`); after a recovery the event list is empty, so the orphans are unreachable. HealthKit writes also continue while the device is locked and are cached until unlock, so a write issued around a store reset can land later. [DOC] https://developer.apple.com/documentation/healthkit/protecting-user-privacy ("your app can still write to the store, even when the phone is locked").
**Prevention:**
- After a recovery set a "Health may be out of sync" notice in the recovery UI; do not auto-delete samples.
- If bulk cleanup must work without events, delete by a query on this app's source and the `dp_event_uuid` metadata key. The exact predicate API (`HKQuery.predicateForObjects(from: HKSource)` or a metadata predicate) must be verified against Apple documentation before use. [INF] flagged unverified.
- When restoring from a snapshot, run the existing idempotent write path so relink prevents duplicates.
**Phase:** L1 (notice) and L2 (service behaviour).

---

## Critical Pitfalls: L3 (UI test stability)

### Pitfall L3-a: Deterministic defects labelled "flaky"
**What goes wrong:** Several L3 entries fail "when run alone" and "also fail before M1 at dbec0ecd": `SettingsAccessibilityAuditUITests` (contrast, `none#type=nil`), `EditDrinkAccessibilityAuditUITests` dark contrast on Price and ax5 Volume clipped. Accessibility audits evaluate a concrete screen state, so repeatable failures are findings about the product or about audit scope, not timing noise. [DOC] The audit checks include contrast, hit region, element description and detection. https://developer.apple.com/documentation/accessibility/performing-accessibility-audits-for-your-app
**Prevention:** Triage first: run each failing test three times in isolation. Fails 3 of 3 means a real defect or an audit-scope question (fix the UI, or exclude a known system element with a narrow issue handler and a recorded reason); passes sometimes means a timing or state problem. Never blanket-ignore an audit type. The ax5 clipping and Price contrast are product bugs that need UI changes and likely owner design input (HIG contrast), not test edits.
**Phase:** L3. Do this triage before L1 UI tests are written, so the L1 notice and restore screens get a trustworthy UI-test base.

### Pitfall L3-b: Matching system UI by localized label under a Polish simulator
**What goes wrong:** The simulator's system locale is Polish. System alerts and share/save sheets use Polish strings, and typographic characters (curly apostrophe U+2019 in "Don't Allow") break straight-quote queries. [3P] https://useyourloaf.com/blog/handling-system-alerts-in-ui-tests/ suggests indexing buttons (`alert.buttons.element(boundBy:)`) instead of labels.
**Related facts:**
- `addUIInterruptionMonitor` handlers run only when an interruption blocks an interaction and the test then interacts with the app; an expected alert must not use a monitor, and a monitor returning false lets others run. [DOC] https://developer.apple.com/documentation/xctest/handling-ui-interruptions ; [3P] the Use Your Loaf article. A monitor registered in `setUp` that never gets a triggering tap does nothing.
- Number and date formats follow the system locale unless launch arguments override it. One test already passes `-AppleLocale` and `-AppleLanguages (en)` (`OnboardingLocaleDefaultUITests`); other tests that assert displayed decimals or dates (History calendar, Export) may differ under Polish.
**Prevention:** Key off accessibility identifiers and element position for system UI, never labels; centralize `launchArguments` (`-AppleLanguages (en)`, `-AppleLocale en_US`) in one shared launch helper, with a small dedicated Polish-locale suite so locale bugs are still caught.
**Phase:** L3.

### Pitfall L3-c: Timing, animation and state leakage
**What goes wrong:** `waitForExistence(timeout:)` with short fixed timeouts races animations (tab bar reveal, sheet presentation, calendar decoration). `@AppStorage` writes made during a test persist in the simulator's app container between tests (a launch argument like `-dp_onboarding_done YES` overrides reads but a toggle written by the UI is stored), so a dark-mode or Health toggle set by one test can leak to the next. [INF] verify against `UITestSeed` and the `dp_color_scheme` key. Parallel clones: the M10 retry showed two tests that fail only in parallel (`ReminderSettingsUITests` toggle, `DeleteAllDataUITests`); the scheme keeps `parallelizable = "NO"`.
**Prevention:** Wait on a condition tied to a stable identifier with a generous but bounded timeout and no `sleep`; disable animations for tests where product code honours it (Reduce Motion per project rules) only if the flows under test do not depend on them; reset persisted defaults in launch (`-dp_*` keys) per test; keep UI tests serial until each failing parallel pair has a named cause. Run one UI class per run (the owner rule).
**Phase:** L3.

### Pitfall L3-d: Skipped and crash-prone D1 tests re-enabled by accident
**What goes wrong:** The scheme skips two `SheetDismissTabSwitchUITests` methods that crash the iOS 27 simulator. `RunSomeTests` with a class selection runs skipped methods anyway (todo text). A "run the whole class to check L3" step will crash the runner and look like flakiness.
**Prevention:** Select explicit method identifiers when running that class; keep the skip entries until D1 is resolved; classify every blink as crash or flicker first (the todo's resume recipe step 2).
**Phase:** L3, L4.

---

## Critical Pitfalls: L4 (Dashboard flash after sheet dismissal)

### Pitfall L4-a: Chasing the wrong layer, or treating simulator results as device evidence
**What goes wrong:** Two separate symptoms are recorded: a device and simulator whole-screen blink (about one second, since iOS 26), and an intermittent iOS 27 simulator crash in private `DesignLibrary` (`MaterialProviderBox.resolveLayers`, `EXC_BREAKPOINT`). A crash plus relaunch also looks like a blink. The earlier `GlassEffectContainer` change fixed neither.
**Known causes and leads on iOS 26/27 (none confirmed for this app):**
- Interactive or programmatic sheet dismissal triggers a layout pass of the view behind it: `_UIHostingView.layoutSubviews` to `ViewGraph.updateOutputs`, main-thread spike that scales with view complexity, not caused by `body` re-evaluation. Apple DTS offers a hypothesis (layout scheduled at gesture lift-off) and suggests `LazyVStack` plus `.geometryGroup()` per row; nobody reported whether it helps. [DTS] https://developer.apple.com/forums/thread/822769 (feedback FB22501630)
- A Liquid Glass control can render as a solid black pill after a `Menu` dismisses, then recover; no confirmed cause or workaround. [DTS/3P] https://developer.apple.com/forums/thread/826863
- Liquid Glass tab bar keeps the glass appearance derived from the previous tab until scroll. [3P] https://developer.apple.com/forums/thread/834761
- A UIKit `UITabBarController` recreated while fully obscured by a fullscreen modal renders its glass wrongly; the poster says SwiftUI `TabView` is not affected. [3P] https://developer.apple.com/forums/thread/824566. This is the most relevant lead because DrinkPulse uses a UIKit tab shell (ADR-0014). Hypothesis H7 to test: does presenting or dismissing Add Drink cause `UIKitTabShell.makeUIViewController` or the tab controller to run again, or the shell representable to update?
- Dashboard cards use `glassEffect` inside `GlassEffectContainer`; the todo's external leads (a `glassEffect` inside a `Button` label crashing, glass recreated on refocus painting one frame wrong) are unverified third-party reports.
**Prevention:**
- Diagnose on the affected device first with a method that separates causes: screen recording at the display refresh rate plus Instruments (SwiftUI and Animation Hitches templates), count `makeUIViewController`/`body` evaluations through the existing `ViewLoadLogger`, then toggle one variable at a time (no `glassEffect`, `.regularMaterial` control, sheet vs no sheet, Reduce Transparency on). The pre-registered video metric in `09-FLASH-DIAGNOSIS.md` is the right protocol.
- Do not treat the simulator as proof of absence. The todo records the symptom as device-only for the owner's iPhone 15 Pro Max while the simulator can be fine.
- `@Query` re-fetch after Add Drink is an unlikely primary cause: the blink also follows Cancel (no insert) in the repro. [from the todo; not re-verified here]
- Time-box. An acceptable outcome is "documented, minimized, Feedback filed with the minimal repro" rather than an app-side hack that adds UIKit. AGENTS forbids extending UIKit without approval.
**Phase:** L4, last. Needs the owner's physical device (note the simulator-only rule in project memory; this is the one place a device session is required and must be requested explicitly).

---

## Moderate Pitfalls

### Pitfall M-1: Future CloudKit interaction with recovery and dedupe
**What goes wrong:** CloudKit is OFF but the design must be ready. Moving the store aside and creating an empty one is not a local delete (no history tombstones), so it should not propagate deletions [INF]; but the fresh store re-imports the full cloud history, while the post-recovery fallback has already created a default `UserProfile` and possibly events, giving duplicates. Local `context.delete` flows (`RecordDeduplicator`, Delete all data) would then propagate to every device. Developers report old CloudKit data repopulating after a local reset; DTS says SwiftData+CloudKit exposes no zone API, so a real reset needs the Core Data layer (`purgeObjectsAndRecordsInZoneWithID`). [DTS] https://developer.apple.com/forums/thread/787019. Signing out of iCloud can also wipe the local store by design, which looks identical to "store emptied" but must not run the recovery UI. [3P] https://developer.apple.com/forums/thread/811294. Apple TN3164 is the reference for how the container imports and exports. https://developer.apple.com/documentation/technotes/tn3164-debugging-the-synchronization-of-nspersistentcloudkitcontainer
**Prevention:** Keep recovery logic behind a flag that is CloudKit-aware before L10: when CloudKit is ON, a diagnosis of "empty store" must first wait for the initial import; never run dedupe deletes before the import settles; add `uuid`-merge tests that cover "profile created before import". Do not build any recovery step now that assumes a purely local world without noting this. Whether `#Index` has any effect on the CloudKit mirror is not documented in anything read here. [INF], unverified.
**Phase:** L1 design notes; real work belongs to the later CloudKit milestone.

### Pitfall M-2: Privacy of diagnostic sharing
**What goes wrong:** A "share diagnostics" button for store recovery tends to attach logs, error descriptions, file paths, store sizes, and sometimes the snapshot. Thrown errors and Core Data console output include `NSFilePath` (the container path) and migration details; row counts and timestamps are health-adjacent data under project rules. Whether `OSLogStore` entries from the same process show `.private` interpolations unredacted is not established here. [INF] treat as sensitive.
**Prevention:** Build the diagnostic payload from an allowlisted struct: diagnosis enum, schema identifiers, OS and app version, free-space bucket, protection state, counts rounded to buckets or omitted. Do not attach error `localizedDescription` or paths, do not attach any store file, and never auto-send. Exporting a snapshot is a separate explicit "export my data" action (sensitive output per AGENTS). Add a unit test that the payload type has no free-form string fields.
**Phase:** L1.

### Pitfall M-3: Duplicate schema version identifiers and ordering
**What goes wrong:** Reusing a version number or listing schemas out of order produces confusing staged-migration errors. [DTS] The consequences of a wrong `versionIdentifier` thread (https://developer.apple.com/forums/thread/792049) could not be fetched for this research, so only its existence is noted. Custom stages that do not call `try context.save()` can re-run or leave partial work; errors thrown in `willMigrate`/`didMigrate` abort the migration. [3P] https://blakecrosley.com/blog/swiftdata-migrations-guide
**Prevention:** Plan unit tests for uniqueness and monotonic ordering; the existing `v1ToV2`/`v2ToV3` stages already save and fetch the V2/V3 snapshot types (keep that convention: stage closures must use the frozen types of the destination schema, never live classes).
**Phase:** A3-1 and L1 tests.

### Pitfall M-4: Large files and the 300-line rule
**What goes wrong:** `StoreBootstrap.swift` is 182 lines; adding diagnosis, restore, retention and notice logic in place will pass 300 lines and mix pure logic with file IO. **Prevention:** put the diagnosis in a pure `StoreDiagnosis` value type (probes injected as closures, as `moveItem` already is), keep file operations in a `StoreFileSet`, retention in its own type. This also keeps Domain-layer coverage at 100% reachable.
**Phase:** L1.

### Pitfall M-5: Test coverage and UI-test requirement for the new recovery UI
**What goes wrong:** AGENTS requires a UI test for every user-facing change. The recovery notice and restore flow need a way to force a failed open; production code must not gain a back door. **Prevention:** reuse the launch-argument seeding pattern (`UITestSeed`) gated on a launch argument and compiled out of Release (as the Developer menu already is), seed a corrupt or newer-version store file at a temp URL, and assert on the visible notice. Remember the full-suite rule: propose, never start.
**Phase:** L1.

---

## Minor Pitfalls

- **Opening a store mutates it.** Even the read-only metadata probe checkpointed the WAL in the experiment. Probe a copy when evidence must stay pristine.
- **Log fields.** The existing `domain`/`code` fields add no information (always `SwiftData.SwiftDataError` / 1). Replace them with the diagnosis enum name.
- **Timestamp-based folder names.** Already includes a random suffix; keep it (two recoveries in one second).
- **`onboardingDone` and `UITestSeed`.** The UI-test seeding path uses a separate container path (`UITestSeed.makeContainer`); recovery code in `StoreBootstrap` is bypassed in UI tests unless the test seeds a failing file through the real path.
- **Index naming.** SwiftData names the index `Z_<Entity>_SwiftDataIndexOnBinary<attr>`; assert the column, not the name, in tests, in case the naming changes between OS versions. [EXP]

---

## Phase-Specific Warnings

| Phase topic | Likely pitfall | Mitigation |
|-------------|---------------|------------|
| Test foundation (new, first) | Synthetic-only fixtures; host-vs-simulator mismatch of the experiments here | Schema fingerprint tests, real fixtures from tagged builds, iOS 27 simulator characterization tests for every error category |
| L1 store recovery | Moving healthy stores (transient, newer, amended); metadata-less errors; snapshot eviction; backup exposure; profile/flag divergence; per-scene container | StoreDiagnosis from probes; newer-version guard; non-empty-snapshot retention; backup decision ADR; explicit `didRecover` state; process-level single-flight container |
| A3-1 `#Index` | Silent no-op on existing stores; in-place amend; duplicate checksum | `hashModifier` on the indexed attribute, new V6 + lightweight stage, `sqlite_master` and identifier assertions, hash-distinct test |
| L2 Health hooks | Orphan samples from reordering; swallowed save; deleted-model write | Sticky removal in `HealthService`, attachment check after each await, `do/catch` with category log, controllable fake for interleavings |
| L3 UI tests | Real defects mislabelled flaky; Polish locale labels; state leakage; accidentally running skipped crash tests | 3x isolated triage; identifier-based system UI; shared English launch helper plus a Polish suite; explicit method ids |
| L4 flash | Wrong layer; simulator-only evidence; UIKit shell recreation unmeasured | Device recording plus Instruments, one-variable-at-a-time, H7 (shell recreation), time-box and Feedback outcome |
| CloudKit readiness (note only) | Duplicates after fresh import; dedupe deletes propagate | Merge tests, wait for import, no recovery assumptions that need a local-only world |

## Recommended order (pitfall-driven)

1. Test foundation (fingerprints, real fixtures, simulator error characterization). Shared by L1 and A3-1.
2. L3 triage (cheap, unblocks trustworthy UI tests for L1).
3. L1 recovery hardening (before any new schema ships).
4. A3-1 V6 with `hashModifier`, only after L1 is in place so a bad V6 open cannot move data.
5. L2 Health hooks (independent; can run in parallel with 3 or 4).
6. L4 flash (device-only; last, time-boxed).

## Experiments run during this research

All on the macOS 27.2 host with a standalone SwiftData executable (scratch directory, not part of the repository), plain `ModelContainer(for:migrationPlan:configurations:)`. Not run on the iOS 27 simulator.

| # | Question | Result |
|---|----------|--------|
| 1 | Does adding `#Index` only (lightweight or custom stage) migrate an existing store and build the index? | Opens, no stage runs, identifier stays at the old version, no index. Fresh install gets the index. |
| 2 | Same, with `@Attribute(hashModifier:)` on the indexed property | Stage runs, identifier becomes the new version, index created, row kept. |
| 3 | Amend a shipped version with `#Index` only (same version number) | Opens without error. |
| 4 | Amend a shipped version with a new attribute (same version number) | `Cannot use staged migration with an unknown model version.` (134504), thrown as `SwiftDataError.unknownDataStoreSchema`. Reproduces the owner's incident. |
| 5 | Downgrade: V3 store opened by a plan knowing V1 and V2 | Same `unknownDataStoreSchema`. |
| 6 | Corrupt, truncated, unreadable, read-only-directory stores | All `SwiftDataError.loadIssueModelContainer`; thrown value has no underlying error; Core Data console shows 259/26, 11, 257, 513. |
| 7 | `metadataForPersistentStore` on newer, garbage, unreadable, missing stores | Identifiers `["3.0.0"]`; 259; 260; 260. Checkpoints the WAL. |
| 8 | Copy only the main store file after a clean exit | 0 rows; the full three-file set has 1 row. |
| 9 | Identical-content V2 declared after V1 (checked for the duplicate-checksum crash) | Not reproduced on this OS. |

Re-run 1, 2, 4, 5 and 6 as repository tests on the iOS 27 simulator before depending on them.

## Open items needing a decision or later research

- Owner: exclude `RecoveredStores/` from backup or not (Pitfall L1-g).
- Owner: post-recovery profile remedy (restore from snapshot vs profile-only onboarding step) (Pitfall L1-h).
- Verify on the simulator: iOS 27 behaviour of experiments 1 to 7; meaning of `backwardMigration`; whether a rename of a protected store file succeeds before first unlock.
- Verify in Apple documentation before use: SQLite backup or `VACUUM INTO` for live copies; the HealthKit source or metadata predicate for bulk orphan cleanup; any Apple text on `#Index` and the version hash.
- L4 needs the owner's device; D1 hypotheses H1 to H7 are untested.

## Sources

Apple documentation (read through Xcode MCP DocumentationSearch or developer.apple.com):
- SwiftDataError (member list): https://developer.apple.com/documentation/swiftdata/swiftdataerror
- unknownDataStoreSchema (iOS 27 only, otherwise loadIssueModelContainer): https://developer.apple.com/documentation/swiftdata/swiftdataerror/unknowndatastoreschema
- backwardMigration, loadIssueModelContainer (empty discussion): https://developer.apple.com/documentation/swiftdata/swiftdataerror/backwardmigration , https://developer.apple.com/documentation/swiftdata/swiftdataerror/loadissuemodelcontainer
- MigrationStage, SchemaMigrationPlan, VersionedSchema, Index macro, Attribute hashModifier: https://developer.apple.com/documentation/swiftdata/migrationstage , https://developer.apple.com/documentation/swiftdata/index(_:)-74ia2 , https://developer.apple.com/documentation/swiftdata/schema/attribute/hashmodifier
- ModelContainer (Sendable), ModelContext autosave: https://developer.apple.com/documentation/swiftdata/modelcontainer , https://developer.apple.com/documentation/swiftdata/modelcontext/autosaveenabled
- Store metadata API: https://developer.apple.com/documentation/coredata/nspersistentstorecoordinator/metadataforpersistentstore(type:at:options:)
- Data protection: https://developer.apple.com/documentation/foundation/fileprotectiontype/completeuntilfirstuserauthentication , https://developer.apple.com/documentation/uikit/uiapplication/isprotecteddataavailable
- Backup: https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup , https://developer.apple.com/documentation/foundation/using-the-file-system-effectively
- HealthKit while locked: https://developer.apple.com/documentation/healthkit/protecting-user-privacy
- XCTest interruptions and accessibility audits: https://developer.apple.com/documentation/xctest/handling-ui-interruptions , https://developer.apple.com/documentation/accessibility/performing-accessibility-audits-for-your-app
- CloudKit sync debugging: https://developer.apple.com/documentation/technotes/tn3164-debugging-the-synchronization-of-nspersistentcloudkitcontainer

SQLite: https://www.sqlite.org/wal.html

Apple Developer Forums (DTS replies marked [DTS]): 
- Staged migration, shared unversioned models (DTS): https://developer.apple.com/forums/thread/826633
- iOS 26.1 store no longer opens (DTS): https://developer.apple.com/forums/thread/806161
- Duplicate version checksums: https://developer.apple.com/forums/thread/788198
- Interactive sheet dismissal layout hitch (DTS): https://developer.apple.com/forums/thread/822769
- Liquid Glass menu black flash: https://developer.apple.com/forums/thread/826863
- Glass tab bar not updating on tab switch: https://developer.apple.com/forums/thread/834761
- UITabBar glass after fullscreen modal: https://developer.apple.com/forums/thread/824566
- CloudKit data repopulating after local reset (DTS): https://developer.apple.com/forums/thread/787019
- iCloud sign-out wipes local store: https://developer.apple.com/forums/thread/811294
- destroyPersistentStore leaves -wal/-shm: https://developer.apple.com/forums/thread/741362

Third-party: https://blakecrosley.com/blog/swiftdata-migrations-guide , https://useyourloaf.com/blog/handling-system-alerts-in-ui-tests/ , https://mertbulan.com/programming/never-use-swiftdata-without-versionedschema

Project sources read: `drinkpulse/Domain/Persistence/StoreBootstrap.swift`, `MigrationPlan.swift`, `RecordDeduplicator.swift`, `drinkpulse/Services/HealthWriteHooks.swift`, `HealthService.swift`, `drinkpulse/drinkpulseApp.swift`, `docs/decisions/0011`, `0012`, `docs/DEVLOG.md` (2026-06-28 hotfix, SchemaV3), `.claude/context/open-questions.md`, `.planning/AUDIT-BACKLOG-2026-11-30.md`, `.planning/todos/pending/2026-09-18-diagnose-dashboard-flash-after-sheet-dismissal.md`.
