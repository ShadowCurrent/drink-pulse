# Architecture Patterns

**Domain:** Store-open safety net, recovery and restore, Health write error handling, and one schema migration for an offline-first SwiftData iOS app (milestone v1.5 Reliability Hardening)
**Researched:** 2026-12-06
**Overall confidence:** MEDIUM-HIGH (current flow and integration points HIGH, read from code; error classification MEDIUM, must be pinned by characterization tests; `#Index` migration behaviour LOW, needs a spike)

## How to read this file

1. "Current flow (as built)" maps store-open, failure and recovery with file:line.
2. "Gaps found while mapping" lists defects in the current flow that the roadmap must cover. Two of them are not in the milestone brief.
3. "Key decisions" compares options and gives one recommendation each.
4. "Component boundaries", "Data flow" and "New vs modified" are the integration contract.
5. "Suggested build order" is the dependency-ordered phase list for the roadmapper.

Line numbers refer to the tree at commit cc631456 (branch `gsd/v1.5-milestone`).

---

## Current flow (as built)

### Store open, failure, recovery

| Step | Where | What happens |
|------|-------|--------------|
| 1 | `drinkpulse/drinkpulseApp.swift:41,68` | `@State containerState = .loading`; `.task { await loadContainerIfNeeded() }` runs after the first frame. |
| 2 | `drinkpulseApp.swift:81-89` | UI-test path: `UITestSeed.makeContainer` builds an **in-memory** container (`UITestSeed.swift:95-101`). It bypasses `StoreBootstrap`, so no UI test can reach recovery today. |
| 3 | `drinkpulseApp.swift:90-92` | `StoreBootstrap.productionConfiguration` (`StoreBootstrap.swift:19-21`, default URL, `cloudKitDatabase` left at `.automatic`, no entitlement so sync is off). Logs whether a store pre-existed. |
| 4 | `drinkpulseApp.swift:94` -> `StoreBootstrap.swift:24-29` | `makeContainer` calls `makeContainerReportingRecovery(...).container`. **`didRecover` is dropped here (line 28).** |
| 5 | `StoreBootstrap.swift:44` | First open: `ModelContainer(for:migrationPlan: MigrationPlan.self, configurations:)`. Migration stages run **inside this init** (`MigrationPlan.swift:12-14`, stages at 16-68). There is no backup before it. |
| 6 | `StoreBootstrap.swift:46-50` | `catch` takes **every** error. Logs `NSError` domain and code only (no PII). No classification. |
| 7 | `StoreBootstrap.swift:51` -> `67-113` | `recoverStore`: creates `Application Support/RecoveredStores/<ISO8601>-<8 hex>/` (76-85), moves `.sqlite`, `-wal`, `-shm` one by one (92-97, order from `storeFiles` 123-127), all-or-nothing rollback (99-108, `rollBack` 140-162), logs (111), `trimRecoveredStores` keeps 3 newest by modification date (112, 164-181). |
| 8 | `StoreBootstrap.swift:52-54` | Second open creates a **fresh empty store** and returns `didRecover == true`. |
| 9 | `drinkpulseApp.swift:94-97` | Any throw (first open when recovery itself failed, or second open) -> `.failed(StartupError(underlying:))`. `StartupError.swift:14-17` **ignores the underlying error** and always maps to `.storeUnavailable`. |
| 10 | `drinkpulseApp.swift:62-63,101-109` | `.failed` shows `StartupErrorView` (`Features/Shell/StartupErrorView.swift`); Retry sets `.loading` and re-runs the whole sequence from step 3. |
| 11 | `drinkpulseApp.swift:58-61` | `.ready(container)` -> `RootShellView().modelContainer(container)`. No recovery information reaches any view. |

### What the app does with the empty store after recovery

| Where | Behaviour |
|-------|-----------|
| `Features/Shell/RootShellView.swift:27,52-55,189` | `onboardingDone` (`@AppStorage`, key `dp_onboarding_done`, `DesignSystem/AppStorageKeys.swift:4`) is read from UserDefaults, which recovery does not touch. It stays `true`. Onboarding does not show. |
| `RootShellView.swift:82-83` -> `Features/Shell/ShellStartup.swift:12-19` | `ShellStartup.run` only runs `RecordDeduplicator.sweep`. Nothing creates a `UserProfile`. |
| `Features/Settings/SettingsView.swift:9-13` | `profiles.first == nil` renders `ProgressView()` forever. This is OBS-C (`.planning/milestones/v1.4-phases/11-ios-27-release-verification/11-DECISION-OBS-C.md`). |
| `docs/decisions/0012-onboarding-single-source-of-truth.md` ("Accepted risk T-3-02") | Already names the state "onboardingDone true with zero UserProfile rows, no in-app recovery path". Store recovery is the first real producer of that state. |
| `Features/Settings/DeleteAllData.swift:77` -> `StoreBootstrap.swift:115-118` | Only consumer of `RecoveredStores/`: `clearRecoveredStores` deletes all snapshots after a successful Delete All Data. **Nothing reads or restores a snapshot.** |

### Health write hooks (L2)

| Where | Behaviour |
|-------|-----------|
| `Services/HealthWriteHooks.swift:11-17,20-26` | `write` / `update` start an unstructured `Task` (inherits MainActor) that awaits the service and then runs `try? context.save()`. The failure is discarded. The `Task` handle is returned `@discardableResult` and no production caller keeps it. |
| `HealthWriteHooks.swift:29-36` | `remove` captures `healthKitUUID` and `uuid` up front, so it survives the event being deleted. `write` and `update` capture the model itself. |
| `Features/AddDrink/DrinkDetailInputView+Logic.swift:68`, `Features/History/EditEventView+Actions.swift:28`, `Features/History/EventActions.swift:30,42` | The four call sites. Add Drink and Edit do **not** save explicitly (`EventActions.logAgain` does, with logging, lines 25-29). When Health write is enabled the hook's delayed `try? save` is the only explicit save of the user's edit, and it runs only after the Health call returns. |
| `Services/HealthService.swift:44-58,100-127` | Serialized per `event.uuid` (`runSerial`). `performWrite` and `performUpdate` read `event.uuid`, `pureAlcoholGrams` and write `event.healthKitUUID` after `await`s, with no check that the event is still attached (`ConsumptionEvent+Detached.swift:9` has `isDetached`). |
| `docs/decisions/0011-...md` decisions 3 and 4 | `healthKitUUID` is a device-local cache; Health ops are best-effort and never block the app. This bounds how loud a link-save failure may be. |

---

## Gaps found while mapping

These are findings beyond the milestone brief. The roadmapper should treat G1 and G2 as scope for L1.

