# Phase 14: Store recovery hardening: safety net - Research

**Researched:** 2026-12-11
**Domain:** SwiftData store open/migration safety, SQLite3 read-only probes, file-set backup/rollback, SwiftUI blocking screen (iOS 27)
**Confidence:** MEDIUM-HIGH (design is mostly repo-derived and Phase 12-measured; four device behaviours stay unverified, see Assumptions Log)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
Copied in short form; the full text with rationale is `14-CONTEXT.md` D-01..D-19 (planner must read it, it supersedes ROADMAP wording).
- **D-01** Probes = `import SQLite3` read-only only (header magic, empty/truncated, `PRAGMA quick_check`, `Z_METADATA` plist). No Core Data types. `Z_METADATA` is undocumented: message choice, diagnostics, backup trigger only; never authorizes a move or delete.
- **D-02** "Proven corrupt" = preconditions ALL (file exists, readable, `UIApplication.isProtectedDataAvailable == true`) + evidence ANY (bad header, empty/truncated, `quick_check` != `ok`). Once per failed open, no second-launch confirmation. Precondition fails => locked/unknown, never corrupt. No `immutable=1`.
- **D-03** Healthy store the app cannot read => ONE blocking variant "this version can't open your data" (one text, never promises a fix). Covers `unknownDataStoreSchema`, `backwardMigration`, amended schema, newer store, unreadable `Z_METADATA`, failed migration.
- **D-04** Pending-migration detection before `ModelContainer.init`: backup if marker file version OR `Z_METADATA` probe differs from current app version, or either is unreadable.
- **D-05** Free-space preflight: `volumeAvailableCapacityForImportantUsage` >= max(3xS, 50 MB), S = `.sqlite`+`-wal`+`-shm`. REC-16 test proves peak extra disk <= 3xS during migration and retries.
- **D-06** Retry per class: Locked = auto on `ProtectedDataDidBecomeAvailableMessage` (behind a `Services/` protocol) + manual; Low space = auto on `scenePhase == .active`, no polling, + manual; Failed migration = never same build, auto first launch of new build, no manual; Corrupt/Cannot-open/Unknown = manual only. Detect locked with `isProtectedDataAvailable`, not error codes.
- **D-07** Migration fails and free space < D-05 bound after rollback => marker kind `outOfSpace`, low-space policy, at most 1 retry per build; else `migrationFailed`, build blocked. Retries reuse the existing backup.
- **D-08** "New build" = `CFBundleVersion` + executable identity (e.g. main executable modification date).
- **D-09** One `StartupErrorView` driven by a variant enum; `StartupError` gets typed cases, stops discarding `underlying`. Variants: `lowSpace` (Retry, Share), `cannotOpenWithThisVersion` (Check for update, Email, Share), `corruptFile` (Save a copy to Files via user-started `fileExporter`, Email, Share, Retry), `unknown` (Retry, Email, Check for update, Share). Locked is not a visible error (stays `.loading`; "Unlock your iPhone" only if persisting while `scenePhase == .active`).
- **D-10** After a failed manual Retry: inline "Still couldn't open your data" + VoiceOver announcement.
- **D-11** "Check for update" = App Store page via `openURL`, no network request by the app.
- **D-12** "Email the developer" = `openURL` with `mailto:` (subject + short diagnostics); completion `false` => show address + "Copy address" (diagnostics via Share). No `MFMailComposeViewController`. Recipient = App Store support address (owner supplies).
- **D-13** Diagnostics (mail + Share): app version/build, iOS version, variant + classifier case names, probe results (header ok/bad, quick_check ok/failed, protected data yes/no), schema identifier read vs known, marker kind + build, free space in buckets (<50 MB / 50-500 MB / >500 MB), store size only relative to the bound. NEVER exact size/MB, device model, timestamps, paths, `localizedDescription`.
- **D-14** NO set-aside action at all; remove the automatic move-aside in `StoreBootstrap.makeContainerReportingRecovery` completely; rewrite the G3 test (chmod 000 fixture no longer recovers). REC-01 must be amended.
- **D-15** `RecoveredStores/` and `PreMigrationBackups/` stay in device backups (never `isExcludedFromBackup`); same file protection class as the live store.
- **D-16** Each recovery folder has `manifest.json` `kind`: `evidence` | `snapshot`. Failed-migration evidence = `evidence`, latest only, deleted automatically after the first successful open on a newer build. Folder without manifest = `snapshot` pending. REC-11 applies to `snapshot` only.
- **D-17** A `snapshot` is never auto-deleted before the user handled it; handling starts a 30-day expiry (or user deletes). Remove count-based trim (`maxRecoveredStores = 3`). Document retention rule.
- **D-18** Single latest pre-migration backup in `PreMigrationBackups/<fromVersion>/`; create, verify, only then remove the old one; all-or-nothing over the three files.
- **D-19** New code keeps an injectable backup root so Phase 15 can extend Delete All Data (REC-14).

### Claude's Discretion
Probe order and classifier case names; marker format/location/write order (REC-06 holds: marker before any move, no event lost); single-flight guarding (L1-i); English copy per variant; how "Save a copy to Files" packages the three files.

