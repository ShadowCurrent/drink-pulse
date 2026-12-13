# Phase 12: Store error shapes (Phase 14 classifier reference)

**Source of truth:** the tests in drinkpulseTests/Domain/Persistence/ (suite StoreErrorShapeTests, including its StoreErrorShapeTests+Variants.swift extension file, and suite StoreProbeCharacterizationTests). This table mirrors them for Phase 14 planners; update both together.

- **OS:** iOS 27.2 (simulator runtime)
- **Simulator:** iPhone 18 Pro
- **Xcode:** 27.2 (27B52)
- **Measured:** 2026-12-07, through Xcode MCP `RunSomeTests`, confirmed in the xcresult
- **Failure message on drift:** `error shape changed for <category>: review the Phase 14 classifier`

Privacy: only the case name, bridged domain, code, `userInfo` emptiness and underlying-error presence are recorded. No error description and no file path appears here or in the test messages.

## Open-path error shapes (D-10, D-13)

Open path names the schema and plan the test passed to `ModelContainer(for:migrationPlan:configurations:)`. "Production" is the call `StoreBootstrap` makes: the unversioned live `Schema` plus `MigrationPlan`.

| Category | Fixture recipe | Open path | Outcome | Domain | Code | userInfo | Underlying error | Device status |
|----------|----------------|-----------|---------|--------|------|----------|------------------|---------------|
| garbage | 4096 deterministic bytes (`i % 251`) as the store file, no sidecars | production: unversioned live Schema + MigrationPlan | throws `loadIssueModelContainer` | SwiftData.SwiftDataError | 1 | empty | none | simulator-verified |
| empty | 0-byte store file, no sidecars | production: unversioned live Schema + MigrationPlan | opens, 0 events (a fresh empty store is created in place) | — | — | — | — | simulator-verified |
| truncated | valid 200-event V5 store cut to 100 B; `-shm` and an empty `-wal` kept | production: unversioned live Schema + MigrationPlan | throws `loadIssueModelContainer` | SwiftData.SwiftDataError | 1 | empty | none | simulator-verified |
| unreadable | valid 5-event V5 store, main file `chmod 000` | production: unversioned live Schema + MigrationPlan | throws `loadIssueModelContainer` | SwiftData.SwiftDataError | 1 | empty | none | UNVERIFIED on device: simulator process permissions may differ from a device sandbox; a locked device (Data Protection) is detected by `isProtectedDataAvailable` in Phase 14 D-06, not by this error shape |
| readOnlyDirectory | RESEARCH 5c: valid 5-event store, sidecars removed, directory `0o555` | production: unversioned live Schema + MigrationPlan | throws `loadIssueModelContainer` | SwiftData.SwiftDataError | 1 | empty | none | UNVERIFIED on device: directory permissions and file-system semantics may differ on a device |
| unknownModelVersion | RESEARCH 6a: valid 5-event V5 store | Schema(versionedSchema: SchemaV4.self) + PlanV1toV4 | throws `unknownDataStoreSchema` | SwiftData.SwiftDataError | 1 | empty | none | simulator-verified |
| storeNewerThanApp | store written through the unversioned `Schema(SchemaV99.models)` (V5 plus `futureNote`), 5 events | production: unversioned live Schema + MigrationPlan | throws `unknownDataStoreSchema` (see C4 note) | SwiftData.SwiftDataError | 1 | empty | none | simulator-verified |
| mainWithoutWal | RESEARCH 8b: main file of a 200-event store copied alone while the seeding container is alive | production: unversioned live Schema + MigrationPlan | opens, 0 events (silent loss: the rows were in the `-wal`) | — | — | — | — | UNVERIFIED on device: WAL checkpoint timing and file-system semantics may differ on a device |

### Variants (extension file StoreErrorShapeTests+Variants.swift, same suite)

