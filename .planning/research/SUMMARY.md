# Project Research Summary: v1.5 Reliability Hardening

**Project:** DrinkPulse (SwiftUI + SwiftData, iOS 27.0 minimum, Xcode 27.2, Swift 6 strict concurrency)
**Domain:** Reliability hardening of an offline-first, privacy-first personal health-tracking iOS app
**Scope:** L1 store-open recovery, L2 HealthWriteHooks save errors, L3 failing/flaky UI tests, L4 Dashboard flash after Add Drink dismissal, A3-1 `#Index` on `consumptionDate` as SchemaV6
**Researched:** 2026-12-06
**Inputs:** STACK.md, FEATURES.md, ARCHITECTURE.md, PITFALLS.md (all in `.planning/research/`)
**Confidence:** MEDIUM (Apple API surface HIGH; error shapes and `#Index` migration behaviour MEDIUM or LOW and partly measured on the macOS host, not the iOS simulator)

---

## Executive Summary

v1.5 adds no packages, no SDKs and no network use. Every API it needs ships in the iOS 27.2 SDK. The work is error handling, file orchestration, tests and one schema version. The research converges on one rule: **a store must never be moved aside on an error we have not positively diagnosed.** The owner lost a real store because a shipped `VersionedSchema` was amended in place. The current `StoreBootstrap` catches every `ModelContainer` error and moves the store aside. That is the defect L1 must remove.

The recommended approach has four parts. First, classify open failures with a pure, testable function keyed on `SwiftDataError` identity plus file probes, not on error codes. Second, make recovery state persistent (a manifest in the snapshot folder) rather than an in-memory `didRecover` flag, so a killed process or a failed second open cannot silently lose the notice. Third, take a pre-migration file copy of all three store files (`.sqlite`, `-wal`, `-shm`) before any schema migration, and restore by importing a scratch copy through the existing `DataImporter`, never by swapping files. Fourth, ship A3-1 as SchemaV6 only after the L1 safety net exists, and only with a `hashModifier` on the indexed attribute, because `#Index` alone does not create the index on existing stores (measured, see Contradictions).

Key risks: (1) the error values that `ModelContainer.init` throws carry no usable NSError code, so classification rests on `SwiftDataError` equality and file inspection, which are only partly verified; (2) a newer-version store looks like an amended schema to an older build, so the allowlist can still move a healthy store aside; (3) several owner decisions (backup policy, profile after recovery, Core Data read-only probes under AGENTS.md, device access for L4) block planning and are consolidated below.

---

## Key Findings

### Recommended Stack

No new dependencies. Everything is Apple SDK. Source: STACK.md.

**Core technologies (for v1.5):**
- `SwiftDataError` (`unknownDataStoreSchema`, `backwardMigration`, `unknownSchema`, `loadIssueModelContainer`) with `~=` matching: the only discriminator that works for `ModelContainer.init` failures. Available iOS 17+; `unknownDataStoreSchema` iOS 27+. [S1]
- `NSPersistentStoreCoordinator.metadataForPersistentStore(ofType:at:options:)` and `NSManagedObjectModel.isConfiguration(withName:compatibleWithStoreMetadata:)`: read-only pre-open probes for store version identifiers and entity hashes. Not a Core Data stack. **Requires owner OK under AGENTS.md (see Owner Decisions, D1).**
- `import SQLite3` (`sqlite3_open_v2` read-only, `PRAGMA quick_check`): the only probe that separates "corrupt" from "no permission". Needs the same owner OK.
- `FileManager.copyItem` / `moveItem` for the three-file set; `volumeAvailableCapacityForImportantUsageKey` for free-space preflight. Foundation only.
- `UIApplication.protectedDataDidBecomeAvailableNotification` as the retry trigger (behind a `Services/` protocol). `isProtectedDataAvailable` alone is rejected as over-strict.
- `os.Logger` (`com.drinkpulse.app`), category per area, error type or diagnosis case name only.
- `ModelContext.save()` in `do/catch` for L2; `OSSignposter` and Instruments Animation Hitches / SwiftUI templates for L4; `xcodebuild -test-repetition-relaunch-enabled` / `-run-tests-until-failure` for L3 flake triage.
- `#Index` macro (iOS 18+) with `@Attribute(_:originalName:hashModifier:)` for the V6 change. [S2]

**Stack rules to keep:** no Core Data persistence stack; no `replacePersistentStore`, `destroyPersistentStore`, `migratePersistentStore`, `NSPersistentStoreForceDestroyOption` or `ModelContainer.deleteAllData()`; no `-retry-tests-on-failure` as a CI gate; no MetricKit for L4.

### Expected Features

Source: FEATURES.md. Table stakes for L1 are a typed classifier with a default of "do not move", a persistent recovery marker, no trimming of unacknowledged snapshots, and a visible non-modal notice. Differentiators are pre-migration backup with rollback, merge-restore with preview, orphan Health sample cleanup, and a Health status line.

**Must have (table stakes):**
- Typed open-failure classifier; default = rethrow to `.failed` with Retry; move-aside only for positively diagnosed cases.
- Never fail silently: persistent notice derived from disk state, not from one launch's return value.
- Persistent Dashboard card plus Settings "Recovered data" section (non-modal, no launch alert).
- Restore (merge, never file swap) from a snapshot via a scratch copy and the existing importer.
- Replace the Settings `ProgressView()` spinner with an explicit empty state (OBS-C).
- L2: a `do/catch` on the save with category-only log; a Health write whose lookup fails must not create a duplicate.
- L3: triage each failure as order-dependent, locale-dependent or timing before changing anything; key system UI by identifier.
- L4: no visible layout pop on Dashboard after dismissal; stable data identity; Reduce Motion respected.
- A3-1: `#Index` on `consumptionDate` as SchemaV6 plus stage, after the L1 safety net.