### Deferred Ideas (OUT OF SCOPE)
Automatic local JSON backups (Phase 15.1, REC-17); salvaging rows from a corrupt SQLite file; recovered-data card, Settings section, preview/merge/export (Phase 15); SchemaV6 (Phase 17). Pending owner actions: support email address (D-12); approval of REQUIREMENTS/ROADMAP edits (REC-01 amend, REC-05 per D-07, REC-16 per D-18, REC-17 + Phase 15.1).
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| REC-01 | Never move store aside (amended by D-14) | Remove `recoverStore`/`trimRecoveredStores` call path; corrupt => blocking screen + user copy to Files. See Pattern 1, Pitfall 1 |
| REC-02 | Newer store never moved; "update the app" | `unknownDataStoreSchema` => `cannotOpenWithThisVersion` (C4 measured, `12-ERROR-SHAPES.md`). Pattern 2 |
| REC-03 | Locked / low space never modify store | `isProtectedDataAvailable` precondition + capacity preflight before any file op. Pattern 2, 4 |
| REC-04 | Full file-set backup before migration; copy fails => no migration | Pattern 3 (`PreMigrationBackup`), pending-migration detection (Pattern 5) |
| REC-05 | Failed migration: restore backup, keep failed files as evidence, marker, no same-build retry | Pattern 3 rollback + Pattern 6 state file |
| REC-06 | Recovery state on disk, survives kill / failed 2nd open | Pattern 6: journal-before-action state file, atomic writes |
| REC-11 | Data-bearing snapshot never auto-deleted; rule documented | Pattern 7 retention + manifest; remove trim |
| REC-15 | Check for update / Email / Share, no PII, no network | Pattern 8 (UI), Diagnostics builder, Pitfall 7 |
| REC-16 | Per-class retry policy; bounded disk; test proves peak | Pattern 4 + Validation: disk-meter test |
</phase_requirements>

## Summary

The phase replaces one function (`StoreBootstrap.makeContainerReportingRecovery`, 182 lines: open, on ANY error move all three store files into `RecoveredStores/`, reopen, trim to 3) with a pipeline: **read state -> probe -> preflight -> backup -> journal -> open -> (success: update marker) | (failure: diagnose, maybe rollback, write marker, block)**. Nothing in the pipeline moves or deletes the live store except the REC-05 rollback of a *failed migration* (evidence move + backup restore), which is the one explicit REC-05 requirement. Everything else is read-only probing.

Phase 12 already delivered the hard part of the evidence: `StoreMetadataReader` (read-only SQLite3 probe, in the **test** target, written to be moved into production by a file move), the fixture/recipe library `StoreFailureFixture*`, and measured error/probe tables (`12-ERROR-SHAPES.md`). The open error is only ever `SwiftDataError` (domain `SwiftData.SwiftDataError`, code 1, empty `userInfo`, no underlying error), so classification must come from probes, never from the error value alone (except `unknownDataStoreSchema` / `backwardMigration`, which are distinguishable by `~=`).

Three findings change CONTEXT assumptions and must be handled in planning: (1) production stores always carry identifier `1.0.0`, so the `NSStoreModelVersionIdentifiers` value cannot name the schema version; use `NSStoreModelVersionHashesDigest` and record it in the marker (A: D-04/D-13 wording). (2) A kill *during* the open/migration needs a journal written **before** `ModelContainer.init`, otherwise REC-06 fails exactly in the killed-process case. (3) The failed-migration error shape is not characterized (only open errors are), so rollback must be decided from probes + journal, never from the thrown error.

**Primary recommendation:** Implement a pure `StoreDiagnosis` classifier over a `StoreProbeReport` value, a single atomic `StoreState` JSON file next to the store (schema marker + migration journal + failure marker), a `FileOps`-seam based `PreMigrationBackup`/rollback reusing the existing `storeFiles(of:)` + all-or-nothing `rollBack` pattern, and a `StartupError` enum carrying the variant. Split into 5 plans, 3 waves.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Probes, classifier, backup/rollback, state file | Domain/Persistence (nonisolated, FileManager + SQLite3 only) | — | Pure, injectable, testable; matches existing `StoreBootstrap` style |
| Protected-data and free-space signals | Services/ (protocol + `@MainActor` adapter) | Domain consumes via injected closures | ADR-0008: platform capability behind a protocol |
| Orchestration, auto-retry triggers | App shell (`drinkpulseApp`) | Services | Owns `ContainerLoadState`; single-flight guard lives here |
| Blocking screen, mail/update/export actions | Features/Shell (SwiftUI) | — | SwiftUI only; no UIKit (AGENTS.md) |
| Retention rule | Domain/Persistence (pure function over manifest) | Phase 15 UI later | Deletion decisions must be testable |

## Standard Stack

No new third-party packages. All system frameworks.

| Framework | Purpose | Notes |
|-----------|---------|-------|
| `SQLite3` (system module) | Read-only probes | Already used by `StoreMetadataReader` (Phase 12) [VERIFIED: drinkpulseTests/Domain/Persistence/StoreMetadataReader.swift:1-2] |
| `Foundation` FileManager / `URLResourceValues` | copy, move, size, capacity | `volumeAvailableCapacityForImportantUsage` [CITED: CONTEXT canonical refs, Apple "Checking Volume Storage Capacity"] |
| `PropertyListSerialization`, `JSONEncoder` | `Z_METADATA` decode; state/manifest files | already used |
| SwiftUI `openURL`, `fileExporter`, `ShareLink`, `scenePhase` | Screen actions | see Pattern 8 |
| `UIKit` `UIApplication` (read-only API use) | `isProtectedDataAvailable`, protected-data message | API use inside a Service adapter is not "new UIKit component" (AGENTS.md bans UIKit *UI*); [ASSUMED] owner agrees, mention in plan |
| Swift Testing | New tests | per AGENTS.md |

**Package Legitimacy Audit:** no external packages installed in this phase. Packages removed: none. Packages flagged: none.