| Variant | Fixture recipe | Open path | Outcome | Domain | Code | userInfo | Underlying error | Device status |
|---------|----------------|-----------|---------|--------|------|----------|------------------|---------------|
| truncated (half cut) | valid 200-event store cut to half its size, sidecars as left by the release (`-wal` 0 B, `-shm`) | production: unversioned live Schema + MigrationPlan | throws `loadIssueModelContainer` | SwiftData.SwiftDataError | 1 | empty | none | simulator-verified |
| readOnlyDirectory 5a | directory `0o555`, no store file | production: unversioned live Schema + MigrationPlan | throws `loadIssueModelContainer` | SwiftData.SwiftDataError | 1 | empty | none | UNVERIFIED on device: directory permissions may differ on a device |
| readOnlyDirectory 5b | valid 5-event store with its 0-byte `-wal` and its `-shm`, directory `0o555` | production: unversioned live Schema + MigrationPlan | opens, 5 events | — | — | — | — | UNVERIFIED on device: directory permissions may differ on a device |
| unknownModelVersion 6b | valid 5-event V5 store | Schema(versionedSchema: SchemaV4.self) + MigrationPlan | throws `backwardMigration` | SwiftData.SwiftDataError | 1 | empty | none | simulator-verified |
| mainWithoutWal 8a | 200-event store released (its `-wal` checked to be 0 B), then its main file copied alone | production: unversioned live Schema + MigrationPlan | opens, 200 events | — | — | — | — | UNVERIFIED on device: WAL checkpoint timing may differ on a device |
| mainWithoutWal 8c | main file and live `-wal` of a 200-event store copied while the container is alive, no `-shm` | production: unversioned live Schema + MigrationPlan | opens, 200 events | — | — | — | — | UNVERIFIED on device: sidecar handling may differ on a device |

Every throwing row also asserts that none of the other known cases (`loadIssueModelContainer`, `unknownDataStoreSchema`, `backwardMigration`, `unknownSchema`) matches the error. So `unknownDataStoreSchema` (6a, storeNewerThanApp) and `backwardMigration` (6b) stay separate outcomes.

### Notes

- **Open path versus RESEARCH:** RESEARCH measured the production rows with `Schema(versionedSchema: SchemaV5.self)` + `MigrationPlan`. These tests use the production call (unversioned live `Schema` + `MigrationPlan`). Every outcome matched the RESEARCH table; no row differs.
- **C4 (storeNewerThanApp):** measured on iOS 27.2 as `unknownDataStoreSchema`, exclusively (no other known case matches). This confirms RESEARCH assumption A1. The Phase 14 classifier therefore sees the same case for "plan does not know this store version" whether the store is older-unknown (6a) or newer than the app (SchemaV99); `backwardMigration` (6b) appears only when the plan knows the store's version.
- **Release timing (found while pinning 8a):** releasing a seeding container does not checkpoint the `-wal` synchronously. In parallel scoped runs a 200-event seed still had a 94-99 KB `-wal` right after release, and the close emptied it shortly after. `StoreFailureFixture.seedValidStore` now releases inside an autorelease pool and waits (bounded, 10 s) until the `-wal` is empty. Phase 14 must not assume that a closed container has already checkpointed.
- **`unknownDataStoreSchema` availability:** the case is thrown only by processes linked on or after iOS 27; earlier links get `loadIssueModelContainer` (Apple documentation, `SwiftDataError.unknownDataStoreSchema`).

## Read-only probe (D-14)

Suite StoreProbeCharacterizationTests. Every row uses the open path "SQLite3 read-only (SQLITE_OPEN_READONLY)" through `StoreMetadataReader.probe` (no `immutable=1`, no Core Data). Drift message: `probe result changed for <case>: review Phase 14 D-02 corruption evidence`.