| ID | Gap | Evidence | Impact |
|----|-----|----------|--------|
| G1 | **A recovery notice driven by the in-flight `didRecover` flag would be lost.** If `recoverStore` succeeds and the second open then throws (`StoreBootstrap.swift:52`), the app shows `.failed`. The files are already moved. Retry opens a fresh store with `didRecover == false`, so the app starts empty with no notice. The same happens if the process is killed between the move and the second open. | `StoreBootstrap.swift:51-54`, `drinkpulseApp.swift:97,102-109` | Silent data loss from the user's point of view. The notice must be derived from **persisted** snapshot state, not from a return value. |
| G2 | **Narrowing the allowlist leaves a dead end.** Non-allowlisted errors rethrow to `.failed`, where Retry re-runs the same failing open forever. `StartupError` carries no distinction (`StartupError.swift:14-17`). | `StartupError.swift`, `StartupErrorView.swift` | A permanently failing, non-allowlisted store traps the user with only "Retry" and "Share Diagnostic Details". |
| G3 | **The existing recovery test depends on the catch-all.** `StoreBootstrapTests.makeContainer_unreadableStore_recoversAndReturnsFreshContainer` (`drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift:36-60`) sets permissions `0o000`, which is a transient/permission class error and must **not** recover under an allowlist. The corrupted-header fixture (`NSSQLiteErrorDomain` 26, recorded in `.planning/milestones/v1.4-phases/10-data-platform-integration-modernization/10-01-SUMMARY.md:111`) is the right recovery fixture. | `StoreBootstrapTests.swift` | Test rewrite is part of L1, not collateral damage. |
| G4 | **ADR-0012 decision 3 and the code disagree.** The ADR says any delete-all flow MUST set `onboardingDone = false`. `DeleteAllData.run` (`Features/Settings/DeleteAllData.swift:49-65`) resets the profile to defaults and leaves `onboardingDone` untouched. | ADR-0012 section "Decision" item 3; grep shows `onboardingDone` is written only at `RootShellView.swift:54`. | Doc/code contradiction. Surface to the owner; it also frames the onboarding-after-recovery decision. |
| G5 | **Restore fidelity limits of the JSON path.** `ExportRecord` has no template reference and no `healthKitUUID` (`Domain/DataTransfer/ExportRecord.swift:3-17`). `DataImporter.upsertProfile` applies the incoming profile unconditionally, not last-write-wins (`DataImporter.swift:147-156`). | `DataImporter.swift`, `ExportRecord.swift` | Reusing the importer is cheap but needs an explicit profile merge policy, and the event-to-template link is lost (accepted, see Decision 4). |
| G6 | **UI tests cannot exercise any of this.** The UI-test container is in-memory (`UITestSeed.swift:95-101`), so "UI test required for user-facing features" (AGENTS.md) needs a seeded-snapshot launch hook. | `UITestSeed.swift` | New hook is in scope for the recovery UI phase. |
| G7 | **The owner's real snapshot is the first acceptance fixture.** The device-loss incident (DEVLOG "SchemaV3: fix amend-in-place migration break", 2026-06-28) left snapshots in `RecoveredStores/` (at most 3 kept). A restore engine that only passes on synthetic stores has not been validated. | `docs/DEVLOG.md:3187-3196`, `.claude/context/open-questions.md:141-170` | Device acceptance step, owner action. |

---

## Recommended Architecture

Three additions around the existing open path, none of which add a repository layer or a second persistence stack:

```
drinkpulseApp.loadContainerIfNeeded
   |
   v
StoreBootstrap.makeContainer(schema:, configuration:)          [MODIFIED, split into +Recovery]
   |
   |-- 1. PreMigrationBackup.createIfNeeded(url, marker)       [NEW]  copy files if schema marker != current
   |-- 2. ModelContainer(..., migrationPlan: MigrationPlan)    [unchanged call]
   |      \-- success --> SchemaVersionMarker.record(current)  [NEW]
   |-- 3. catch --> StoreOpenFailure.classify(error)           [NEW, pure, nonisolated]
   |        |-- .unknownSchema / .corruptStore  --> recoverStore (existing mechanics)
   |        |         \--> StoreSnapshotCatalog.writeManifest [NEW] state = pending
   |        |         \--> second open --> marker.record
   |        \-- anything else --> throw typed StartupError    [MODIFIED] -> .failed (Retry; no move-aside)
   v
ContainerLoadState.ready(container)                            [UNCHANGED shape]
   |
   v
RootShellView.onAppear -> ShellStartup.run                     [MODIFIED]
   |-- RecordDeduplicator.sweep (existing)
   \-- ProfileInvariant: onboardingDone && no profile -> placeholder profile   [NEW]

StoreRecoveryService (@MainActor, Services/)                   [NEW]
   |-- pendingSnapshots()  <-- StoreSnapshotCatalog (disk is the truth)
   |-- restore(snapshot, into: liveContext)
   |       copy to temp -> open scratch container (migration plan, cloudKitDatabase .none)
   |       -> BackupExport(events/templates/profile).encoded()
   |       -> DataImporter.importData(..., profilePolicy: .lastWriterWins) -> live context
   \-- dismiss / delete snapshot
```

The recovery state of record is **the snapshot folder on disk** (folder plus `manifest.json`). `ContainerLoadState` keeps its three cases. Views read recovery state through an environment-injected service, the same way `healthService` is injected (`@Entry`, `Services/HealthServiceEnvironment.swift`).

### Component Boundaries