## Architecture Patterns

### System Architecture Diagram

```
 drinkpulseApp.loadContainerIfNeeded (single-flight)
        |
        v
 StoreOpenCoordinator.open(config, env)           env = {protectedData, capacity, fileOps, build identity, probes}
        |
        |-- A. read StoreState (marker/journal/failure)   [file missing => fresh install: plain open, skip backup]
        |      |- journal "migrating" present?  --> recoverInterruptedOpen (probe-decided rollback)  (REC-06)
        |      |- failure marker == this build identity (migrationFailed)? --> BLOCK cannotOpen, no open (REC-05)
        |      |- failure marker outOfSpace and retries >= 1 this build?  --> BLOCK lowSpace
        |
        |-- B. protected data unavailable? --> .locked  (state stays .loading, auto-retry on message)
        |
        |-- C. pending migration?  (marker schema/digest != current OR Z_METADATA unreadable)  [D-04]
        |      no  --> D
        |      yes --> free space >= max(3S,50MB)? else .lowSpace (nothing touched)
        |              backup copy -> verify -> swap into PreMigrationBackups/<from>/   (fail => no migration)
        |              write journal {fromDigest, build, backup ref}  (atomic)
        |
        |-- D. ModelContainer.init (existing call, unversioned Schema + MigrationPlan)
        |      success --> write schema marker {schema, digest read from file}; clear journal;
        |                  delete evidence if build is newer (D-16)  --> .ready
        |      failure --> E
        |
        |-- E. diagnose (read-only probes, once): StoreProbeReport -> StoreDiagnosis
        |      journal active & live store != pre-open digest or not healthy --> rollback:
        |           (old evidence removed) move live set -> RecoveredStores/<id>/ (manifest kind=evidence)
        |           copy backup set -> live path; verify (quick_check + digest == fromDigest)
        |           write failure marker {kind: migrationFailed | outOfSpace, build identity}
        |      else: no file action
        |      map diagnosis -> StartupError variant -> BLOCK
```

### Recommended Project Structure
```
drinkpulse/Domain/Persistence/
  StoreMetadataReader.swift          # MOVED from drinkpulseTests (file move, per its own header)
  StoreProbe.swift                   # header/size/quick_check/metadata -> StoreProbeReport (value type)
  StoreDiagnosis.swift               # pure classifier: (StoreProbeReport, SwiftDataError?, preconditions) -> case
  StoreState.swift (+Journal)        # Codable state file: schema marker, migration journal, failure marker
  StoreFileOps.swift                 # injectable copy/move/remove/size seam + storeFiles(of:)
  PreMigrationBackup.swift           # create/verify/swap, restore
  StoreRollback.swift                # evidence move + restore (reuses all-or-nothing rollBack pattern)
  RecoveryManifest.swift             # manifest.json (kind, createdBuild, handledAt?) + retention rule
  StoreOpenCoordinator.swift         # pipeline above (split in +Preflight, +Failure extensions, 300-line rule)
  StartupError.swift                 # typed cases
  StartupDiagnostics.swift           # D-13 text builder (pure, privacy-checked)
drinkpulse/Services/
  ProtectedDataService.swift         # protocol + adapter (+ AsyncStream of "became available")
  StorageCapacityService.swift       # protocol + adapter
drinkpulse/Features/Shell/
  StartupErrorView.swift (+ Components/ per variant), SupportLinks.swift, StoreCopyExport.swift
```

### Pattern 1: Remove move-aside, keep the file-set helpers
Delete `recoverStore`'s public call from `makeContainerReportingRecovery`, `trimRecoveredStores`, `maxRecoveredStores`. Keep `storeFiles(of:)` (make it internal), the injectable-mover idea and `rollBack`'s guarantee. The new `makeContainerReportingRecovery` signature loses `didRecover`; migration tests that assert "no silent move-aside" (`MigrationChain*`, `MigrationSweepTests`, `MigrationV4ToV5Tests`, `MigrationPropertyCoverage*`) must assert instead that the container opens and no `RecoveredStores/` folder was created. [VERIFIED: grep this session lists those test files using `didRecover`/`makeContainerReportingRecovery`]. Existing source being replaced: `drinkpulse/Domain/Persistence/StoreBootstrap.swift` (read in full this session; `makeContainerReportingRecovery` at lines 33-55 does open -> on any error `recoverStore` -> reopen).

### Pattern 2: Pure classifier over a probe report
`StoreProbeReport` = value type: `fileExists`, `readable`, `protectedDataAvailable`, `headerMagicOK?`, `sizeBytes`, `pageSize?`, `quickCheck: ok|failed|cannotRun(rc)`, `metadata: Result<digest,...>`. `StoreDiagnosis` cases (suggested): `.locked`, `.lowSpace`, `.corrupt(evidence)`, `.cannotOpenWithThisVersion(cause)` (cause = `unknownDataStoreSchema | backwardMigration | metadataUnreadable | migrationFailed | newerStore`), `.unknown`. Rules, grounded in Phase 12 measurements [VERIFIED: 12-ERROR-SHAPES.md "Read-only probe" table, read this session]:
- corrupt evidence = prepare rc 11 or 26, or `quick_check` row != `ok`, or header magic bad, or size < page size (from header bytes 16-17) / size 0. rc 14 is ALWAYS "unknown" ("rc 14 is always 'unknown' (it also appears for a healthy main file without its sidecars)").
- Empty (0-byte) file: `quick_check` returns `ok` ("not evidence: `quick_check` cannot see an empty file; Phase 14 needs a size or table check"), but the production open succeeds with a fresh empty store, so the classifier rarely sees it; keep the size check anyway.
- `SwiftDataError.unknownDataStoreSchema ~= error` => `cannotOpenWithThisVersion`; healthy probes + `loadIssueModelContainer` => `unknown`. Never call corrupt unless all D-02 preconditions hold.
- Refinement (recommended, [ASSUMED]): the truncated-without-sidecars fixture yields rc 14 (unknown) in Phase 12; adding "file size < page size read from header" turns it into corrupt evidence without relying on sidecars. Verify with `StoreFailureFixture.truncated` + `removeSidecars`.