**Should have (competitive):**
- Pre-migration backup with rollback (strongly recommended before SchemaV6).
- Snapshot preview (counts, date range, new vs duplicate) before merge.
- Orphan Health sample removal via metadata predicate (`dp_event_uuid`), offered explicitly.
- Quiet Settings status when Health writes cannot succeed (no per-drink alert).

**Defer (v2+ or later milestone):**
- Automatic CloudKit-on recovery gate (design the marker now, build with sync).
- Automated flash detection in XCUITest (no feasible method identified).
- VoiceOver announcement polish for the recovery banner.
- Model-to-model restore that keeps the event-to-template link.

**Anti-features (do not build):** move-aside on any error; launch alert for recovery; auto-restore on launch; replace-on-restore; fabricating a default profile after recovery (see Contradictions C5); any observer writing `dp_onboarding_done`; amending a shipped `VersionedSchema`; uploading or auto-sharing the store; alert per failed Health write; third-party crash reporter.

### Architecture Approach

Source: ARCHITECTURE.md. Three additions around the existing open path, no repository layer, no second persistence stack. The recovery state of record is the snapshot folder on disk (folder plus `manifest.json`). `ContainerLoadState` keeps its three cases. Views read recovery state through an environment-injected service, the same way `healthService` is injected.

**Major components:**
1. `StoreOpenFailure` (new, `Domain/Persistence/`): pure `classify(Error) -> Kind`; `mayMoveAside` true only for `unknownSchema` and `corruptStore`.
2. `PreMigrationBackup` + `SchemaVersionMarker` (new): copies the three files before the first open when the stored schema marker differs; trims to one; records the marker only after a successful open.
3. `StoreSnapshot` + `StoreSnapshotCatalog` (new): value type plus `manifest.json`; folder without manifest = pending (covers snapshots already on the owner's device).
4. `StoreBootstrap` (modified; mechanics split into `StoreBootstrap+Recovery.swift` to stay under 300 lines): orchestration only.
5. `StoreRestore` (new, `Domain/Persistence/`): copy snapshot to temp, open scratch container with `migrationPlan` and `cloudKitDatabase: .none`, build `BackupExport` in memory, call `DataImporter` with a `ProfileMergePolicy`, delete temp in `defer`.
6. `StoreRecoveryService` (new, `Services/`, `@MainActor`, protocol-backed): pending list, restore with progress, dismiss, delete. Takes `ModelContext` as an argument; owns none.
7. `UserProfileStore.ensurePlaceholder` and `ShellStartup` invariant (modified/new): see Contradictions C5.
8. `HealthWriteHooks` (modified): typed outcome; `HealthService.performWrite/performUpdate` gain post-`await` attachment guards.

**Pattern rules:** injectable roots and mover closures (as `recoverStore` already does); all-or-nothing set operations with rollback; pure classifier tested with fabricated errors and real captured fixtures; value-returning, logged-error mutations.

### Critical Pitfalls

Source: PITFALLS.md (with ARCHITECTURE.md and STACK.md cross-references).

1. **Moving a healthy store aside on a transient error** (L1-a). Causes: device locked before first unlock, disk full during migration, OS-caused mapping errors (134140 precedent, iOS 26.1 [S7]). Prevention: positive diagnosis only; protected-data wait; free-space check; everything else to `.failed`.
2. **Classifying by codes that SwiftData does not expose** (L1-b). Thrown `SwiftDataError` has domain `SwiftData.SwiftDataError`, code 1, no underlying error. Prevention: `SwiftDataError` equality plus pre-open and post-failure file probes; characterization tests on the iOS 27.2 simulator.
3. **Downgrade or newer store treated as damage** (L1-c). A healthy newer store can throw the same error as an amended schema. Prevention: read `NSStoreModelVersionIdentifiers` before any move; newer-than-known means "update the app", never move.
4. **Count-based retention evicts the only real snapshot** (L1-f). Repeated recoveries of empty stores push out the one containing data. Prevention: do not snapshot empty stores; trim by value; never trim in the same call as a new snapshot.
5. **Silent A3-1 no-op or in-place amend** (A3-1-a, A3-1-b). `#Index` alone does not change the entity hash; an in-place amend reproduces the owner's 134504 incident. Prevention: freeze SchemaV5 first; add `hashModifier` in V6; lightweight stage; assert identifiers, `sqlite_master` and row counts.
6. **Interleaved update/remove recreates an orphan Health sample** (L2-a). Prevention: sticky removal and attachment checks inside `HealthService`; a controllable fake to test interleavings.

Also: copying only the `.sqlite` file loses committed data (L1-d, measured: 0 rows vs 200); `try? save()` hides failures (L2-b); `StoreBootstrap` will exceed 300 lines if logic is added in place (M-4); L3 defects labelled flaky when they are deterministic audit findings (L3-a); simulator locale is Polish, so system UI must be matched by identifier (L3-b); `RunSomeTests` with a class selector runs skipped crash-prone methods (L3-d).

---

## Implications for Roadmap

Phase numbering continues after v1.4 (next is 12). Two sources propose different orders for L3; this section makes a recommendation and flags it (Contradictions C9).

### Phase 12: Test foundation and error characterization
**Rationale:** Every later decision depends on real error shapes and schema hashes. Two research files say the existing evidence is host-only or partly simulator-only and must be re-pinned.
**Delivers:** Fixture builders (garbage, empty, truncated, chmod 000, read-only directory, V5-store-with-old-plan, main-only copy); simulator characterization tests that record the thrown `SwiftDataError` for each; per-version schema hash fingerprint test (golden table; failure message says "if OS bump, regenerate; if not, you amended a shipped schema"); test asserting plan identifiers are unique and strictly increasing.
**Addresses:** classifier foundation (FEATURES Cat. 1), root-cause guard (FEATURES Cat. 2).
**Avoids:** Pitfalls L1-b, A3-1-d, A3-1-c.
**Uses:** `SwiftDataError`, `~=`, `metadataForPersistentStore` (pending D1), `SQLite3` (pending D1).

### Phase 13: L3 UI-test triage and stabilization
**Rationale:** The recovery UI phases need a trustworthy UI-test gate (PITFALLS recommends this before L1 UI tests; ARCHITECTURE placed it later, see C9).
**Delivers:** Each failing test run 3 times in isolation and classified; deterministic defects fixed or triaged with owner input; identifier-based system UI matching; explicit method selectors; shared English launch-argument helper plus a small Polish-locale suite.
**Avoids:** Pitfalls L3-a, L3-b, L3-c, L3-d.
**Known items:** `HistoryUnitDisplayUITests.test_unitSwitch_reRendersSubtitle`; Export dismiss save-panel test; `SettingsAccessibilityAuditUITests` (contrast, `none#type=nil`); `EditDrinkAccessibilityAuditUITests` (Price contrast, ax5 Volume clipping). Audit failures are product findings: fix UI, or narrow the issue handler with a stated reason. Never blanket-skip.

### Phase 14: L1 store-open safety net (Domain only)
**Rationale:** Must exist before any device runs SchemaV6 and before any recovery UI.
**Delivers:** `StoreOpenFailure` classifier (allowlist: `unknownDataStoreSchema` only after the newer-version guard; `corruptStore` only with proven file corruption); `StoreSnapshot`, catalog and manifest; persistent recovery marker written before the move; `PreMigrationBackup` + marker; `StoreBootstrap` split; `StartupError` stops discarding `underlying` and gains typed cases; G3 test (`makeContainer_unreadableStore_recoversAndReturnsFreshContainer`) rewritten (its chmod 000 fixture must no longer recover); Delete All Data clears both roots; retention by value.
**Addresses:** FEATURES Cat. 1, 2, 5.
**Avoids:** Pitfalls L1-a, L1-c, L1-d, L1-f, L1-i (single-flight), M-4.
**Coverage target:** 100% Domain layer.

### Phase 15: L1 surfacing, profile invariant and restore
**Rationale:** Depends on the catalog and classifier from Phase 14. Standard patterns, but a real-device run against the owner's actual `RecoveredStores/` is the acceptance step.
**Delivers:** Dashboard recovery card and Settings "Recovered data" section (navigation context needs owner confirmation); `StoreRecoveryService`; `StoreRestore` via scratch copy; `DataImporter.ProfileMergePolicy`; OBS-C empty state; `ShellStartup` profile invariant (pending decision C5); `UITestSeed` snapshot hook (launch-argument gated, compiled out of Release); ADR-0017; `docs/architecture.md`, `docs/domain.md`, open-questions updates.
**Addresses:** FEATURES Cat. 3, 4, 6.
**Avoids:** Pitfalls L1-e, L1-h, L1-g (pending D3), M-5.
**UI tests required** for the card, the section, restore and the empty state.

### Phase 16: L2 Health write hooks
**Rationale:** Services-only and schema-independent. Can run in parallel with 14 or 15.
**Delivers:** Typed `HealthLinkOutcome`; `do/catch` save with category-only log; `isDetached` guards after each `await`; sticky removal; interleaving tests (update-then-remove, remove-then-update, write-then-remove, double update) using a controllable fake; save-failure injection through a throwing closure.
**Avoids:** Pitfalls L2-a, L2-b, L2-c.
**Open design choice:** whether the hook saves at all (C7).

### Phase 17: A3-1 SchemaV6 `#Index`
**Rationale:** Hard dependency on Phases 14 and 15 (backup, classifier and restore must ship first). One-way schema change; owner approval before release.
**Delivers:** Freeze current live shape as nested `SchemaV5` (snapshot-on-divergence, ADR-0009); `SchemaV6` with `#Index<ConsumptionEvent>([\.consumptionDate])` **and** `@Attribute(hashModifier: "...")` on `consumptionDate`; `MigrationStage.lightweight(fromVersion: SchemaV5.self, toVersion: SchemaV6.self)`; V5 fixture; migration test asserting `didRecover == false`, identifiers `6.0.0`, index on the `ZCONSUMPTIONDATE` column, row counts and sampled values unchanged; fresh-install index parity test; OSSignposter baseline and after.
**Avoids:** Pitfalls A3-1-a through A3-1-e.
**Gate:** spike first (failing test opening a V5 fixture through the V6 plan). If the spike shows a different hash outcome than measured, stop and re-plan.

### Phase 18: L4 Dashboard flash (device-bound, time-boxed)
**Rationale:** Cannot be gated on automated tests. Must not be confounded by the index change: record a baseline before Phase 17 or strictly after it.
**Delivers:** Device evidence with Instruments (Animation Hitches, SwiftUI) and screen recording; one-variable-at-a-time bisect (no `glassEffect`, `.regularMaterial`, sheet vs no sheet, Reduce Transparency); test of hypothesis H7 (does Add Drink dismissal recreate the UIKit tab shell or re-run `makeUIViewController`); outcome is either a fix or a minimal repro plus Feedback.
**Avoids:** Pitfall L4-a, L3-d (D1 crash is a separate defect).
**Blocked by:** owner device access and explicit approval (D5). AGENTS.md forbids extending UIKit without approval.

### Phase Ordering Rationale

- Safety net (14, 15) precedes the first device run of any new schema (A3-1). Hard rule from STACK, ARCHITECTURE and PITFALLS.
- Test foundation (12) and L3 triage (13) precede the recovery UI tests so the gate is trustworthy (PITFALLS order; ARCHITECTURE puts L3 at 15, see C9).
- L2 (16) is disjoint from schema and recovery code; can overlap.
- L4 (18) last because it is device-bound and an index change could move the symptom.
- Full-suite runs: propose (never start) at the end of Phases 14, 15 and 17, which touch shared Domain code (AGENTS.md).

### Research Flags

Phases needing deeper research or a device during planning:
- **Phase 12:** characterization of real iOS 27.2 simulator error shapes; `backwardMigration` and `unknownSchema` semantics (Apple pages returned titles only; LOW).
- **Phase 14:** locked-device and disk-full error shapes (UNVERIFIED; needs physical device or fill-disk test); whether a failed in-place migration leaves the original file intact (LOW).
- **Phase 15:** real-device restore against the owner's `RecoveredStores/`; navigation context (AGENTS.md "ask first").
- **Phase 17:** checksum/hash spike before any plan is written (LOW); CloudKit mirroring impact of `hashModifier` and `#Index` (UNVERIFIED).
- **Phase 18:** device-only; cannot be planned as a fix until a measurement exists. Unresolved since 2026-09.

Phases with standard patterns (skip research-phase):
- **Phase 16:** `do/catch`, `Logger`, injected save closure, existing `HealthWriting` fake pattern.
- **Phase 13:** XCUITest waits and identifiers; Apple XCUITest docs cited in STACK.md section 7.

---

## Contradictions and Uncertainties (preserved, not resolved)

**C1. Does `#Index` change the entity version hash? (critical)**
- STACK.md section 3 and PITFALLS.md A3-1-a: measured hash-neutral on macOS 27.2.1 host (SwiftData 27.2). A `.lightweight` stage alone builds no index. Adding `hashModifier` changes the hash and builds the index. [EXP, host only]
- ARCHITECTURE.md Decision 7: unresolved. States "Whether adding only an index changes the entity version hash is not stated in the documentation". Plans a fallback to `hashModifier` only "if hashes collide".
- FEATURES.md "Unverified": "`#Index` addition is lightweight-eligible" rated LOW.
- The original A3-1 brief (`#Index` plus stage is sufficient) is contradicted by the measurement.
- **Status:** STACK and PITFALLS agree on measured behaviour; ARCHITECTURE's fallback is the same design. Not yet re-run on the iOS 27 simulator. Phase 17 spike must confirm.

**C2. Is the Core Data error-code path reachable from `ModelContainer.init`?**
- ARCHITECTURE.md Decision 1 table: `unknownSchema` detection "via `SwiftDataError.~=`, plus `NSCocoaErrorDomain` 134504 in the chain as a fallback"; `corruptStore` "whose chain has `NSSQLiteErrorDomain` 26 or 11".
- STACK.md headline 1 and section 1.1 (EMPIRICAL, simulator, 8 scenarios): thrown error has no underlying error; domain constant `SwiftData.SwiftDataError`, code 1.
- PITFALLS.md L1-b and FEATURES.md Cat. 1: same as STACK.
- **Status:** ARCHITECTURE's chain-based rules are not implementable on the thrown value as measured. Use them only on the pre-open probe path, or drop them.

**C3. Simulator versus host evidence.**
- STACK.md says probes 1 and 2 (error identity, `#Index` basics) ran on iPhone 18 Pro iOS 27.2 simulator; probe 3 (`#Index` hash) ran on macOS 27.2.1 host.
- PITFALLS.md says all experiments ran on the macOS 27.2 host, not the iOS 27 simulator.
- **Status:** conflict in what ran where. Treat every EMPIRICAL claim as host-only until re-pinned in Phase 12.

**C4. Which error does a downgrade or newer store throw?**
- STACK.md section 1.1: `backwardMigration` thrown when opening a V5 store with schema V4 and the full plan. [EXP]
- PITFALLS.md L1-c experiment 5: V3 store opened by a plan knowing only V1 and V2 throws `unknownDataStoreSchema` (same error as an amended schema). [EXP]
- ARCHITECTURE.md Decision 1: `newerSchema` = `backwardMigration`, "do not move".
- **Status:** both may be true (the discriminator may be whether the store version is present in the plan). If `unknownDataStoreSchema` can mean "newer store", the ARCHITECTURE allowlist moves healthy newer stores aside. The pre-open `NSStoreModelVersionIdentifiers` check (PITFALLS L1-c) is the required guard. Depends on D1.

**C5. Profile after recovery: placeholder defaults or explicit prompt? (direct contradiction)**
- ARCHITECTURE.md Decision 5 (recommended A): insert a placeholder `UserProfile` with default values (70 kg, male, WHO per ARCHITECTURE; PITFALLS L1-h names the same defaults) at epoch `modifiedDate`, so a restored profile wins last-write-wins.
- FEATURES.md Cat. 6 table stakes and Anti-features: "After a recovery, never silently fabricate a default profile (70 kg, male)"; "Fabricating a default profile" is an anti-feature.
- PITFALLS.md L1-h: a default profile gives "silently wrong" guideline and later BAC numbers.
- **Status:** ARCHITECTURE's placeholder is the fabrication FEATURES forbids. Owner decision D4.

**C6. Backup exclusion for recovered and pre-migration copies.**
- STACK.md section 1.6: keep `RecoveredStores/` included in device backups (product decision; API exists).
- PITFALLS.md L1-g: exclusion is a trade-off to decide; privacy argument for exclusion.
- FEATURES.md Cat. 5: "Exclude recovery folders from device backup" listed as an anti-feature (do not do).
- ARCHITECTURE.md: "same protection class as the live store"; no exclusion stated.
- **Status:** three positions. Owner decision D3.

**C7. Should `HealthWriteHooks` save at all?**
- STACK.md section 5: replace `try? save()` with `do/catch`; move save inside the serialized block.
- ARCHITECTURE.md Decision 6 (B): save the user's own mutation at the call site before starting the Health task; hook saves only the link cache.
- PITFALLS.md L2-b: `healthKitUUID` is a device-local cache; the explicit save may be unnecessary (autosave is enabled); "decide with the owner whether the cache needs an explicit save at all."
- **Status:** three designs. Owner decision D7.

**C8. Does Health orphan cleanup have a verified API?**
- FEATURES.md Cat. 8 and Finding 5: cites `HKQuery.predicateForObjects(withMetadataKey:)` and `deleteObjects(of:predicate:)` from Apple docs [S12].
- PITFALLS.md L2-c: the predicate API "must be verified against Apple documentation before use... flagged unverified."
- **Status:** FEATURES cites a doc page; PITFALLS did not verify. Re-check the symbol page in Phase 16 before relying on it.

**C9. Phase order for L3.**
- ARCHITECTURE.md build order: L3 is Phase 15, after L2, before A3-1 and L4; "best before 13's gate".
- PITFALLS.md recommended order: L3 triage second, before L1 recovery, because L1 UI tests need a trustworthy gate.
- **Status:** this summary follows PITFALLS (Phase 13). Roadmapper to confirm.

**C10. Index name and its assertion.**
- PITFALLS.md experiment: index name `Z_Ev_SwiftDataIndexOnBinaryd`; STACK.md guesses `Z_ConsumptionEvent_SwiftDataIndexOnBinaryconsumptionDate` by analogy; PITFALLS recommends asserting the column, not the name.
- **Status:** assert the column via `PRAGMA index_list` / `sqlite_master` in tests; do not hard-code the name.

**C11. Existing project docs versus code.**
- `docs/architecture.md` and v1.2 research: recovery logs NSError domain and code for diagnosis. Those values are constant (`SwiftData.SwiftDataError`, 1); the log has carried no information.
- ADR-0012 decision 3 says any delete-all flow must set `onboardingDone = false`; `DeleteAllData.run` does not (ARCHITECTURE G4).
- v1.3 A3-1 research claimed `#Index` changes the hash and needs V(n+1) plus a stage to be safe; measured behaviour is hash-neutral (see C1).
- open-questions.md WR-01 "observed signature" (259 with SQLite 26) is visible only in console output, not in the error (PITFALLS L1-b).

**C12. Retention policy.**
- ARCHITECTURE.md: keep 3 recovered snapshots plus 1 pre-migration backup per source version.
- FEATURES.md: keep until acknowledged or restored, then expire after 30–90 days (owner decision); always keep the newest non-empty snapshot.
- PITFALLS.md L1-f: never trim by recency alone; do not snapshot empty stores.
- **Status:** three rules. Owner decision D6 (window), plus a fixed rule for empty snapshots (consensus).

**C13. Locked-device and disk-full shapes (UNVERIFIED, all files agree).**
- STACK.md section 4 and PITFALLS.md L1-a: exact error for a store opened before first unlock is unknown. Expected `loadIssueModelContainer`, but a permission-class errno is not reproducible on the simulator.
- Disk full: may appear as `loadIssueModelContainer`, SQLite 13, or `NSFileWriteOutOfSpaceError` 640. Not reproduced.
- ARCHITECTURE.md routes both through `lockedOrBusy` / `outOfSpace` kinds; FEATURES.md marks codes LOW.
- **Status:** the transient branch is designed but its trigger codes are assumptions. Default to "do not move" until verified on a device or fill-disk test.

**C14. Probes and the AGENTS.md "no CoreData" rule.**
- AGENTS.md: "Persistence: SwiftData. Do NOT propose CoreData."
- STACK.md section 1.4: proposes `metadataForPersistentStore`, `isConfiguration(withName:compatibleWithStoreMetadata:)`, `entityVersionHashesByName` and `NSManagedObjectModel.makeManagedObjectModel(for:)` as read-only probes; asks for explicit owner OK. Also suggests a `import SQLite3` fallback for the hash plist.
- ARCHITECTURE.md Decision 3 (B): rejects the same metadata probe "partly on this ground" (touches Core Data types, close to the line). Recommends a UserDefaults schema-version marker instead.
- PITFALLS.md L1-b and L1-c: recommends the `metadataForPersistentStore` probe as the main pre-open check.
- **Status:** contradictory recommendations. The two files that propose the probe are the two that need it for the newer-store guard (C4). Depends on D1. Fallback if refused: `SQLite3`-only probes plus a UserDefaults marker; the newer-store guard then rests on the marker alone (weaker; roadmapper must note this).

**C15. Restore on a copy in place versus a scratch copy.**
- ARCHITECTURE.md, PITFALLS.md L1-e and FEATURES.md Cat. 4: consensus on restore by import through a scratch copy, never by file swap, never opening the original in place.
- STACK.md section 1.6 describes a file-level "restore from RecoveredStores" sequence (move the chosen snapshot's files into the live location, open, roll back). That is a file swap, which the other three files reject. **Recommend the import design; STACK's sequence is superseded.**

---

## Owner Decisions (consolidated, one list)

Planning should not start the affected phase until its decision is recorded.

| ID | Decision needed | Options | Source | Blocks |
|----|-----------------|---------|--------|--------|
| D1 | Allow read-only Core Data metadata calls (`metadataForPersistentStore`, `isConfiguration(...)`, `entityVersionHashesByName`, `makeManagedObjectModel(for:)`) and read-only `import SQLite3` probes, given AGENTS.md "do NOT propose CoreData"? | (a) allow read-only Core Data metadata; (b) SQLite3-only probes; (c) UserDefaults marker only | STACK 1.4; ARCHITECTURE D3; PITFALLS L1-b, L1-c; C4, C14 | Phase 12, 14 |
| D2 | Automatic move-aside even for proven corruption, or ask first? | (a) automatic for `.provenCorrupt` only; (b) always ask first | STACK 1.3, 4 | Phase 14 |
| D3 | Keep `RecoveredStores/` and pre-migration backups in device backups? | (a) included (STACK; FEATURES anti-feature); (b) excluded (PITFALLS L1-g) | STACK 1.6; PITFALLS L1-g; FEATURES Cat. 5; C6 | Phase 14 |
| D4 | Profile after recovery: placeholder with defaults, explicit profile-repair sheet, or empty state only? | (a) placeholder at epoch (ARCHITECTURE); (b) no fabrication, explicit repair/restore (FEATURES, PITFALLS) | ARCHITECTURE D5; FEATURES Cat. 6; PITFALLS L1-h; C5 | Phase 15 |
| D5 | L4 device access: approve physical-device Instruments capture and screen recording on owner's iPhone? Project memory says runs and tests use simulator only. | (a) approve device session; (b) accept simulator-only evidence (judged insufficient in todo) | STACK 8; PITFALLS L4-a; ARCHITECTURE L3/L4 | Phase 18 |
| D6 | Snapshot retention window and rule for empty snapshots. | (a) keep 3 by mtime (current); (b) 30–90 day expiry, keep newest non-empty; (c) by value | ARCHITECTURE 5; FEATURES Cat. 5; PITFALLS L1-f; C12 | Phase 14 |
| D7 | Should `HealthWriteHooks` save the link cache explicitly at all? Save the user's own mutation at the call site? | (a) do/catch save inside serialized block (STACK); (b) call-site save + typed outcome (ARCHITECTURE); (c) no explicit save, autosave (PITFALLS) | STACK 5; ARCHITECTURE D6; PITFALLS L2-b; C7 | Phase 16 |
| D8 | Backup failure with a pending migration: block launch with `.failed(.backupFailed)` or proceed unprotected? | (a) block (ARCHITECTURE recommends); (b) proceed | ARCHITECTURE D3, open decision 1 | Phase 14 |
| D9 | Offer an explicit "Set aside my data and start fresh" action for `unknown` open failures, or Retry plus diagnostics only? | (a) offer with confirmation; (b) Retry only | ARCHITECTURE D1, open decision 2 | Phase 14, 15 |
| D10 | Navigation context for the Dashboard recovery card and the Settings "Recovered data" section. | Owner confirms (AGENTS.md "ask before assuming") | ARCHITECTURE D2, open decision 3; AGENTS.md | Phase 15 |
| D11 | ADR-0012 vs `DeleteAllData`: should Delete All Data set `onboardingDone = false`, or amend ADR-0012 to match shipped "reset profile, keep onboarding" behaviour? | (a) code follows ADR; (b) ADR amended | ARCHITECTURE G4, open decision 4 | Phase 15 |
| D12 | Restore fidelity: accept loss of the event-to-template link (recommended), or fund a model-to-model restore later? | (a) accept; (b) later phase | ARCHITECTURE D4, open decision 5; G5 | Phase 15 |
| D13 | Approval to release SchemaV6 to devices (one-way change). | Explicit per-action approval | AGENTS.md change hygiene; ARCHITECTURE open decision 6 | Phase 17 release |
| D14 | Include a "Remove DrinkPulse data from Apple Health" orphan-cleanup action in v1.5, or defer? | (a) v1.5 (FEATURES differentiator); (b) defer | FEATURES Cat. 8; C8 | Phase 16 |
| D15 | Owner's real `RecoveredStores/` snapshot as acceptance fixture: when and how is it provided? | Device step with owner | ARCHITECTURE G7; FEATURES | Phase 15 acceptance |

---

## Gaps to Address

- **Error shapes on the iOS 27.2 simulator (Phase 12):** every classifier branch is host-verified or inferred. Characterization tests come first; classifier tests assert on captured shapes.
- **`backwardMigration` and `unknownSchema` semantics (Phase 12):** Apple symbol pages returned titles only. Treat as "do not move" until tested.
- **Locked-device and disk-full errors (Phase 14, device):** not reproduced; keep the transient branch as "do not move" by default.
- **Failed in-place migration leaves original intact? (Phase 14):** unverified; the pre-migration copy is the mitigation regardless.
- **Newer-store guard (Phase 14):** depends on D1. If D1 is refused, the guard uses a UserDefaults marker, which can be wrong after reinstall or defaults reset; document the weakened guarantee.
- **`#Index` hash and migration on iOS (Phase 17):** repeat the five-row experiment on the iOS 27.2 simulator; confirm `hashModifier` is CloudKit- and HealthKit-safe (no doc says so).
- **Index under CloudKit mirroring (future):** unverified; sync is OFF; recheck when sync work starts.
- **Hash stability across OS and Xcode versions:** the golden-hash test may fail on an OS bump; the failure message must say how to tell an OS bump from an amendment.
- **Health orphan predicate (Phase 16):** re-verify `predicateForObjects(withMetadataKey:)` against the Apple symbol page before use (C8).
- **Flash reproduction (Phase 18):** XCUITest cannot detect sub-second flicker (LOW); no automated guard is planned.
- **Log hygiene:** replace `domain`/`code` log fields (constant) with diagnosis enum names; no `localizedDescription`, no paths, no values.
- **Full-suite runs:** propose, never start, at the end of Phases 14, 15 and 17 (AGENTS.md). Owner chooses.

---

## Sources

### Primary (Apple documentation, HIGH confidence unless noted)
- [S1] SwiftDataError and members (`unknownDataStoreSchema`, iOS 27 only; `backwardMigration`, `unknownSchema`, `loadIssueModelContainer` pages returned titles only): https://developer.apple.com/documentation/swiftdata/swiftdataerror ; https://developer.apple.com/documentation/swiftdata/swiftdataerror/unknowndatastoreschema
- [S2] `#Index` macro, `Attribute` hash modifier: https://developer.apple.com/documentation/swiftdata/index(_:)-74ia2 ; https://developer.apple.com/documentation/swiftdata/schema/attribute/hashmodifier
- ModelContainer, ModelConfiguration (`allowsSave`, `cloudKitDatabase`), MigrationStage, SchemaMigrationPlan, VersionedSchema: https://developer.apple.com/documentation/swiftdata
- Store metadata API: https://developer.apple.com/documentation/coredata/nspersistentstorecoordinator/metadataforpersistentstore(type:at:options:) ; `isConfiguration(withName:compatibleWithStoreMetadata:)`; `entityVersionHashesByName`
- Core Data error codes (iOS 27.2 SDK header `CoreDataErrors.h`)
- Data protection: https://developer.apple.com/documentation/foundation/fileprotectiontype/completeuntilfirstuserauthentication ; https://developer.apple.com/documentation/uikit/uiapplication/isprotecteddataavailable
- Backup exclusion: https://developer.apple.com/documentation/foundation/urlresourcekey/isexcludedfrombackupkey ; https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup ; https://developer.apple.com/documentation/foundation/using-the-file-system-effectively
- HealthKit: https://developer.apple.com/documentation/healthkit/hkerror/errordatabaseinaccessible ; https://developer.apple.com/documentation/healthkit/protecting-user-privacy ; [S12] `deleteObjects(of:predicate:)`, `predicateForObjects(withMetadataKey:)`
- XCUITest and accessibility: https://developer.apple.com/documentation/xcuiautomation/xcuielement ; https://developer.apple.com/documentation/xcuiautomation/xcuiaccessibilityaudittype ; https://developer.apple.com/documentation/xctest/xctwaiter ; https://developer.apple.com/documentation/xctest/handling-ui-interruptions ; https://developer.apple.com/documentation/accessibility/performing-accessibility-audits-for-your-app (symbol page returned 404 in one session; signature not re-read)
- Performance tooling: https://developer.apple.com/documentation/xcode/improving-app-responsiveness ; https://developer.apple.com/documentation/xcode/understanding-and-improving-swiftui-performance ; https://developer.apple.com/documentation/os/ossignposter ; https://developer.apple.com/documentation/xctest/xcthitchmetric
- HIG: [S3] Alerts https://developer.apple.com/design/human-interface-guidelines/alerts ; [S4] Feedback ; [S5] Onboarding ; [S13] Launching ; [S22] HealthKit ; [S24] Loading
- [S18] TN3164 CloudKit sync debugging: https://developer.apple.com/documentation/technotes/tn3164-debugging-the-synchronization-of-nspersistentcloudkitcontainer
- SQLite result codes and WAL semantics: https://www.sqlite.org/rescode.html ; https://www.sqlite.org/wal.html (HIGH for SQLite; mapping to the NSError chain MEDIUM)

### Secondary (Apple Developer Forums, MEDIUM, anecdotal or DTS replies as marked)
- [S6] Staged migration 134504, shared unversioned models (DTS): https://developer.apple.com/forums/thread/826633
- [S7] iOS 26.1 134140 missing mapping model, array attribute mapping (DTS): https://developer.apple.com/forums/thread/806161
- [S8] Core Data with File Protection, migration without a Core Data model: https://developer.apple.com/forums/thread/682074 ; https://developer.apple.com/forums/thread/837257
- [S9] Locked-device and protected-data reports: https://developer.apple.com/forums/thread/120905 ; https://developer.apple.com/forums/thread/760119 ; https://developer.apple.com/forums/thread/756604
- [S19] Complete SwiftData reset: https://developer.apple.com/forums/thread/769086
- [S20] CloudKit duplicates, no unique constraints: https://developer.apple.com/forums/thread/699634 ; https://developer.apple.com/forums/thread/707519 ; https://developer.apple.com/forums/thread/787019 (DTS, zone reset)
- [S21] Container creation fails when iCloud storage is full (no replies): https://developer.apple.com/forums/thread/769329
- [S23] Liquid Glass sheet dismissal and tab glass: https://developer.apple.com/forums/thread/826863 ; https://developer.apple.com/forums/thread/822769 (DTS) ; https://developer.apple.com/forums/thread/800118 ; https://developer.apple.com/forums/thread/834761 ; https://developer.apple.com/forums/thread/824566
- [S25] / [S26] SwiftData init failures in production (no answers): https://developer.apple.com/forums/thread/742904 ; https://developer.apple.com/forums/thread/841153
- Backup and restore of SwiftData files: https://developer.apple.com/forums/thread/736377 ; I/O errors when swapping files under a live container: https://developer.apple.com/forums/thread/775476 ; container failing before migration callbacks: https://developer.apple.com/forums/thread/758275 ; custom stage behaviour: https://developer.apple.com/forums/thread/748049 ; destroy leaves -wal/-shm: https://developer.apple.com/forums/thread/741362 ; iCloud sign-out wipes local store: https://developer.apple.com/forums/thread/811294 ; duplicate version checksums: https://developer.apple.com/forums/thread/788198

### Tertiary (community, LOW to MEDIUM; not authoritative)
- [S10] Donny Wals, SwiftData migrations: https://www.donnywals.com/a-deep-dive-into-swiftdata-migrations/
- [S11] Migration checklists (pre-migration backup): https://charleswiltgen.github.io/Axiom/skills/persistence/swiftdata-migration ; https://blakecrosley.com/blog/swiftdata-migrations-guide
- Scott Driggers, ModelContainer creation errors (134504, 134110, 134100): https://scottdriggers.com/blog/swiftdata-modelcontainer-creation-crash/ ; summary https://mjtsai.com/blog/2025/07/23/ways-swiftdatas-modelcontainer-can-error-on-creation/
- useyourloaf, SwiftData indexes: https://useyourloaf.com/blog/swiftdata-indexes/ ; system alerts in UI tests: https://useyourloaf.com/blog/handling-system-alerts-in-ui-tests/
- Day One recovery and merge guidance: [S14] https://dayoneapp.com/guides/data-loss-and-recovery-options/ ; [S15] https://forums.dayoneapp.com/forums/topic/opening-app-result-in-an-error-occurred-during-persistent-store-migration/
- Bear restore and migration risk: [S16] https://bear.app/faq/backup-restore/ ; [S17] https://bear.app/faq/where-are-bears-notes-located/

### Experiments (this research, not repository tests)
- STACK.md probes 1 and 2 (error identity; reported on iPhone 18 Pro simulator, iOS 27.2) and probe 3 (`#Index` hash; macOS 27.2.1 host). PITFALLS.md experiments 1 to 9 (macOS host). Venue conflict recorded in C3. All must be re-run as repository tests on the iOS 27 simulator before being relied on.
- CLI listings: `xcodebuild -help`, `xcrun xctrace list templates`, `xcrun xcresulttool help` (Xcode 27.2).

### Project sources read
`drinkpulse/Domain/Persistence/` (StoreBootstrap, StartupError, ContainerLoadState, MigrationPlan, SchemaV4, SchemaV5), `drinkpulse/drinkpulseApp.swift`, `drinkpulse/Services/HealthWriteHooks.swift`, `HealthService.swift`, `Features/Settings/DeleteAllData.swift`, `Features/Shell/RootShellView.swift`, `ShellStartup.swift`, `StartupErrorView.swift`, `UITestSeed.swift`, `drinkpulse.entitlements`, `docs/architecture.md`, `docs/decisions/0004, 0008, 0009, 0010, 0011, 0012`, `docs/DEVLOG.md` (2026-06-28 SchemaV3 hotfix), `.claude/context/open-questions.md`, `.planning/milestones/v1.4-phases/11-ios-27-release-verification/11-DECISION-OBS-C.md`, `.planning/milestones/v1.4-phases/10-data-platform-integration-modernization/10-01-SUMMARY.md`, `.planning/AUDIT-BACKLOG-2026-11-30.md`, `.planning/todos/pending/2026-09-18-diagnose-dashboard-flash-after-sheet-dismissal.md`, `.planning/todos/pending/2026-11-13-history-edit-uitests-failing.md`, `.planning/todos/pending/2026-11-13-export-dismiss-uitest-flaky.md`.

---

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | MEDIUM-HIGH | APIs verified in SDK or Apple docs. Probe-based choices depend on D1 (AGENTS.md) and on host-vs-simulator evidence (C3). |
| Features | MEDIUM | Apple API facts HIGH. "What other apps do" MEDIUM-LOW (no vendor documents recovery UX). Profile policy contradicts across files (C5). |
| Architecture | MEDIUM-HIGH | Current flow read from code, HIGH. Classifier rules MEDIUM (chain-based rules not implementable as measured, C2). `#Index` path LOW until Phase 17 spike. |
| Pitfalls | MEDIUM-HIGH | Experiments real but partly host-only (C3). Locked-device and disk-full shapes UNVERIFIED. |

**Overall confidence:** MEDIUM. The safety net design is consistent across all four files. The specific error-shape assumptions, the `#Index` migration mechanics and the profile policy are not settled and must be resolved in Phases 12, 17 and 15 respectively.

---
*Research completed: 2026-12-06*
*Ready for roadmap: yes, after owner decisions D1, D4, D6 are recorded; other decisions can be deferred per phase.*