| Component | Layer / path | Responsibility | Communicates with |
|-----------|--------------|----------------|-------------------|
| `StoreOpenFailure` (NEW) | `Domain/Persistence/StoreOpenFailure.swift` | Pure `nonisolated` function `classify(_ error: Error) -> Kind`, walks the `NSUnderlyingError` chain. `Kind` = `unknownSchema`, `corruptStore`, `newerSchema`, `outOfSpace`, `lockedOrBusy`, `unknown`. `mayMoveAside` is true only for `unknownSchema` and `corruptStore`. | `StoreBootstrap`, `StartupError` |
| `PreMigrationBackup` + `SchemaVersionMarker` (NEW) | `Domain/Persistence/PreMigrationBackup.swift` | Decides "migration may be needed" from a stored marker, copies `.sqlite` / `-wal` / `-shm` before the first open, trims to 1 backup, records the marker after a successful open. Roots and `UserDefaults` injected for tests. | `StoreBootstrap`, `StoreSnapshotCatalog` |
| `StoreSnapshot`, `StoreSnapshotCatalog` (NEW) | `Domain/Persistence/` | Value type (`id`, `kind` recovered or pre-migration, `date`, `state` pending, restored, dismissed) plus the on-disk `manifest.json`. List, mark, delete, trim, clear. Folder without manifest = pending (covers snapshots that already exist on the owner's device). | `StoreBootstrap`, `StoreRecoveryService`, `DeleteAllData` |
| `StoreBootstrap` (MODIFIED) | `Domain/Persistence/` | Orchestrates backup, open, classify, recover, open, marker. Mechanics (`recoverStore`, `rollBack`, `trim`) move to `StoreBootstrap+Recovery.swift` to stay under 300 lines. | all of the above |
| `StartupError` (MODIFIED) | `Domain/Persistence/StartupError.swift` | Maps `StoreOpenFailure.Kind` to user-facing cases (`storeUnavailable`, `outOfSpace`, `storeLocked`, `newerVersion`, `backupFailed`). `diagnosticSummary` stays category-only. | `StartupErrorView`, `drinkpulseApp` |
| `StoreRestore` (NEW) | `Domain/Persistence/StoreRestore.swift` | Copies a snapshot to a temp dir, opens it in a scratch `ModelContainer`, builds `BackupExport`, calls `DataImporter`. Deletes the temp copy in `defer`. | `DataImporter`, `BackupExport`, `MigrationPlan` |
| `StoreRecoveryService` (NEW) | `Services/StoreRecoveryService.swift` | `@MainActor` orchestration for views (ADR-0008 shape): pending snapshots, restore with progress state, dismiss, delete. Takes the live `ModelContext` as a method argument and never owns one (ADR-0004, same as `DeleteAllData.run(in:)`). Protocol over the file operations so tests inject a fake. | Dashboard card, Settings section |
| `UserProfileStore.ensurePlaceholder` (NEW method) | `Domain/Persistence/UserProfileStore.swift` | Creates a default profile with `modifiedDate` at the epoch so any real profile wins last-write-wins. | `ShellStartup`, `SettingsView` fallback |
| `DataImporter` (MODIFIED) | `Domain/DataTransfer/DataImporter.swift` | New parameter `profilePolicy: .alwaysApply` (default, today's behaviour for manual imports) or `.lastWriterWins` (restore). | `StoreRestore`, `DataSection` |
| `HealthWriteHooks` (MODIFIED) | `Services/HealthWriteHooks.swift` | Typed outcome, `do/catch` save with category-only log, detached-event guards. | `HealthService`, the four call sites |
| `SchemaV5` frozen, `SchemaV6` (NEW), `MigrationPlan` (MODIFIED), `ConsumptionEvent` (MODIFIED) | `Domain/Persistence/Schemas/`, `Domain/ConsumptionEvent.swift` | A3-1, see Decision 7. | `StoreBootstrap` |

### Data Flow

**Normal launch, no migration:** marker equals current -> no backup -> open succeeds -> marker unchanged -> shell -> `ShellStartup` sweeps -> done.

**Launch after an app update that changes the schema (migration needed):** marker differs -> `PreMigrationBackup` copies the three files into `PreMigrationBackups/<from>-<timestamp>/` -> open runs the migration plan -> on success the marker is updated and the backup stays until superseded -> on failure the error is classified (see below).

**Allowlisted open failure (unknown schema or corrupt file):** `classify` -> `recoverStore` moves the files (existing all-or-nothing code) -> manifest written with `state: pending` -> second open creates an empty store -> marker recorded -> shell shows a Dashboard card and a Settings row derived from `StoreSnapshotCatalog.pending()`. `onboardingDone` is untouched; `ShellStartup` inserts a placeholder profile because `onboardingDone && profiles.isEmpty`.

**Non-allowlisted open failure:** typed `StartupError` -> `.failed` -> `StartupErrorView` with a specific message (free space, unlock the device, update the app). Nothing is moved. Retry re-runs from the backup step; the backup step is idempotent (it skips when a backup for the same `from` version already exists).

**Restore:** user taps Restore on the card or Settings row -> `StoreRecoveryService.restore` -> copy snapshot files to a temp dir -> open scratch container with `migrationPlan` and `cloudKitDatabase: .none` (writable, because migration needs to write) -> fetch events, templates, profile -> `BackupExport.encoded()` (in memory, no file) -> `DataImporter.importData(_, into: liveContext, profilePolicy: .lastWriterWins)` -> save -> `RecordDeduplicator.sweep` -> manifest `state: restored` -> temp dir removed. The original snapshot is never opened in place, so a failed migration of the copy cannot damage the evidence.

---

## Key decisions with options

### Decision 1: Where error classification lives

| Option | Pros | Cons |
|--------|------|------|
| **A. Pure function in `Domain/Persistence` (recommended)** `StoreOpenFailure.classify(Error) -> Kind` | Fully unit-testable with fabricated `NSError` chains and with real errors from fixtures; satisfies the 100% Domain coverage target; reused by `StartupError` | Needs a characterization test to pin real iOS 27.2 error shapes |
| B. Inline `switch` in `makeContainerReportingRecovery` | No new file | Not testable without opening real stores; mixes policy with file mechanics |
| C. Classify by error message text | Catches "unknown model version" even if codes change | Locale and OS-version fragile; forbidden pattern for a safety decision |

**Recommendation: A.** The allowlist (what may move a store aside):

| Kind | Detection | Moves aside? | Basis |
|------|-----------|--------------|-------|
| `unknownSchema` | `catch SwiftDataError.unknownDataStoreSchema` via `SwiftDataError.~=`, plus `NSCocoaErrorDomain` 134504 in the chain as a fallback | Yes | Apple documents `unknownDataStoreSchema` as thrown when the store's schema matches neither the current schema nor any schema in the plan, and says it is thrown only by processes linked on or after iOS 27 (older systems throw `loadIssueModelContainer`). The project minimum is iOS 27.0, so this is the primary signal. Code 134504 is the observed "Cannot use staged migration with an unknown model version" signature (community source). |
| `corruptStore` | `NSCocoaErrorDomain` 259 whose chain has `NSSQLiteErrorDomain` 26 (not a database) or 11 (corrupt) | Yes | Observed in project test 10-01 (code 26). Codes 26 and 11 are SQLite result codes (sqlite.org). |
| `newerSchema` | `SwiftDataError.backwardMigration` | **No** | A store newer than the app is not damage. Show "update the app". Moving it would hide good data from a downgraded build. Doc symbol exists; semantics not confirmable from the doc body (LOW). |
| `outOfSpace` | `NSFileWriteOutOfSpaceError` (640), `NSPOSIXErrorDomain` 28, SQLite 13 | **No** | Transient. Retry after the user frees space. |
| `lockedOrBusy` | SQLite 5, 6, 3, 8, 10, 14 (busy, locked, permission, read-only, I/O, cannot open), file protection while locked | **No** | Transient. Concurrent migrators were reported as codes 134100 and 134110 (community source), also not recoverable by moving aside. |
| `unknown` | everything else | **No** | Default is safe: rethrow. |

`loadIssueModelContainer` is deliberately **not** allowlisted. Per the community sources it is a generic bucket (schema mismatch, disk full and concurrent migrators all surface as it on pre-iOS-27 systems), so it carries no information on iOS 27.

**Characterization test first (research flag):** before the classifier is written, one test must produce each real error on the iOS 27.2 simulator: (1) a store written with a model not in the plan, opened with the plan (expect `unknownDataStoreSchema`); (2) a corrupted-header store (exists, code 26); (3) a read-only or permission-stripped store. The classifier tests then assert on those captured shapes, not on assumed ones.

**Dead-end guard (G2):** non-allowlisted errors never move the store. To avoid the infinite-Retry trap, `StartupErrorView` gains kind-specific copy and, for `unknown` only, an explicit user-initiated "Set aside my data and start fresh" action that calls the same non-destructive `recoverStore`. That action is an owner decision (see Open decisions).

### Decision 2: How a recovery event reaches the UI

| Option | Pros | Cons |
|--------|------|------|
| A. State in `ContainerLoadState` (`.ready(container, report)`) | Typed, in-memory, simple to test | **Loses the event in gap G1** (failed second open then Retry, or a kill between move and open). Disappears when the app is relaunched before the user sees it. |
| B. `UserDefaults` flag (for example `dp_store_recovery_pending`) | `@AppStorage`-observable, trivially readable by any view | A second source of truth that can disagree with the disk (flag set, snapshot trimmed or deleted; snapshot present, flag lost). Needs `UITestSeed.resetTransientDefaults` handling. Same class of problem ADR-0012 removed for onboarding. |
| **C. Persisted manifest in the snapshot folder, read through a service (recommended)** | Survives kills and failed second opens; one truth (the folder); naturally covers snapshots that already exist on the owner's device; per-snapshot state (pending, restored, dismissed) with no extra store; no change to `ContainerLoadState` | Small amount of file IO at launch (one directory listing), covered by the existing `FileTimestamp` privacy-manifest reason because it stays inside the app container |

**Recommendation: C.** Surface in two places that do not add another presenter on `RootShellView` (which already owns a `.sheet` at line 49 and a `.fullScreenCover` at line 52; the project learned in DEVLOG "hotfix 2" that stacked presenters on one view silently fail):

1. A non-modal **Dashboard card** while any snapshot is `pending`.
2. A persistent **Settings > Recovered data** section listing snapshots with Restore and Delete.

Navigation context for the card and the new Settings section needs owner confirmation per AGENTS.md ("New screen -> ask which navigation context it lives in").

### Decision 3: Pre-migration backup placement and "migration needed" detection

| Option | Pros | Cons |
|--------|------|------|
| **A. Schema-version marker (recommended)** Store the last successfully opened `Schema.Version` (`MigrationPlan.schemas.last!.versionIdentifier`) in `UserDefaults`; copy files when the store exists and marker differs | Uses only documented SwiftData API; trivial to unit test with an injected `UserDefaults` suite; false positives only cost one extra copy; the first v1.5 launch (marker missing, store exists) correctly backs up before V5 to V6 | Marker can be wrong in two benign ways (reinstall, defaults reset) and never in the harmful direction, because the marker is written only after a successful open |
| B. Core Data metadata probe (`NSPersistentStoreCoordinator.metadataForPersistentStore(type:at:options:)` compared with `NSManagedObjectModel.makeManagedObjectModel(for: Schema)` version hashes) | Detects the real on-disk state without a side marker | Touches Core Data types (AGENTS.md: no CoreData stack; a read-only probe is not a stack but is close to the line); SwiftData-generated model hashes vs stored hashes is undocumented territory; harder to test |
| C. Copy on every launch | No detection logic | Disk write and wear on every launch for a store that rarely migrates; copies full health history repeatedly; rejected on privacy and cost grounds |

**Recommendation: A.** Placement: in `StoreBootstrap.makeContainerReportingRecovery` **before** the first `ModelContainer(...)` call (currently `StoreBootstrap.swift:44`). It must be before the open because (a) migration stages run inside `ModelContainer.init`, (b) forum reports show failures happening inside container creation before any `willMigrate` runs, so a `willMigrate`-based backup would be too late, and (c) copying the three SQLite files is only safe while no connection is open, which is true before the first open in a new process. Apple documents no supported backup API and states the store file layout is not public (Apple Developer Forums thread 736377 and the storage-layout reply in 837257), so the copy takes **all three files** (`.sqlite`, `-wal`, `-shm`) as one set, exactly like the existing `storeFiles(of:)` helper (`StoreBootstrap.swift:123-127`).

Policy points:
- Keep the last 1 pre-migration backup per source version; separate root `Application Support/PreMigrationBackups/` so the existing `RecoveredStores` contract, `maxRecoveredStores = 3` and `DeleteAllData` behaviour stay intact. The catalog lists both roots; `DeleteAllData` clears both.
- If the backup copy fails and a migration is pending, **do not open**. Throw `StartupError.backupFailed` (usually out of space) to `.failed`. Opening without the net would reintroduce the exact risk this milestone removes. This is an owner decision because it can block an update launch on a full device.
- Excluding backups from device backups: same protection class as the live store (default Application Support). No new network or iCloud exposure; mention in `architecture.md`.

### Decision 4: How restore from a snapshot works

| Option | Pros | Cons |
|--------|------|------|
| A. File-level swap back (put snapshot files at the live URL) | Perfect fidelity; trivial | Discards everything entered since recovery unless the live store is moved aside too; Apple states the file layout is not public and forum reports show swapping live files under a running container produces I/O errors; hostile to CloudKit (store identity and history tokens) once sync is on; still needs a migration on open |
| **B. Scratch-copy open plus the existing JSON importer (recommended)** | Reuses `BackupExport` and `DataImporter` (uuid last-write-wins, duplicate heuristic); non-destructive merge, safe even after the user logged new drinks; CloudKit-safe (identities preserved); the snapshot is never mutated; works for any snapshot the current migration plan can open | Event-to-template link and `healthKitUUID` are not carried (`ExportRecord.swift:3-17`); `DataImporter.upsertProfile` is not last-write-wins (needs a policy parameter); migration runs on the copy, so a snapshot of an unmigratable shape fails to restore (surface a clear error, keep the snapshot) |
| C. Read the old SQLite directly with `sqlite3` | No migration needed | Core Data table and column naming is undocumented (Apple forum reply); brittle; second persistence code path; rejected |

**Recommendation: B**, with these specifics:
- Open the **copy** writable with `migrationPlan: MigrationPlan.self` and `ModelConfiguration(schema:url:allowsSave: true, cloudKitDatabase: .none)`. A read-only open (`allowsSave: false`, documented on `ModelConfiguration.init(_:schema:url:allowsSave:cloudKitDatabase:)`) cannot run a migration, and `cloudKitDatabase: .none` guarantees the scratch store can never sync once CloudKit is enabled.
- Data flow stays in memory: `BackupExport(events:templates:profile:)` then `.encoded()` then `DataImporter.importData`. No temp JSON file, so no health export file is created on disk beyond the temp store copy, which is deleted in `defer`.
- Add `ProfileMergePolicy` to `DataImporter`: `.alwaysApply` stays the default so manual import behaviour does not change; restore passes `.lastWriterWins`. Combined with the placeholder profile at epoch (Decision 5), the snapshot's real profile wins without clobbering a profile the user has since edited.
- Health: restored events have no `healthKitUUID`; `HealthService.performWrite` dedups by `dp_event_uuid` before writing (`HealthService.swift:100-108`, ADR-0011), so enabling Health after a restore does not duplicate samples.
- Accepted fidelity loss: event-to-template link. Events carry snapshot fields (icon, category, name), so display is unaffected. Record it in the plan and in `docs/domain.md`. If the owner wants the link, a direct model-to-model clone is a later phase.
- The restore runs on `@MainActor` against `container.mainContext`; two `ModelContainer`s with different URLs in one process is supported (the migration tests already open stores in pairs). Event counts for a personal tracker are small; show an in-progress state and keep the work in one pass.

### Decision 5: `onboardingDone` (ADR-0012) after recovery, and OBS-C

| Option | Pros | Cons |
|--------|------|------|
| **A. Leave the flag `true`, guarantee a profile (recommended)** Startup invariant: `onboardingDone && profiles.isEmpty` -> insert placeholder profile; Settings empty state as a second line of defence | Respects ADR-0012 literally (no `@Query` observer, no new writer of the flag); the user is not forced through onboarding again; Settings never spins; the placeholder at epoch loses last-write-wins to any real profile (snapshot restore or CloudKit); also fixes the OBS-C "reachable by a real user" question (store recovery reaches it) | The placeholder profile holds default values (70 kg, male, WHO) until restore or edit; BAC is not built yet, so no health calculation depends on it today. The Settings screen should say the profile is a default. |
| B. Reset `onboardingDone = false` after recovery | Re-collects real body data; clean slate | Adds a new writer of the flag (amends ADR-0012 decision 2); forces a returning user through onboarding after a bug they did not cause; `OnboardingViewModel.complete` inserts a fresh `UserProfile` with `modifiedDate = .now`, which would **beat** the snapshot profile in last-write-wins; replays first-run animation and haptic |
| C. Leave the flag, do nothing, only fix the Settings spinner | Smallest change | Other screens still see no profile; restore would compare against no profile; does not close the data-consistency requirement in `.planning/PROJECT.md` v1.5 |

**Recommendation: A**, implemented as:
1. `UserProfileStore.ensurePlaceholder(in:)` (new, `Domain/Persistence/UserProfileStore.swift`): inserts `UserProfile()` then sets `modifiedDate = Date(timeIntervalSince1970: 0)` (the model's own attribute default, `UserProfile.swift:15`) and saves with `do/catch` (not `try?`, per logging rules).
2. Call it from `ShellStartup.run` (`ShellStartup.swift:12`) only when `onboardingDone == true` (so it never creates a profile under the first-run cover) and no profile exists. `ShellStartup` is the established place for app-start invariants next to `RecordDeduplicator.sweep`.
3. `SettingsView.swift:9-13`: replace `ProgressView()` with a `ContentUnavailableView` and a "Create profile" action calling `ensurePlaceholder`. Apple documents `ContentUnavailableView` for this kind of empty state (cited by the OBS-C decision file); a view performing a simple insert through its `modelContext` is allowed by ADR-0004.
4. Write a short ADR-0017 that (a) records the classification and snapshot design, (b) states that recovery never writes `onboardingDone`, and (c) resolves ADR-0012's accepted risk T-3-02 for the recovery path. ADR-0012 stays frozen; ADR-0017 references it.
5. Surface G4 (delete-all vs ADR-0012 decision 3) to the owner in the same phase; do not silently "fix" it.

### Decision 6: L2 error-propagation pattern for `HealthWriteHooks`

| Option | Pros | Cons |
|--------|------|------|
| A. Minimal: `do/catch` around the save with `logger.error` (type only) | Matches `EventActions.swift:25-29` pattern; tiny diff | Result still invisible to tests; user-edit persistence still coupled to Health latency |
| **B. Typed outcome plus decoupled save (recommended)** Hooks return `Task<HealthLinkOutcome, Never>` (`skipped`, `linked`, `unlinked`, `saveFailed(category)`), re-check `event.isDetached` after each `await`, save only if `context.hasChanges`, log category only; call sites save the user's mutation **before** starting the Health task | Tests assert the outcome (including the interleaved update/remove case the audit asks for); removes the hidden dependency of "edit persists only after Health returns"; no behaviour change to the best-effort contract (ADR-0011) | Touches two more call sites (`DrinkDetailInputView+Logic.swift:68`, `EditEventView+Actions.swift:28`) |
| C. Drop the hook's save and rely on autosave | Least code | Autosave is not guaranteed in test contexts and not an explicit contract; hides the same failure |

**Recommendation: B.** Rules:
- **Never `context.rollback()` on a link-save failure.** The failing save may carry the user's unrelated pending edit; rolling back would lose it. Log and leave the change pending.
- `healthKitUUID` is a re-derivable cache (ADR-0011 decision 3, `performUpdate` re-resolves by `dp_event_uuid`), so a failed link save is **log-only, not user-facing**. A failed save of the user's own mutation (now done at the call site before the Health task) follows the existing `EventActions` pattern: log the error type, no PII.
- Logging per AGENTS.md: `Logger(subsystem: "com.drinkpulse.app", category: "HealthWriteHooks")`, error type only, no event contents, no timestamps.
- Services boundary (ADR-0008): the hooks stay `@MainActor` and own no `ModelContext`; the context is a parameter, as today. `HealthService` stays protocol-backed (`HealthWriting`). The typed outcome is a value type in `Services/`.
- Post-`await` guards belong in `HealthService.performWrite` and `performUpdate` (`HealthService.swift:100-127`), because the event can be deleted while a queued write runs (`EventActions.delete` removes the sample then deletes and saves immediately). Without the guard those methods touch a detached model.
- Required tests (Swift Testing, `FakeHealthStore` gating): interleaved update then remove on one event; write then delete before the write resumes; save failure injected through a throwing save closure (same technique as `DeleteAllData.run(save:)`).

### Decision 7: A3-1 `#Index` as SchemaV6 and ordering against L1

Steps, in order, inside one phase (each is a separate commit):
1. Copy the current live model definitions into a nested frozen `SchemaV5` (same shape as `SchemaV4.swift`, which references nested `SchemaV4.DrinkTemplate` and so on), so `SchemaV5.models` no longer points at the live classes. This is the ADR-0009 snapshot-on-divergence rule and the AGENTS.md "never edit a shipped VersionedSchema in place" rule; it must happen **before** the live class gains `#Index`.
2. `SchemaV6` (`Schema.Version(6, 0, 0)`) references the live classes; `ConsumptionEvent` gains `#Index<ConsumptionEvent>([\.consumptionDate])`.
3. `MigrationPlan`: append `SchemaV6.self` and `v5ToV6 = MigrationStage.lightweight(fromVersion: SchemaV5.self, toVersion: SchemaV6.self)`.
4. New fixture `MigrationFixtures+V5.swift` (pattern of `MigrationFixtures+V4.swift`) and `MigrationV5ToV6Tests` asserting through `makeContainerReportingRecovery` that `didRecover == false` (the existing technique that stops a silent move-aside passing as a migration).

**Spike required (LOW confidence):** SwiftData requires distinct version checksums across the schemas in a plan. Whether adding only an index changes the entity version hash is not stated in the Apple documentation I could retrieve or in the community sources (useyourloaf, WWDC24 notes cover declaration, not migration). If V5 and V6 hash identically the plan will fail at runtime. The first task of the phase is a failing-first test that opens a V5 fixture through the V6 plan. Fallback if hashes collide: `@Attribute(hashModifier:)` on the indexed attribute (documented on the `Attribute` macro) to force a distinct shape, still as a new version. CloudKit and HealthKit safety is not affected (no unique constraint, no new required property), but index behaviour under CloudKit mirroring is unverified (LOW); `#Index` is available from iOS 18 and may be declared once per model class (community source).

**Ordering: A3-1 after L1, hard dependency.** The pre-migration backup, the classifier and the restore path must exist when V5 to V6 first runs on a real device. Do not ship SchemaV6 in the same release as a build that lacks them. The restore engine also gives A3-1 a rollback story: a V5-era snapshot restores through the V6 plan on the scratch copy, which becomes a regression test.

### Decision 8: OBS-C fix placement

OBS-C is fixed by Decision 5 in two layers: the invariant in `ShellStartup` (data layer, primary) and the Settings empty state (UI layer, fallback). Do not fix only the spinner: other screens that read `profiles.first` would remain inconsistent, and restore needs a profile to compare against.

---

## Patterns to Follow

### Pattern 1: Persisted truth plus a thin service (no view-owned state machine)
**What:** the snapshot folder and its `manifest.json` hold recovery state; `StoreRecoveryService` reads and mutates it and is injected through the environment.
**When:** any state that must survive a kill, a failed retry or a build change.
**Example:**
```swift
@MainActor
protocol StoreSnapshotStoring {          // fake in tests; real = StoreSnapshotCatalog
    func pending() -> [StoreSnapshot]
    func mark(_ id: StoreSnapshot.ID, as state: StoreSnapshot.State) throws
}

@MainActor
final class StoreRecoveryService {
    func restore(_ snapshot: StoreSnapshot, into context: ModelContext) async -> RestoreOutcome { ... }
}
```

### Pattern 2: Injectable roots and mover, as `recoverStore` already does
**What:** every new file operation takes `root: URL?` and a `copyItem` / `moveItem` closure defaulting to `FileManager`, like `StoreBootstrap.recoverStore(at:recoveryRoot:moveItem:)` (`StoreBootstrap.swift:67-71`).
**When:** backup, catalog, restore. Failure paths (full disk, partial copy) cannot be reproduced with real permissions, so inject them.

### Pattern 3: All-or-nothing set operations with a stated guarantee
**What:** reuse the rollback discipline of `rollBack` (`StoreBootstrap.swift:129-162`): a partial copy is removed only after the cleanup is complete, never delete what could not be restored.
**When:** `PreMigrationBackup` (copy), `StoreRestore` (temp copy).

### Pattern 4: Pure classifier plus empirical fixtures
**What:** `StoreOpenFailure.classify` takes `Error` and is tested twice: with fabricated `NSError` chains for branch coverage, and with real errors captured from fixtures to pin the OS behaviour.
**When:** any decision keyed on OS-produced error shapes.

### Pattern 5: Value-returning, logged-error mutations
**What:** `do/catch`, `Logger` with category and `type(of: error)`, return a typed outcome. This is what `DeleteAllData.Outcome` and `HealthBulkRemoval` already do.
**When:** `HealthWriteHooks`, `StoreRecoveryService`, `StoreRestore`.

---

## Anti-Patterns to Avoid

### Anti-Pattern 1: Recovery state in memory only
**What:** returning `didRecover` and showing a one-shot alert.
**Why bad:** lost on kill or failed retry (G1).
**Instead:** persisted manifest read at each launch.

### Anti-Pattern 2: Opening the snapshot in place to "peek" at it
**What:** `ModelContainer(configurations: [url: snapshotStore])` with the plan.
**Why bad:** the migration mutates the only copy of the user's old data. A failed migration can leave it half-migrated.
**Instead:** copy to a temp directory, open the copy, delete the copy.

### Anti-Pattern 3: A new writer of `onboardingDone`
**What:** resetting the flag on recovery.
**Why bad:** amends ADR-0012, forces onboarding and creates a profile whose `modifiedDate` beats the restored one.
**Instead:** leave the flag, guarantee a placeholder profile at epoch.

### Anti-Pattern 4: A third presenter on `RootShellView`
**What:** adding `.alert` or `.sheet` for the recovery notice on the view that already has a sheet and a full-screen cover.
**Why bad:** the project already lost the import button to stacked presenters (DEVLOG "hotfix 2").
**Instead:** non-modal Dashboard card and a Settings section.

### Anti-Pattern 5: `try?` on a safety-critical call
**What:** `try? context.save()` in the hooks, `try? removeItem` where a failure leaves a half state.
**Why bad:** a swallowed failure is the failure mode this milestone exists to remove; AGENTS.md forbids it unless a comment justifies it.
**Instead:** `do/catch` with a category log. The `try?` in `trimRecoveredStores` (`StoreBootstrap.swift:166,178`) is genuinely ignorable and already commented by purpose; keep it but add the comment if absent.

### Anti-Pattern 6: Classifying by message text or by `loadIssueModelContainer`
See Decision 1.

---

## New vs modified (explicit)

| Component | Status | Path | Notes |
|-----------|--------|------|-------|
| `StoreOpenFailure` | NEW | `drinkpulse/Domain/Persistence/StoreOpenFailure.swift` | pure, nonisolated |
| `StoreSnapshot`, manifest | NEW | `.../Persistence/StoreSnapshot.swift` | Codable, no user data in manifest (dates, kind, state, app build) |
| `StoreSnapshotCatalog` | NEW | `.../Persistence/StoreSnapshotCatalog.swift` | list, mark, trim, clear for both roots |
| `PreMigrationBackup`, `SchemaVersionMarker` | NEW | `.../Persistence/PreMigrationBackup.swift` | UserDefaults injected |
| `StoreRestore` | NEW | `.../Persistence/StoreRestore.swift` | scratch container |
| `StoreBootstrap` | MODIFIED | `.../Persistence/StoreBootstrap.swift:24-56` | split mechanics to `StoreBootstrap+Recovery.swift` (file is 182 lines before additions) |
| `StartupError` | MODIFIED | `.../Persistence/StartupError.swift:14-17` | stop ignoring `underlying` |
| `ContainerLoadState` | UNCHANGED | `.../Persistence/ContainerLoadState.swift` | by design (Decision 2) |
| `UserProfileStore` | MODIFIED | `.../Persistence/UserProfileStore.swift` | `ensurePlaceholder` |
| `DataImporter` | MODIFIED | `Domain/DataTransfer/DataImporter.swift:147-156` | `ProfileMergePolicy` |
| `SchemaV5` | MODIFIED | `Domain/Persistence/Schemas/SchemaV5.swift` | becomes frozen nested snapshot (A3-1) |
| `SchemaV6` | NEW | `Domain/Persistence/Schemas/SchemaV6.swift` | A3-1 |
| `MigrationPlan` | MODIFIED | `Domain/Persistence/MigrationPlan.swift:9,13` | + V6, `v5ToV6` |
| `ConsumptionEvent` | MODIFIED | `Domain/ConsumptionEvent.swift` | `#Index` (A3-1 only) |
| `StoreRecoveryService` + env entry | NEW | `Services/StoreRecoveryService.swift`, `Services/StoreRecoveryEnvironment.swift` | `@MainActor`, protocol-backed |
| `HealthWriteHooks` | MODIFIED | `Services/HealthWriteHooks.swift:11-36` | typed outcome |
| `HealthService` | MODIFIED | `Services/HealthService.swift:100-127` | detached guards |
| Call sites | MODIFIED | `DrinkDetailInputView+Logic.swift:68`, `EditEventView+Actions.swift:28` | save before Health task |
| `drinkpulseApp` | MODIFIED | `drinkpulseApp.swift:90-98` | environment injection of the service; no state-machine change |
| `ShellStartup` | MODIFIED | `Features/Shell/ShellStartup.swift:12-19` | profile invariant |
| `StartupErrorView` | MODIFIED | `Features/Shell/StartupErrorView.swift` | per-kind copy; optional "start fresh" (owner decision) |
| `SettingsView` | MODIFIED | `Features/Settings/SettingsView.swift:9-13` | empty state instead of spinner |
| Dashboard recovery card | NEW | `Features/Dashboard/Components/StoreRecoveryCard.swift` | needs owner confirmation of context |
| `RecoveredDataSection` | NEW | `Features/Settings/Components/RecoveredDataSection.swift` | |
| `DeleteAllData` | MODIFIED | `Features/Settings/DeleteAllData.swift:77` | also clear `PreMigrationBackups` |
| `UITestSeed` | MODIFIED | `drinkpulse/UITestSeed.swift` | launch hook that builds a real snapshot in a temp root (G6) |
| Tests | NEW/MODIFIED | mirror tree under `drinkpulseTests/Domain/Persistence/`, `drinkpulseTests/Services/`, `drinkpulseUITests/Features/...` | rewrite G3 test |
| Docs | NEW/MODIFIED | `docs/decisions/0017-...md` (new), `docs/architecture.md` (Persistence bootstrap, lines ~434-495, and the "non-destructive recovery" bullet), `docs/domain.md` (restore fidelity), `.claude/context/open-questions.md` (remove "Store recovery fires on any ModelContainer open error"), `docs/DEVLOG.md` | living-docs rule |

---

## L3 and L4 (no architectural change expected)

| Item | Integration impact | Notes |
|------|--------------------|-------|
| L3 failing and flaky UI tests | None to production architecture. Fixes are in tests, test hooks and (if the History edit tests prove a real defect) the Edit flow. | Todos: `.planning/todos/pending/2026-11-13-history-edit-uitests-failing.md` (deterministic failure, possible data-integrity defect in the edit flow, not yet known whether app or test), `2026-11-13-export-dismiss-uitest-flaky.md` (system save panel timing). Diagnose first, do not assume stale tests. UI tests must key on identifiers, not localized labels (simulator system locale is Polish, AGENTS.md). Run L3 early so the gate used by the recovery UI phase is trustworthy. |
| L4 Dashboard flash | None expected. Device-only diagnosis; a prior evidence round exists (`/Users/fempter/Developer/drinkpulse-diag/work`, open-questions "Dashboard flash..."). | Do not interleave with A3-1 measurements: an index changes fetch timing and could move the symptom, so record a baseline before SchemaV6 or keep L4 strictly before or after it. No automated flash regression exists (C013 decision). |

---

## Scalability Considerations

| Concern | ~1K events | ~10K events | ~100K events |
|---------|------------|-------------|--------------|
| Pre-migration backup copy | negligible (store is KBs to low MBs) | tens of ms | still sub-second; trim to 1 keeps disk bounded |
| Restore (scratch open plus import) | instant | a second or two on `@MainActor`; show progress | consider batching saves; unlikely for a personal tracker |
| `DataImporter` duplicate scan | O(n) per record in `isDuplicate` for uuid-less records | uuid path is O(1) via dictionary; snapshot records always carry uuid | same |
| `#Index(consumptionDate)` benefit | none measurable | helps History and date-range predicates | meaningful; index build cost is paid once during the V5 to V6 migration, which is why the backup comes first |
| Snapshot disk use | 3 recovered plus 1 pre-migration | same | same; cleared by Delete All Data |

---

## Suggested build order (for the roadmapper)

Phase numbers continue after v1.4 (next is 12). Dependencies are explicit.

| Order | Phase | Content | Depends on | Notes |
|-------|-------|---------|------------|-------|
| 1 | **12 Store-open safety net** | Characterization test of real errors; `StoreOpenFailure`; `StartupError` mapping and per-kind copy; `StoreSnapshot` + catalog + manifest; `PreMigrationBackup` + marker; split `StoreBootstrap`; rewrite the G3 test; Delete All clears both roots | none | Domain-only, 100% coverage target, no new UI beyond `StartupErrorView` copy |
| 2 | **13 Recovery surfacing, profile invariant, restore** | `ensurePlaceholder` + `ShellStartup` call + Settings empty state (OBS-C); `DataImporter.ProfileMergePolicy`; `StoreRestore`; `StoreRecoveryService`; Dashboard card; Settings section; UITestSeed snapshot hook; ADR-0017; G4 owner question; device acceptance with the owner's real snapshot | 12 (catalog, classifier) | New UI: owner confirms navigation context first. UI tests required. |
| 3 | **14 Health write hooks (L2)** | Decision 6 | none (can run in parallel with 12 or 13) | Services-only; independent of schema |
| 4 | **15 UI test stabilization (L3)** | Diagnose, then fix | none; best before 13's gate | Risk: the History edit tests may reveal a real edit-flow defect |
| 5 | **16 SchemaV6 `#Index` (A3-1)** | Decision 7, spike first | 12 and 13 (hard: backup, classifier and restore must ship first) | One-way schema change: confirm with the owner before shipping |
| 6 | **17 Dashboard flash (L4)** | Device diagnosis | owner device availability; baseline before 16 or strictly after it | Cannot be gated on automated tests |

**Ordering rationale:** the safety net precedes the first migration that runs on a device; surfacing and restore need the catalog from phase 12; L2 and L3 touch disjoint code and can overlap; L4 is device-bound and should not be confounded by the index change.

**Research flags for phases:**
- Phase 12: needs a characterization spike for real iOS 27.2 error shapes (classification table is MEDIUM confidence until pinned). Check `backwardMigration` and `unknownSchema` semantics empirically; the Apple doc bodies for those two symbols were not retrievable.
- Phase 13: standard patterns, but the restore-on-copy flow needs a real-device run against the owner's actual `RecoveredStores/` snapshot.
- Phase 14: standard patterns.
- Phase 15: unknown root causes; diagnosis phase.
- Phase 16: needs the checksum spike (LOW confidence) before any plan is written.
- Phase 17: device-only, unresolved since 2026-09; cannot be planned as a fix until a measurement exists.

---

## Open decisions for the owner

1. Backup failure with a pending migration: block launch with `.failed(.backupFailed)` (recommended) or proceed unprotected.
2. `unknown` open failures: offer an explicit "Set aside my data and start fresh" action on `StartupErrorView`, or only Retry plus diagnostics.
3. Navigation context for the recovery card and Settings section (AGENTS.md "ask before assuming").
4. G4: should Delete All Data set `onboardingDone = false` per ADR-0012 decision 3, or should the ADR be amended to match the shipped "reset profile, keep onboarding" behaviour.
5. Accept loss of the event-to-template link on restore (recommended), or fund a model-to-model restore later.
6. Enabling SchemaV6 on devices is one-way (AGENTS.md "Change hygiene"); explicit approval before release.

---

## Constraint check

| Constraint | Status |
|------------|--------|
| No repository layer (ADR-0004) | Held. The service takes a `ModelContext` as an argument and owns none. Views keep `@Query`. |
| No Core Data stack replacing SwiftData | Held. The recommended marker avoids Core Data types. Option B (metadata probe) is rejected partly on this ground. |
| No network | Held. No URL request, socket or SDK. Scratch store uses `cloudKitDatabase: .none`. |
| CloudKit and HealthKit safe | Held. No `@Attribute(.unique)`, no new required property; identities (`uuid`, `modifiedDate`) preserved; the placeholder profile loses LWW by design; `healthKitUUID` stays device-local. Index under CloudKit mirroring is unverified (LOW). |
| Schema change only as a new version plus stage | Held. Decision 7 freezes V5 first. |
| Files under 300 lines | `StoreBootstrap.swift` is 182 lines now; mechanics split to `StoreBootstrap+Recovery.swift` before additions. `DataSection.swift` is 224 lines; do not add restore UI there. |
| Logging | `os.Logger`, subsystem `com.drinkpulse.app`, error type or `NSError` domain and code only. Manifest and logs hold no drink data, weights or notes. |
| Full-suite runs | Never started by an agent; propose to the owner at the end of phases 12, 13 and 16 (shared Domain code touched). |

---

## Sources

**Official Apple documentation (read through Xcode MCP DocumentationSearch, 2026-12-06):**
- SwiftDataError, including `unknownDataStoreSchema` (thrown only by processes linked on or after iOS 27; earlier systems throw `loadIssueModelContainer`) and the `~=` pattern-matching operator: https://developer.apple.com/documentation/swiftdata/swiftdataerror (HIGH for `unknownDataStoreSchema`; the pages for `backwardMigration`, `unknownSchema` and `loadIssueModelContainer` are listed but their bodies were not retrievable, LOW for their exact semantics)
- ModelContainer `init(for:migrationPlan:configurations:)`: https://developer.apple.com/documentation/swiftdata/modelcontainer
- ModelConfiguration `init(_:schema:url:allowsSave:cloudKitDatabase:)` (`allowsSave`, `cloudKitDatabase`): https://developer.apple.com/documentation/swiftdata/modelconfiguration
- MigrationStage (`lightweight`, `custom(willMigrate:didMigrate:)`) and SchemaMigrationPlan: https://developer.apple.com/documentation/swiftdata/migrationstage
- `#Index` macro (binary or R-tree indices, key paths): https://developer.apple.com/documentation/swiftdata/index(_:)-74ia2
- `Attribute(_:originalName:hashModifier:)` (hash modifier for versioning): https://developer.apple.com/documentation/swiftdata/attribute(_:originalname:hashmodifier:)
- NSPersistentStoreCoordinator store metadata and `NSManagedObjectModel.makeManagedObjectModel(for:)` (evaluated and rejected, Decision 3 option B): https://developer.apple.com/documentation/coredata/nspersistentstorecoordinator
- ContentUnavailableView (cited by the OBS-C decision file): https://developer.apple.com/documentation/swiftui/contentunavailableview

**Project sources (read directly):** `drinkpulse/Domain/Persistence/*`, `drinkpulse/drinkpulseApp.swift`, `drinkpulse/Services/HealthWriteHooks.swift`, `HealthService.swift`, `Features/Settings/DeleteAllData.swift`, `Features/Shell/RootShellView.swift`, `ShellStartup.swift`, `docs/architecture.md`, ADR-0004, 0008, 0009, 0010, 0011, 0012, `docs/DEVLOG.md` (2026-06-28 hotfix, 2026-11-27 Developer menu entry), `.planning/codebase/CONCERNS.md`, `.claude/context/open-questions.md`, `11-DECISION-OBS-C.md`, `10-01-SUMMARY.md` (NSSQLiteErrorDomain 26 evidence).

**Community sources (MEDIUM, treated as supplementary to Apple documentation):**
- Scott Driggers, "All the ways SwiftData's ModelContainer can error on creation" (codes 134504, 134110, 134100; disk space; concurrent migrators): https://scottdriggers.com/blog/swiftdata-modelcontainer-creation-crash/ and Michael Tsai's summary https://mjtsai.com/blog/2025/07/23/ways-swiftdatas-modelcontainer-can-error-on-creation/
- Donny Wals, "A Deep Dive into SwiftData migrations": https://www.donnywals.com/a-deep-dive-into-swiftdata-migrations/
- useyourloaf, "SwiftData Indexes" (declaration, one `#Index` per model, iOS 18+; no migration guidance): https://useyourloaf.com/blog/swiftdata-indexes/
- Apple Developer Forums, back up and restore SwiftData files: https://developer.apple.com/forums/thread/736377 ; reset from archived files without restart (I/O errors when swapping files under a live container): https://developer.apple.com/forums/thread/775476 ; store layout not public (reply in https://developer.apple.com/forums/thread/837257 ); container failing during creation before any migration callback: https://developer.apple.com/forums/thread/758275 ; custom stage behaviour: https://developer.apple.com/forums/thread/748049
- Apple Developer Forums, handling initialization errors (question only, no answers): https://developer.apple.com/forums/thread/841153
- SQLite result codes (26 not a database, 11 corrupt, 13 full, 5 busy, 14 cannot open): https://www.sqlite.org/rescode.html (HIGH for SQLite itself; mapping to the NSError chain is MEDIUM until pinned by the characterization test)
- fatbobman: searches did not return an article on this topic, so none is cited.