### Pattern 3: Backup, verify, swap, rollback (all-or-nothing)
- Backup = `copyItem` of the three files (when present; `-shm` may be absent) into a temp folder **inside** `PreMigrationBackups/` (same volume), then verify, then replace the old `<fromVersion>/` folder. Verify = for each source file the copy exists with equal size, AND a read-only `quick_check` on the *copy* returns `ok` (probe opens the copy at its own path with its sidecars beside it). Never verify a main-only copy: Phase 12 measured a main file copied without its `-wal` opens "0 events (silent loss)" and a main-only read-only probe returns rc 14 (`mainWithoutWal` rows).
- Copy only while no `ModelContainer` for this store exists in the process (the backup runs before the first open, so the three files are consistent). A closed container does not checkpoint synchronously [VERIFIED: 12-ERROR-SHAPES.md Notes "Release timing"], so never assume the `-wal` is empty; always copy all three.
- If backup/verify fails: delete the temp folder, do NOT open (REC-04), report `lowSpace` if the error is out-of-space else `unknown`; marker unchanged.
- Rollback after failed open with journal active (decide from probes, not from the error): live store healthy AND digest == `journal.fromDigest` => the file was not changed, **no restore**, just block. Otherwise: remove any older evidence folder (evidence is not user data, keeps only-latest rule and the 3S bound), move live set to `RecoveredStores/<ts>-<suffix>/` using the injectable mover (rename = no extra disk), write `manifest.json` kind=evidence, `copyItem` the backup set back to the live paths (backup stays for same-build-source retries, D-07/D-18), verify (quick_check ok + digest == fromDigest), write failure marker. If the restore copy fails: run the existing `rollBack` logic to put the failed files back and keep the evidence folder; marker still records the failure. Peak extra bytes in this path: backup S + restored copy S (+ failed-file growth inside the renamed set), within 3S [ASSUMED arithmetic, proved by the REC-16 test].
- Copied files should carry the live store's protection class: read `FileAttributeKey.protectionKey` from the live main file and set the same on copies/restores [CITED: Apple `FileAttributeKey.protectionKey`, `FileProtectionType`, found via DocumentationSearch this session]. Whether `copyItem` preserves it automatically is [ASSUMED]; setting it explicitly is cheap and testable.