| Situation | Open path | open rc | prepare rc | step / value | Meaning |
|-----------|-----------|---------|------------|--------------|---------|
| Live container (kept alive), 200 events, non-empty `-wal`: `SELECT count(*) FROM ZCONSUMPTIONEVENT` | SQLite3 read-only (SQLITE_OPEN_READONLY) | 0 | 0 | row, `200` (the read-only open sees WAL content) | healthy |
| Same live store: `PRAGMA quick_check` | SQLite3 read-only (SQLITE_OPEN_READONLY) | 0 | 0 | row, `ok`; main, `-wal` and `-shm` sizes identical before and after both probes | healthy; the probe writes nothing |
| Main-only copy (fixture `mainWithoutWal`, no `-wal`, no `-shm`) | SQLite3 read-only (SQLITE_OPEN_READONLY) | 0 | 14 | — | unknown |
| Truncated to 100 B with `-shm` and an empty `-wal` kept (fixture `truncated`) | SQLite3 read-only (SQLITE_OPEN_READONLY) | 0 | 11 | — | corrupt evidence |
| Truncated to 100 B, sidecars removed | SQLite3 read-only (SQLITE_OPEN_READONLY) | 0 | 14 | — | unknown |
| Garbage, 4096 bytes (fixture `garbage`) | SQLite3 read-only (SQLITE_OPEN_READONLY) | 0 | 26 | — | corrupt evidence |
| Main file `chmod 000` (fixture `unreadable`) | SQLite3 read-only (SQLITE_OPEN_READONLY) | 14 | — | — | unknown |
| Empty 0-byte file (fixture `empty`): `PRAGMA quick_check` | SQLite3 read-only (SQLITE_OPEN_READONLY) | 0 | 0 | row, `ok` | not evidence: `quick_check` cannot see an empty file; Phase 14 needs a size or table check |
| Empty 0-byte file: `SELECT Z_PLIST FROM Z_METADATA` | SQLite3 read-only (SQLITE_OPEN_READONLY) | 0 | 1 | — | no metadata table (not a SwiftData store) |
| Extra finding, not a ninth category: released 200-event store, last full page overwritten with 0xFF, sidecars kept: `PRAGMA quick_check` | SQLite3 read-only (SQLITE_OPEN_READONLY) | 0 | 0 | row, not `ok` (a multi-line damage report) | corrupt evidence; yet the production open (unversioned live Schema + MigrationPlan) still opens and fetches all 200 events, so a successful open is no health proof |

Only rc 11, rc 26 and a non-`ok` `quick_check` count as corrupt evidence. rc 14 is always "unknown" (it also appears for a healthy main file without its sidecars).

Device status: sidecar behaviour (the need for `-wal`/`-shm` beside the main file for a read-only open, and checkpoint on close) is UNVERIFIED on device (RESEARCH A3): the device file system may behave differently from the simulator.

### Open Question 1 (golden V5 digest)

The golden V5 store digest pinned in plan 12-04 has not been compared with the owner's real device store (simulator-only rule). Offer the owner a one-time read-only `Z_METADATA` comparison during Phase 15 device acceptance.

## Phase 14 addition

Measured 2026-12-13 by plan 14-05 (`StoreOpenCoordinatorEndToEndTests.throwingStage_errorShape_isPinned`), iOS 27.2, iPhone 18 Pro simulator. Only the case (matched with `~=`), domain and code are pinned.

| Category | Fixture recipe | Open path | Outcome | Domain | Code | Device status |
|----------|----------------|-----------|---------|--------|------|---------------|
| failed custom migration stage | seeded V4 store (2 events); test plans whose V4-to-V5 `.custom` stage throws a test error in `willMigrate` (before any save) or in `didMigrate` (after one save) | unversioned live Schema + `ThrowingWillMigratePlan` / `ThrowingDidMigratePlan` | both throw `loadIssueModelContainer` (the stage's own error is not surfaced). `willMigrate`: the live main file and `-wal` are byte-identical afterwards. `didMigrate`: the store is rewritten and its `Z_METADATA` already names the V5 schema, so the metadata commit precedes `didMigrate` | SwiftData.SwiftDataError | 1 | UNVERIFIED on device |