### Pattern 4: Preflight and retry signals as injected seams
- `StorageCapacityProviding.availableForImportantUsage(at:) -> Int64?`. On the simulator the value reflects the host disk, so tests inject fakes. If the value cannot be read, proceed (log category only) [ASSUMED policy, Claude's discretion].
- `ProtectedDataProviding`: `var isAvailable: Bool` and `func becameAvailable() -> AsyncStream<Void>`. iOS 27 message API: `UIApplication.ProtectedDataDidBecomeAvailableMessage`, identifier `NotificationCenter.MessageIdentifier.protectedDataDidBecomeAvailable` (UIApplication overload; a second overload exists for `NSApplication`) [CITED: Foundation `NotificationCenter.MessageIdentifier` type properties, DocumentationSearch this session]. The classic `UIApplication.protectedDataDidBecomeAvailableNotification` is also documented [CITED: UIKit, same search]. Use whichever compiles cleanly under strict concurrency; the exact `messages(of:for:)` call shape is [ASSUMED] until compiled, the notification fallback is safe. Both signals are advisory; the authoritative lock check is `isProtectedDataAvailable` read fresh (STACK.md notes it is over-strict for files already unlocked, which is why it is only used when an open already failed or before a file operation).
- Low-space auto retry: `.onChange(of: scenePhase)` -> `.active` while `failed(.lowSpace)`.

### Pattern 5: Pending-migration detection without hardcoded digests
Because production identifiers are always `1.0.0` [VERIFIED: drinkpulseTests/Domain/Persistence/GoldenSchemaVerdict.swift:3-6 "production stores always carry `1.0.0`, so only the hashes identify a version"], do NOT compare identifiers. Record in the schema marker `{appSchema: "SchemaV5" (from MigrationPlan.schemas.last), fileDigest: <NSStoreModelVersionHashesDigest read from the file after a successful open>}`. Pending = marker missing, OR `appSchema` != current, OR a fresh `Z_METADATA` digest != `marker.fileDigest`, OR `Z_METADATA` unreadable (D-04's "either cannot be read"). The only cost of a false positive is one unneeded copy (D-04). No production digest table is needed; a future SchemaV6 changes `appSchema` and triggers a backup automatically. `<fromVersion>` folder name = `marker.appSchema` or `unknown`.

### Pattern 6: One atomic state file, journal before action (REC-06)
`StoreState` (Codable JSON, `formatVersion`, written with `Data.write(to:options:.atomic)`) next to the store, same protection class. Fields: `schemaMarker`, `journal: {fromSchema, fromDigest, build: BuildIdentity, backupFolder}?`, `failure: {kind: migrationFailed|outOfSpace, build: BuildIdentity, evidenceFolder, outOfSpaceRetriesUsed}?`. Order: write journal -> open. On success: write schemaMarker, clear journal in ONE write. On launch, a leftover journal means the process died during/after the open: run the same probe-decided rollback as Pattern 3 (never blindly restore: if the live digest equals the *current* app digest and `quick_check` is ok, the migration completed, just clear the journal). If the state file is unreadable/undecodable: treat as "pending unknown" (take backup) and never delete files. If a marker write fails (e.g. protected data), do not start any file move (fail-safe). `BuildIdentity = {CFBundleVersion, executableModificationDate}` (D-08); behaviour of that date for Xcode device re-installs is [ASSUMED], the provider must be injectable and the owner confirms on device.

### Pattern 7: Retention as a pure function
`RecoveryManifest {kind: evidence|snapshot, createdBuild, handledAt: Date?}`; missing manifest => `snapshot`, `handledAt == nil` (never written automatically into the owner's legacy folder). `RecoveryRetention.deletableFolders(now:)`: `evidence` only after a successful open on a newer build identity; `snapshot` only when `handledAt != nil && now >= handledAt + 30d`. Nothing else is ever auto-deleted. Phase 14 ships no UI that sets `handledAt`, so no snapshot is ever auto-deleted in this phase. Replace the existing trim test(s) in `StoreBootstrapTests`. Document in `docs/architecture.md` (+ domain note); a new ADR is appropriate (recovery safety net, supersedes the move-aside part of ADR-0009 context; ADRs are frozen once accepted).

### Pattern 8: Blocking screen
- `StartupError` becomes `enum StartupError: Error, Equatable { case lowSpace(neededMB: Int), cannotOpenWithThisVersion(cause), corruptFile, unknown }` plus an attached `StartupDiagnostics` snapshot (value, privacy-safe). Keep `StartupErrorView(error:isRetrying:onRetry:)` signature so `drinkpulseApp` wiring is unchanged; add actions via closures/environment inside the view. Extend, do not rewrite (CONTEXT). `UITestSeed.forceStoreFailure` is currently a `YES/NO` bool (UITestSeed.swift:53-58); extend it to accept a variant name (`YES` stays = unknown) and add a gated `-dp_uitest_mail_unavailable` hook.
- `openURL`: `callAsFunction(_:completion:)` runs the completion with whether the URL can be opened, possibly before it finishes opening [CITED: SwiftUI `OpenURLAction`, DocumentationSearch this session]. A custom `OpenURLAction` returning `.discarded` makes the completion see `false`, which gives the UI-test hook for the copy-address fallback [ASSUMED mapping of `.discarded` to `false`; verify in the UI test].
- "Save a copy to Files": user-started `fileExporter`. Documented options: `fileExporter(isPresented:items:contentTypes:onCompletion:onCancellation:)` for a collection of `Transferable` items [CITED: SwiftUI, same search], plus the older `FileDocument` form. Recommendation: three `Transferable` items with `FileRepresentation` (one per store file) so the user picks a folder and gets `.sqlite`, `-wal`, `-shm`; no archive format to invent. Fallback if the exporter cannot take them: `ShareLink(items:)` of the three file URLs. Both are [ASSUMED] on-device until a spike confirms Files accepts them; export from a **copy** of the live files placed in a temp folder (never hand the live URLs out) and delete the temp folder afterwards. Exported files are sensitive output (AGENTS.md): never auto-upload/cache.
- Mail body is built with `URLComponents` + `queryItems` (percent-encoding handled), subject + D-13 lines only, short.
- VoiceOver announcement after failed Retry: `AccessibilityNotification.Announcement` (SwiftUI) [ASSUMED availability, trivial to check at compile time].

### Anti-Patterns to Avoid
- Classifying by error domain/code (always `SwiftData.SwiftDataError`/1) or by a successful open as health proof (a page-damaged store still opens, `StoreProbeCharacterizationTests`).
- Backing up only the `.sqlite`, or copying while a container is open.
- Using `immutable=1` (ignores the WAL), or any Core Data type as probe.
- Writing the failure marker AFTER the file moves (REC-06).
- Retrying the same build's failed migration in a loop (needs the marker + build identity).
- Hardcoding schema digests or identifiers in production code.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Atomic marker write | temp-file/rename code | `Data.write(options: .atomic)` | atomic replace is built in |
| Query string for mailto | manual `%` encoding | `URLComponents.queryItems` | correct escaping |
| Free-space estimate | statfs / own math | `volumeAvailableCapacityForImportantUsage` | counts purgeable space, Apple-recommended for "needed to function" data |
| File-set rollback | new mover logic | extend existing `rollBack` pattern + injectable mover | already tested (`StoreBootstrapTests+Rollback`) |
| Test fixtures | new broken stores | `StoreFailureFixture` recipes, `StoreErrorShape.expect` | Phase 12 asset, owner-hand-verified |
| Archive format for corrupt copy | zip/tar writer | per-file export | no format to maintain |

## Runtime State Inventory

Not a rename/migration of strings, but the store/backup/marker are runtime state:

| Category | Items Found | Action Required |
|----------|-------------|------------------|
| Stored data | Owner device holds a pre-v1.5 snapshot in `RecoveredStores/` (CONTEXT specifics) | Must survive Phase 14 untouched: no trim, no manifest written into it; read-only classify as pending `snapshot` |
| Live service config | None (no backend) | None |
| OS-registered state | None | None |
| Secrets/env vars | None | None |
| Build artifacts | Test target contains `StoreMetadataReader.swift`; production target will own it | File move into `drinkpulse/Domain/Persistence/` (both targets are file-system synchronized, no pbxproj edit) |

## Common Pitfalls

### Pitfall 1: Process killed between open start and marker write
**Goes wrong:** migration half-applied, no record, next launch opens a half-migrated store or re-backs-up over the good backup.
**Avoid:** journal before open (Pattern 6); on launch a journal is processed before anything else; the swap of backup folders (D-18) happens only after the new backup verified, and the journal names which folder is the pre-migration one.
**Test:** simulate kill by throwing from an injected open closure then constructing a fresh coordinator over the same directory ("second process").

### Pitfall 2: Rolling back based on the thrown error
Error shape for a throwing migration stage is NOT characterized in Phase 12 (only open-time shapes). Decide rollback from journal + probes only. Add one real-stage test with a throwing custom stage on a temp store to record the shape in `12-ERROR-SHAPES.md`-style comments (privacy: names only). [VERIFIED gap: 12-ERROR-SHAPES.md has no failed-migration row]

### Pitfall 3: Lingering handles after a failed `ModelContainer.init`
Phase 12 found container release is not synchronous. After a failed open, allow only one file-restructuring pass per process and never auto-reopen after a rollback in the same process (failed migration => blocked, manual Retry not offered). `corrupt`/`unknown` Retry reopens without touching files, safe.

### Pitfall 4: Backup of a store whose `-wal` holds the user's latest drinks
Copying the main file alone loses them silently (Phase 12 `mainWithoutWal`). All-or-nothing three-file copy; verification must open the copy with sidecars beside it.

### Pitfall 5: Locked device misread as corruption
`unreadable` fixture throws `loadIssueModelContainer` like corruption (device behaviour UNVERIFIED). The D-02 precondition `isProtectedDataAvailable` is the only guard; evaluate it BEFORE running quick_check evidence and re-evaluate after probes (device may lock mid-sequence).

### Pitfall 6: State-file write while locked
Writes to a protection-class-C file fail before first unlock. Order operations so no file move precedes a successful marker write; if the write fails, classify `locked` and wait.

### Pitfall 7: Diagnostics leaking size/PII
`StartupDiagnostics` builds text from enum names and buckets only. Add a test that asserts the output contains none of: digits beyond version/build, `/`, the store file name, `localizedDescription`; and that bucket boundaries are exact (49/50/500 MB). Also never log `underlying`.

### Pitfall 8: Re-entrancy once the open gains `await` points
Today `loadContainerIfNeeded` is effectively atomic on the main actor. Waiting for protected data adds suspension; add an `isOpening` guard (single-flight) and cancel the waiter task on manual Retry (L1-i).

### Pitfall 9: 300-line ceiling
`StoreBootstrap.swift` is 182 lines now; the coordinator will exceed 300 unless split by phase (`+Preflight`, `+Failure`, `+Rollback`). Tests mirror source folders (AGENTS.md).

## Code Examples

State-file atomic write and journal-first ordering (shape, not final code):
```swift
// Source: Foundation Data.write(to:options:) .atomic; project convention nonisolated FileManager helpers
nonisolated func openStore() throws -> OpenResult {
    var state = try StoreState.load(from: stateURL)            // missing file == fresh state
    if state.journal != nil { try recoverInterrupted(&state) } // Pitfall 1
    if let block = state.blocksOpen(for: build) { return .blocked(block) }
    guard protectedData.isAvailable else { return .locked }
    if isMigrationPending(state) {
        try preflightSpace()                                   // .lowSpace, nothing touched
        let backup = try PreMigrationBackup.create(ops: ops)   // verify inside; throws => no open
        state.journal = .init(from: marker, backup: backup, build: build)
        try state.save(to: stateURL)                           // BEFORE opening
    }
    do { let c = try openContainer(); try state.recordSuccess(...); return .ready(c) }
    catch { return try handleFailure(error, &state) }          // probes + maybe rollback
}
```
Read-only probe reuse (already in repo, moves to production unchanged): `StoreMetadataReader.probe(at:sql:)` returns result codes only, never `sqlite3_errmsg` text or a path [VERIFIED: StoreMetadataReader.swift header doc, read this session].

## State of the Art

| Old Approach | Current Approach | Impact |
|--------------|------------------|--------|
| Move store aside on any open error | Diagnose read-only, block, wait for update | Stops data loss on locked/newer/low-space |
| Count-based snapshot trim | Value-based retention + manifest | No eviction of data-bearing snapshots |
| `NSNotification` protected-data observer | `UIApplication.ProtectedDataDidBecomeAvailableMessage` (iOS 26+) | Typed, MainActor message (notification still documented) |
| `FileDocument` only exporting | iOS 27 `WritableDocument` / `fileExporter(items:)` exist | More options; per-file `Transferable` chosen |

`SwiftDataError.unknownDataStoreSchema` is thrown only by processes linked on/after iOS 27 [CITED: Apple docs via 12-ERROR-SHAPES.md Notes]; deployment target is iOS 27.0 so it always applies.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Executable modification date changes on every Xcode device re-install/rebuild | Pattern 6 | New builds would not retry a failed migration (stuck until `CFBundleVersion` bump). Injectable provider; owner confirms on device |
| A2 | `copyItem` may not preserve file protection class, so set it explicitly from the live file | Pattern 3 | Backups weaker/stronger protected than live store |
| A3 | `fileExporter(items:)` with three `Transferable` file items (or `ShareLink` fallback) saves all three files into Files | Pattern 8 | Corrupt-file copy UX needs a different packaging; spike early |
| A4 | Custom `OpenURLAction` returning `.discarded` yields completion `false`; `mailto:` with no mail app returns `false` | Pattern 8 | Fallback UI untestable in UI test / real devices without Mail |
| A5 | "Size < page size" adds correct corruption evidence for truncated-without-sidecars | Pattern 2 | A false corrupt call only changes the screen text (no file action), low risk |
| A6 | Proceeding when free space cannot be read is acceptable | Pattern 4 | Rare; alternative is block as lowSpace |
| A7 | Peak extra bytes stays <= 3S through rollback (backup S + restored S + growth) | Pattern 3 | Test (REC-16) will prove or force a bound/sequence change |
| A8 | Using `UIApplication` APIs inside a Services adapter is within the "no new UIKit" rule | Standard Stack | Owner objection; the alternative is none (no SwiftUI equivalent for protected data) |
| A9 | Apple's SwiftData docs say nothing about failed-migration error shape (not looked up in this session beyond CONTEXT's cited doc) | Pitfall 2 | Handled by deciding from probes |

## Open Questions

1. **Owner inputs:**
   - (a) App Store support email address (D-12). (RESOLVED, owner 2026-12-11: placeholder constant in `SupportLinks`; the owner supplies the real address at the `checkpoint:human-verify` that ends plan 14-03; "later" keeps a tracked release blocker.)
   - (b) Numeric App Store ID for "Check for update". (RESOLVED, owner 2026-12-11: no ID yet; the button shows only when an App Store ID constant is set, otherwise the newer-store variant shows text only; both states tested in 14-03; recorded as a REC-15 amendment.)
   - (c) Approval of the REQUIREMENTS/ROADMAP edits (REC-01 text still reads "offers to set the store aside" at REQUIREMENTS.md:22 [VERIFIED]). OPEN: the exact wording is approved at the `checkpoint:human-verify` in plan 14-05 Task 3, before any edit to those files.
2. **Failed-migration error/state shape** (Pitfall 2). (RESOLVED in planning: pinned by the throwing-stage end-to-end tests in plan 14-05 Task 1 and mirrored in 12-ERROR-SHAPES.md; the coordinator never keys on it. REC-05 evidence rule: an unchanged live set gets the marker only, a changed set is kept as evidence and the backup is restored.)
3. **Locked-device behaviour on a real device** (`unreadable` row UNVERIFIED). (RESOLVED in planning: owner device check in plan 14-05 Task 5; simulator uses the forced hook.)
4. **Where `Z_METADATA` digest is read after success.** (RESOLVED: reading post-open with a read-only connection while the live container is open was measured safe (sizes unchanged) [VERIFIED: StoreProbeCharacterizationTests `liveContainer_probeSeesWalRows_andChangesNoFile`], so reading after init is fine.)

## Environment Availability

| Dependency | Required By | Available | Notes |
|------------|------------|-----------|-------|
| Xcode MCP + Xcode with project open | builds/tests per AGENTS.md | yes (workspace listed) | Always pass `workspaceIdentifier` from `XcodeListWorkspaces` |
| iOS 27 simulator (iPhone 18 Pro) | tests | yes per memory/AGENTS | Simulator only, never the physical iPhone |
| SQLite3 system module | probes | yes (already used by tests) | — |
| Physical device | locked-device / Xcode-reinstall checks (A1, Open Q3) | owner action | Not an agent step |

## Test Strategy (nyquist_validation is false in config; concise map only)

Framework: Swift Testing (new) in `drinkpulseTests/Domain/Persistence/` and `Services/`; XCUITest in `drinkpulseUITests/Features/Shell/`. Run scoped via Xcode MCP `RunSomeTests` only; never `RunAllTests` (AGENTS.md: propose, owner decides). Phase 13 delivered the UI-test gate; the existing `StartupErrorUITests` (2 tests) use `-dp_uitest_force_store_failure` and the labels "Retry loading your data" / "Share diagnostic details for troubleshooting" / title "Couldn't Load Your Data", which will change: update them.

| Req | Behaviour | Test |
|-----|-----------|------|
| REC-01/02/03 | classifier table over all Phase 12 fixtures; each non-corrupt class leaves file bytes identical (hash before/after) | `StoreDiagnosisTests` using `StoreFailureFixture` + `StoreErrorShape` |
| REC-04 | backup contains all three files; copy failure => open closure never called | `PreMigrationBackupTests` with failing `FileOps` |
| REC-05 | failed open: live set restored byte-identical, evidence kept, marker written; same build identity => no open attempt; new identity => open attempted | `StoreOpenCoordinatorTests` (+Rollback) |
| REC-06 | "second process" test: throw from open closure, rebuild coordinator over same dir, journal/marker present; failed second open keeps marker | same |
| REC-11 | retention table: evidence/snapshot/no-manifest/handled<30d/handled>30d | `RecoveryRetentionTests` |
| REC-15 | diagnostics text contains no forbidden content; buckets; mailto URL well-formed; update URL https | `StartupDiagnosticsTests`, `SupportLinksTests`; UI test per variant asserts buttons + mail fallback via test hook |
| REC-16 | policy table per class; peak-disk test | `StoreRetryPolicyTests`; `StoreDiskUsageTests`: tracked roots (store dir, backup root, recovery root) summed after every injected file op, plus a background sampler during a real V1->V5 fixture migration (`MigrationFixtures`), scenarios: success, failed+rollback, 3 retries; assert max(total) - baseline <= 3S |

Wave 0 gaps: move `StoreMetadataReader.swift` (and its two test files stay in tests); no framework install needed.

## Security Domain

Applicable ASVS-style concerns (local-only app, no network, health data):
| Area | Applies | Control |
|------|---------|---------|
| V5 Input validation | yes | Treat store file, `Z_METADATA` plist, state/manifest JSON as untrusted: tolerant decode, never crash, never act destructively on parse failure |
| V6 Cryptography | no | none hand-rolled |
| V8 Data protection | yes | Backups/evidence/state keep live protection class; included in device backup (D-15); exported copies only user-initiated, temp copies removed |
| V7 Logging | yes | `os.Logger` subsystem `com.drinkpulse.app`, category `persistence`; enum cases/counts only; drop domain/code constants; no paths, sizes, `underlying` |
| V13 Network | yes | zero requests; only `openURL` handoff to system |

Threat patterns: path leakage via error text (use `StoreErrorShape`-style reduction), mailto body leaking size/PII (D-13 + test), file-exporter writing live files (export copies), TOCTOU between probe and move (single-flight, journal).

## Plan Split Recommendation (5 plans, 3 waves)

| Wave | Plan | Scope | Reqs | Depends |
|------|------|-------|------|---------|
| 1 | 14-01 | Move `StoreMetadataReader`; `StoreProbe`, `StoreDiagnosis`, typed `StartupError` (+ keep `StartupErrorView` signature), `StartupDiagnostics`; classifier + diagnostics tests | REC-02, REC-03, REC-15 (diag) | — |
| 1 | 14-02 | `StoreFileOps` seam, `StoreState` file, `PreMigrationBackup`, `StoreRollback`, `RecoveryManifest` + `RecoveryRetention`, injectable roots; unit tests | REC-04, REC-05 (mechanics), REC-06, REC-11 | — |
| 2 | 14-03 | UI: variant screen, `SupportLinks`, mailto/update/copy-address, per-file export, inline retry text + announcement, UITestSeed variant hook, UI tests, strings | REC-15, D-09..D-13 | 14-01 (enum) |
| 2 | 14-04 | `StoreOpenCoordinator` pipeline + services (`ProtectedDataService`, `StorageCapacityService`), remove move-aside/trim, app wiring + single-flight + auto-retry triggers, adapt migration tests, retry policy | REC-01, REC-03, REC-05, REC-16 (policy) | 14-01, 14-02 |
| 3 | 14-05 | End-to-end failure scenarios, REC-16 peak-disk test, docs (architecture.md, ADR, DEVLOG), REQUIREMENTS/ROADMAP amendments (after owner approval), device checklist | REC-01, REC-06, REC-11, REC-16 | 14-03, 14-04 |

Files are disjoint in wave 1 and wave 2 (14-03 touches Features/Shell + UITestSeed; 14-04 touches Domain/Persistence, Services, drinkpulseApp). `StartupErrorView` initializer must be frozen in 14-01 so `drinkpulseApp` wiring in 14-04 does not conflict with 14-03. Recommend a first task in 14-03 that spikes the Files export (A3) before building UI around it. Per owner token-economy note, 14-02 and 14-05 doc steps are mostly mechanical and can run inline.

## Project Constraints (from CLAUDE.md / AGENTS.md)
Apple docs via Xcode MCP first (cite sources, iOS 27); Xcode MCP for build/test (worktree exception: xcodebuild); never edit a committed `VersionedSchema` (this phase needs no schema change); Swift 6 strict concurrency, zero warnings; no force-unwrap; files <300 lines, tests mirror source tree; `os.Logger`, no PII; no network, no analytics; UIKit not extended (A8 flag); `@Observable`, no `ObservableObject`; UI test for every user-facing change; scoped tests only, propose full suite; living docs updated in the same task (architecture.md persistence section, ROADMAP, current-focus, open-questions, DEVLOG); English only; commit messages carry no AI attribution (owner rule); never `git push`.

## Sources

### Primary (HIGH)
- Repo files read this session: `StoreBootstrap.swift`, `StartupError.swift`, `ContainerLoadState.swift`, `StartupErrorView.swift`, `drinkpulseApp.swift`, `MigrationPlan.swift`, `UITestSeed.swift` (forceStoreFailure), `StoreMetadataReader.swift`, `StoreErrorShape.swift`, `StoreProbeCharacterizationTests.swift`, `GoldenSchemaTable*.swift` headers, `12-ERROR-SHAPES.md`, `StartupErrorUITests.swift`
- Apple documentation via Xcode MCP DocumentationSearch (2026-12-11): `UIApplication.ProtectedDataDidBecomeAvailableMessage`, `NotificationCenter.MessageIdentifier.protectedDataDidBecomeAvailable`, `OpenURLAction` (+ completion), SwiftUI `fileExporter` variants, `FileManager.copyItem(at:to:)`, `FileAttributeKey.protectionKey`, `FileProtectionType`

### Secondary (MEDIUM)
- `.planning/research/STACK.md`, `PITFALLS.md` (L1-a..L1-i), CONTEXT canonical refs (volume capacity, backup flag docs consulted 2026-12-06)

### Tertiary (LOW)
- Items in the Assumptions Log (device behaviours)

## Metadata
**Confidence:** Standard stack HIGH (no new deps); architecture MEDIUM-HIGH (derived from measured Phase 12 behaviour); pitfalls HIGH; device-only behaviours LOW (A1, A3, A4).
**Research date:** 2026-12-11. **Valid until:** ~30 days (iOS 27.x SDK point releases may change error shapes; Phase 12 drift tests guard this).
