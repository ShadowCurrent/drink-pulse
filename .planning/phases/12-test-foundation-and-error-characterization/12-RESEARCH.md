# Phase 12: Test foundation and error characterization - Research

**Researched:** 2026-12-07
**Domain:** SwiftData store-failure fixtures, schema fingerprinting, migration-plan tests (test-only phase, iOS 27.2 simulator)
**Confidence:** HIGH for the measured behaviour (re-run this session on the iPhone 18 Pro iOS 27.2 simulator); MEDIUM for the one predicted result (the `SchemaV99` error, measured in-phase).

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Carried forward**
- **Core Data ban (Phase 14 D-01, which resolves research D1):** read store metadata only through `import SQLite3`, read-only. Read `Z_METADATA` through `PropertyListSerialization`. Do not use `NSPersistentStoreCoordinator`, `NSManagedObjectModel` or `metadataForPersistentStore`.
- **D-01:** The Core Data ban **also applies to the test target**. Tests use the same tools as production: `SQLite3` and the public SwiftData `Schema` API. No Core Data type serves as a test oracle. This way the tests exercise the same path the Phase 14 classifier will use.

**Golden hash (FOUND-03)**
- **D-02:** Each shipped schema version gets **two fingerprints**:
  1. **Structural fingerprint**, built from the public `Schema` API for the version's models: entity names, `storedProperties` (name, value type, optionality, attribute options, `originalName`, `hashModifier`), relationships (destination, delete rule, inverse, to-many), and `indices`. Build it from a canonical, sorted description. Do not use `hashValue`: it is seeded per process. `Schema` types are `Codable`, so the encoded form is one possible input. Researcher confirms which fields are reachable and stable.
  2. **Store fingerprint:** the entity version hashes (`NSStoreModelVersionHashes`) and version identifiers (`NSStoreModelVersionIdentifiers`) in the `Z_METADATA` plist of a store created in the test from that schema version, read through `SQLite3`.
- **D-03:** The failure message tells the two causes apart:
  - The structural fingerprint changed: "you AMENDED a shipped schema (SchemaVn). Revert it; add SchemaV(N+1) and a MigrationStage." This must never be fixed by regenerating the table.
  - Only the store fingerprint changed and the structure did not: "OS or SwiftData hash change. Run the migration tests, confirm they pass, then regenerate the golden table."
- **D-04:** **`SchemaV5` is pinned too.** It is shipped and points at the live model classes. Any change to the live classes without a new version must fail the test, with a message telling the developer to freeze V5 as a nested snapshot and add V6 plus a stage. This is the guard Phase 17 relies on. Reversibility: reversible, test-only.
- **D-05:** The golden table is a **Swift constant in the test file**. On a mismatch the failure message prints the fresh, ready-to-paste entry. Regenerate it manually, on purpose. The test never rewrites the table, so every regeneration shows up in a commit diff.

**Fixtures (FOUND-01, FOUND-04)**
- **D-06:** Per-version migration fixtures are **generated in code**. Extend the existing `MigrationFixtures` pattern (seed through a frozen schema's own `ModelContainer`, release it, reopen under `MigrationPlan`) to cover V4 and V5 alongside V1 to V3. Commit no binary `.sqlite` files. Known limit, recorded and accepted: a fixture is written by the current SwiftData, not by the one that created real old stores.
- **D-07:** **"Store newer than the app"** uses a **test-only `SchemaV99`** in `drinkpulseTests`: V5 plus one new stored property, higher version identifier. Write a store with it, then open it with the production `MigrationPlan` and the live schema. This measures research contradiction C4 (`backwardMigration` or `unknownDataStoreSchema`). `SchemaV99` must never reach the app target.
- **D-08:** "Every stored property intact" is enforced by **enumeration**. For each entity, the test gets `storedProperties` from `Schema` and requires: the fixture sets every property to a non-default value; every property has an explicit after-migration assertion. A stored property without coverage fails the test (coverage guard), so a field added in V6 cannot slip through. Value assertions stay explicit in `MigrationFixtureValues`.
- **D-09:** Failure-category fixtures come from **one builder keyed by a category enum**, for example `StoreFailureFixture.make(.truncated, in: tempDir)`. It covers the eight categories: garbage, empty, truncated, unreadable file (chmod 000), read-only directory, unknown model version, store newer than the app, and main file without `-wal`. It is self-cleaning: it restores permissions and removes the temp directory. It is used through parameterized Swift Testing (`@Test(arguments:)`). It is built to be reused by the Phase 14 classifier tests. The existing chmod fixture in `StoreBootstrapTests` (G3) moves onto it or is matched by it. The G3 behavior rewrite itself is Phase 14 (14-CONTEXT D-14).

**Error-shape characterization (FOUND-02)**
- **D-10:** Characterization tests **assert hard** on the measured shape for each category: the `SwiftDataError` case (matched with `~=`); the bridged domain and code; whether an underlying error is present. After an iOS update, a changed shape fails the test with a message like "error shape changed for <category>: review the Phase 14 classifier". They are tripwires, not record-only logs.
- **D-11:** The **tests are the source of truth**. A table in `12-ERROR-SHAPES.md` in the phase directory mirrors them for Phase 14 planners: category, fixture, thrown error, iOS version, simulator. The planner decides whether the table also goes into `docs/architecture.md` (persistence section).
- **D-12:** A category the simulator **cannot reproduce faithfully** is still pinned. Example: chmod 000 still opens because of the simulator process's permissions. The test pins what actually happens, for example "opens without error", and the table marks the entry `UNVERIFIED on device` with the reason. The locked-device state is out of scope. Phase 14 D-06 detects it with `isProtectedDataAvailable`, not by error shape.
- **D-13:** Characterization tests are **ordinary unit tests** in `drinkpulseTests/Domain/Persistence/`. They have no opt-in tag and run in every pass, so the tripwire is always active.

**C3 re-pin scope**
- **D-14:** These items are re-run as repository tests on the iOS 27.2 simulator: (1) the eight error shapes; (2) the host-only PITFALLS experiments the Phase 14 classifier and backup depend on: C4 (newer store and unknown version, through D-07 and a plan that does not know the store's version); the main file without `-wal`; whether a read-only `SQLite3` open sees WAL content and whether `PRAGMA quick_check` sees it, as needed by 14-CONTEXT D-02 (no `immutable=1`). Not re-run here: the `#Index` / `hashModifier` experiment, which stays the Phase 17 gate spike. Each re-pinned claim is listed in `12-ERROR-SHAPES.md` with its result on the simulator.

### Claude's Discretion
- Exact type and file names (fixture builder, fingerprint helper, `SQLite3` reader) and the split into files under 300 lines.
- Which `Schema` fields go into the structural fingerprint, provided D-02 is met and the researcher confirms stability.
- Whether the read-only `SQLite3` metadata reader lives in the test target now or in production code ready for Phase 14.
- How the "plan does not know this version" variant is built (for example a test-only plan that omits a version).

### Deferred Ideas (OUT OF SCOPE)
- Committed binary `.sqlite` fixtures from real older builds (rejected for now in D-06; revisit if a real-device migration diverges from the code-seeded fixtures).
- `#Index` / `hashModifier` hash re-pin on the simulator: Phase 17 spike.
- Reviewed todos not folded: `2026-11-13-export-dismiss-uitest-flaky.md`, `2026-11-13-history-edit-uitests-failing.md` (Phase 13), `2026-11-22-finish-plan-0044-scoped-gate-run.md` (belongs with Phase 13).
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| FOUND-01 | Test helpers build a store fixture for every failure category: garbage, empty, truncated, unreadable, read-only directory, unknown model version, store newer than the app, main-file-only copy without `-wal` | "Measured behaviour" tables give a tested recipe per category, including the three traps (empty file opens, container must stay alive for the no-`-wal` copy, read-only directory needs sidecars to decide the outcome). |
| FOUND-02 | Characterization tests on iOS 27.2 simulator record the real error thrown per fixture | Measured shapes for 7 of 8 categories (all `SwiftDataError`, domain `SwiftData.SwiftDataError`, code 1, empty `userInfo`); `SchemaV99` shape is the only one left to measure in-phase. |
| FOUND-03 | Golden-hash test for every frozen `SchemaVn` that tells an OS hash change from an amendment | Confirmed reachable and stable `Schema` fields, confirmed `Z_METADATA` keys, confirmed hashes are deterministic across processes; failure-message algorithm below. |
| FOUND-04 | Plan tests: unique, strictly increasing identifiers; a fixture from each shipped version migrates to latest with every stored property intact | `MigrationStage` is a pattern-matchable enum; `defaultValue` is reachable for the non-default guard; per-version property counts and the dropped/renamed/backfilled dispositions are listed. |
</phase_requirements>

## Summary

Phase 12 is test-only. The research answer is that every tool the phase needs is already reachable through public API on the iOS 27.2 simulator, and most of the "to be measured" questions were measured this session through Xcode MCP `RunCodeSnippet` on the iPhone 18 Pro iOS 27.2 simulator. Results: the public `Schema` API exposes everything the structural fingerprint needs; `Z_METADATA` is readable through `import SQLite3` while the container is alive and carries a per-entity hash map, a digest, a hash-algorithm version and the framework version; the per-version entity hashes are identical across two separate processes; and the thrown error is always a `SwiftDataError` with domain `SwiftData.SwiftDataError`, code 1, empty `userInfo` and no `NSUnderlyingErrorKey`.

Three measured results contradict or sharpen earlier research and change fixture design. (1) A main file copied after the container is released still holds all data (the `-wal` is checkpointed to 0 bytes), so the "main without `-wal`" fixture only loses data if the container is **kept alive** while the main file is copied; then it opens with 0 events and no error. (2) A read-only `SQLite3` connection cannot open a WAL-mode database that has no `-wal`/`-shm`: `prepare` returns rc 14, which is not evidence of corruption; with the sidecars present it sees WAL content and `quick_check` returns `ok`. (3) Stores written through the production path (unversioned `Schema([...])` plus the plan) always carry `NSStoreModelVersionIdentifiers = ["1.0.0"]`, so version identifiers cannot separate V1..V5 on real devices; only the hash map can. The golden store-hash table therefore doubles as the future "known schemas" allowlist for Phase 14.

**Primary recommendation:** Build, in the test target and in this order: (a) a tiny `SQLite3` metadata/probe reader, (b) the `StoreFailureFixture` builder plus a test-only `SchemaV99`, (c) characterization tests that hard-pin the measured shapes below, (d) a two-fingerprint golden test with the three-way failure message, (e) plan-structure tests and a V5 fixture with the D-08 coverage guard. Keep every SQLite probe read-only, keep every container alive with `withExtendedLifetime` where a live WAL is needed, and never assert on `String(describing: error)` (it contains private fields and absolute paths).

## Architectural Responsibility Map

This phase has no client/server tiers; the "tiers" are the layers of the app and the test target.

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Store-failure fixture builder | Test target (`drinkpulseTests/Domain/Persistence/`) | — | Test-only; reused by Phase 14 tests. No production code change (CONTEXT: Phase 12 adds no production behavior). |
| `SQLite3` metadata and probe reader | Test target now | Production `Domain/Persistence/` in Phase 14 | Recommended in the test target as one self-contained file so Phase 14 can move it by a file move (see Open Question 3). |
| Structural fingerprint (public `Schema` API) | Test target | — | Reads `Schema(versionedSchema:)` of production types; produces test oracles only. |
| Store fingerprint (`Z_METADATA`) | Test target | — | Needs a container created per schema version; test-only. |
| `SchemaV99` (newer-store fixture) | Test target only | — | D-07: must never reach the app target. |
| Plan-structure assertions | Test target | `Domain/Persistence/MigrationPlan.swift` (read only) | Assertions over `MigrationPlan.schemas` and `.stages`. |
| Golden table | Test target (Swift constant) | — | D-05. |

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| SwiftData (system, iOS 27.2 SDK) | iOS 27.2 | `Schema`, `ModelContainer`, `SchemaMigrationPlan`, `SwiftDataError` | Project stack; the only persistence layer. [VERIFIED: /Applications/Xcode.app .../SwiftData.swiftinterface, read this session] |
| Swift Testing (system) | Xcode 27.2 | `@Test(arguments:)`, `#expect`, `#require`, `Issue.record` | AGENTS.md: Swift Testing for new tests. [CITED: developer.apple.com/documentation/Testing/ParameterizedTesting, via Xcode MCP DocumentationSearch] |
| `SQLite3` (system module) | SDK | Read-only `Z_METADATA` read and `PRAGMA quick_check` | CONTEXT D-01. Compiles and runs in the iOS 27.2 simulator (RunCodeSnippet this session). No DocC page; behaviour is documented at sqlite.org and was measured here. |
| Foundation `PropertyListSerialization` | SDK | Decode the `Z_PLIST` blob | CONTEXT D-01. |

### Supporting
| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `FileManager` / `FileHandle` | SDK | Build, truncate, chmod, copy fixture files; read the 16-byte header | Fixture builder. |
| `os.Logger` | SDK | Not needed in tests | Do not log in tests; assertions only. |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `JSONEncoder` over `Schema` as the structural fingerprint | Hand-built canonical text | Rejected: encoded `attributes` come from a `Set`, so array order differs between processes even with `.sortedKeys`; value types are mangled (`SSSg`, `10drinkpulse10UnitSystemOSg`). Measured this session. |
| SHA-256 of the canonical text in the golden table | Full canonical text in the table | Recommended: full text. A hash cannot show which property moved; text gives a readable diff and a precise message. ~200 lines total, split per version over two files. |
| Reader in production now | Reader in test target now | See Open Question 3. |

**Installation:** none. No package is added; all modules are system frameworks.

## Package Legitimacy Audit

No external packages are installed by this phase (system frameworks only: SwiftData, Testing, SQLite3, Foundation). The legitimacy gate does not apply.

| Package | Registry | Age | Downloads | Source Repo | Verdict | Disposition |
|---------|----------|-----|-----------|-------------|---------|-------------|
| — | — | — | — | — | — | None installed |

**Packages removed due to SLOP:** none. **Packages flagged SUS:** none.

## Measured Behaviour (iOS 27.2 simulator, 2026-12-07)

All rows below were produced by Xcode MCP `RunCodeSnippet` in the context of `drinkpulse/Domain/Persistence/MigrationPlan.swift` on the active destination "iPhone 18 Pro, iOS 27.2" (a simulator in Xcode's preview device set; same OS as the xcodebuild simulator). Tag for every row: [VERIFIED: RunCodeSnippet probe, iPhone 18 Pro iOS 27.2 simulator, 2026-12-07]. The executor re-measures all of them in the real tests (that is the characterization); these are the values to expect.

### Error shapes when opening each fixture (production open: `Schema(versionedSchema: SchemaV5.self)` + `MigrationPlan`)

| # | Category | Recipe used | Result of `ModelContainer(...)` |
|---|----------|-------------|---------------------------------|
| 1 | garbage | 4096 bytes written as the store file | THROWS `SwiftDataError.loadIssueModelContainer` |
| 2 | empty | 0-byte file | **Opens, no error**, creates a fresh empty store (files afterwards: main 86016 B, `-wal` 0, `-shm` 32768 B), 0 events |
| 3 | truncated | valid 200-event store (106496 B) cut to 100 B, 4096 B, or 53248 B | THROWS `loadIssueModelContainer` for all three cuts |
| 4 | unreadable | `chmod 000` on the main file of a valid store | THROWS `loadIssueModelContainer`; `FileManager.isReadableFile` is `false` |
| 5a | read-only dir, no store | directory `0o555`, no store file | THROWS `loadIssueModelContainer` |
| 5b | read-only dir, store **with** `-wal` (0 B) and `-shm` | directory `0o555` after a normal seed and release | **Opens, no error**, all 5 events visible |
| 5c | read-only dir, store **without** sidecars | `-wal`/`-shm` removed, directory `0o555` | THROWS `loadIssueModelContainer` (private description shows `NSSQLiteErrorDomain=1544`, not reachable through public API) |
| 6a | unknown model version | V5 store, `Schema(versionedSchema: SchemaV4)`, test plan `[V1,V2,V3,V4]` with stages `[v1ToV2,v2ToV3,v3ToV4]` | THROWS `SwiftDataError.unknownDataStoreSchema` |
| 6b | store newer than schema, plan knows it | V5 store, `Schema(versionedSchema: SchemaV4)`, full `MigrationPlan` | THROWS `SwiftDataError.backwardMigration` |
| 7 | newer store, unknown to the plan (`SchemaV99`) | not measurable in a snippet (`@Model` cannot be declared there) | `[ASSUMED]` `unknownDataStoreSchema`, by analogy with 6a. Measure first, then pin. |
| 8a | main file only, container **released** before the copy | seed 200 events, release container, copy main file alone | **Opens, 200 events** (the `-wal` is 0 B after release, so the data is in the main file) |
| 8b | main file only, container **alive** during the copy | seed 200 events, keep container referenced, copy main alone | **Opens, 0 events, no error** (silent loss) |
| 8c | main + `-wal`, no `-shm`, container alive during the copy | as 8b but also copy `-wal` | Opens, 200 events; after open `-wal` is 0 B and `-shm` 32768 B |

Identity of every thrown error (cases 1, 3, 4, 5a, 5c, 6a, 6b): `type = SwiftDataError`, `(error as NSError).domain == "SwiftData.SwiftDataError"`, `.code == 1`, `userInfo.keys` empty, `userInfo[NSUnderlyingErrorKey] == nil`. `unknownDataStoreSchema` and `backwardMigration` also bridge to code 1. The SwiftData debug description additionally contains `_explanation` and `_underlyingCocoaError` with the absolute file path, but those are private fields: not asserted, never logged. Source of the API facts: `SwiftDataError` is a struct of static constants with `~=` available since iOS 18 (`SwiftData.swiftinterface` lines 471-505, read this session); `unknownDataStoreSchema` doc: "This error occurs when a `ModelContainer` attempts to load a data store whose schema does not match the current schema or any schema defined in the provided migration plan ... only thrown on processes linked on or after macOS 27 / iOS 27" [CITED: developer.apple.com/documentation/swiftdata/swiftdataerror/unknowndatastoreschema, via Xcode MCP DocumentationSearch].

### Read-only `SQLite3` probe behaviour (D-14, feeds 14-CONTEXT D-02)

Connection: `sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil)` then `prepare`/`step`.

| Situation | open rc | prepare rc | step / value |
|-----------|---------|-----------|--------------|
| Live container, `-wal` 90672 B, `-shm` present: `SELECT count(*) FROM ZCONSUMPTIONEVENT` | 0 | 0 | row, `200` (read-only open sees WAL content) |
| Same store: `PRAGMA quick_check` | 0 | 0 | row, `ok` |
| Files after the read-only reads | — | — | sizes unchanged (86016 / 90672 / 32768): the probe does not checkpoint or write |
| Main-only copy (no `-wal`, no `-shm`), any query | 0 | **14** (`SQLITE_CANTOPEN`) | — |
| Truncated (100 B, 4096 B, half) **with** `-shm` + empty `-wal` kept | 0 | **11** ("database disk image is malformed") for both `quick_check` and `SELECT ... FROM Z_METADATA` | — |
| Truncated, sidecars removed | 0 | **14** | — |
| Garbage (4096 bytes) | 0 | **26** ("file is not a database") | — |
| Empty (0 B) | 0 | `quick_check` rc 0, `ok`; `SELECT ... FROM Z_METADATA` rc 1 (no such table) | — |
| `chmod 000` | **14** | — | — |
| Damaged data page (0xFF over a page, sidecars kept) | 0 | 0 | row, text starting `*** in database main ***` (not `ok`); **SwiftData still opens and fetches all 200 events** |

Consequences for the plan: a store that cannot be opened read-only because sidecars are missing (rc 14) is "unknown", never "corrupt"; `quick_check` returning anything other than `ok` is the only signal for page damage that the open does not surface; an empty file is invisible to `quick_check` and needs a size check.

### `Z_METADATA` content and stability (D-02 store fingerprint)

`SELECT Z_VERSION, Z_UUID, Z_PLIST FROM Z_METADATA` returns one row (`Z_VERSION` = 1). `Z_PLIST` decodes with `PropertyListSerialization` to a dictionary with keys: `NSPersistenceFrameworkVersion`, `NSPersistenceMaximumFrameworkVersion` (both `1634` on this OS), `NSStoreModelVersionChecksumKey`, `NSStoreModelVersionHashes`, `NSStoreModelVersionHashesDigest`, `NSStoreModelVersionHashesVersion` (`3`), `NSStoreModelVersionIdentifiers`, `NSStoreType`, `_NSAutoVacuumLevel`. `NSStoreModelVersionHashes` is `[String: Data]` (32 bytes per entity). Readable while the container is alive.

Per-version store hashes from a container created with `Schema(versionedSchema: SchemaVn.self)` and no plan; digest prefixes were identical in two separate processes (`RunCodeSnippet` run twice), so the hashes are deterministic, not seeded per process:

| Version | `NSStoreModelVersionIdentifiers` | ConsumptionEvent hash prefix | DrinkTemplate | UserProfile | Digest prefix |
|---------|----------------------------------|------------------------------|---------------|-------------|---------------|
| V1 | `["1.0.0"]` | `52ccd167` | `149df4c3` | `da5990ea` | `Zq28yPJNlnBT` |
| V2 | `["2.0.0"]` | `039c2cdc` | `61107986` | `8a4c9ab0` | `jnDNw3sNbdmv` |
| V3 | `["3.0.0"]` | `65dc4d82` | `61107986` | `8a4c9ab0` | `J2+LzC5eQl8R` |
| V4 | `["4.0.0"]` | `59cdc2d3` | `61107986` | `8a4c9ab0` | `scni1021YgLp` |
| V5 | `["5.0.0"]` | `59cdc2d3` | `61107986` | `bd44d09e` | `3isGTFHlkNFB` |

Per-entity hashes repeat across versions (for example DrinkTemplate V2 to V5), so a version is identified by the **whole map** (or the digest), never by one entity. All five digests are distinct.

**Production-written stores carry `["1.0.0"]`.** A V4 store opened through `Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self])` plus `MigrationPlan` ends with `NSStoreModelVersionIdentifiers = ["1.0.0"]` and the V5 digest `3isGTFHlkNFB...`; a fresh store through the same path also reads `["1.0.0"]`; a fresh store through `Schema(versionedSchema: SchemaV5)` reads `["5.0.0"]` with the same digest. (`live schema version: 1.0.0`.) The golden test therefore builds its containers from `Schema(versionedSchema:)` (identifier `N.0.0`), and the `SchemaV99` fixture should also be written through an **unversioned** `Schema(SchemaV99.models)` so it looks like a store written by a newer production build.

### Public `Schema` API surface for the structural fingerprint (D-02)

Read from `SwiftData.swiftinterface` (lines 873-1260, this session) and exercised in a probe over all five schemas:

- `Schema.entities: [Schema.Entity]`, `Schema.version`, `Schema.encodingVersion` (`1.0.0` for every schema).
- `Entity`: `name`, `storedProperties: [any SchemaProperty]`, `indices: [[String]]` (iOS 18+), `uniquenessConstraints: [[String]]` (V1 `UserProfile` reports `[["id"]]`; V2 onward `[]`), `superentityName`, `subentities`.
- `SchemaProperty`: `name`, `originalName` (empty string `""` when unset; `"timestamp"` for `consumptionDate` from V3), `valueType`, `isOptional`, `isUnique`, `isTransient`.
- `Schema.Attribute`: `options: [Option]` (opaque struct; `String(describing:)` prints `unique`, otherwise `[]`), `hashModifier: String?`, `isTransformable`, `isCodable` (iOS 27), `defaultValue: Any?`. Enum-typed properties come back as `Schema.CompositeAttribute` (`composite == true`) with a nested `properties` list (one sub-attribute, optional `String`).
- `Schema.Relationship`: `destination`, `deleteRule`, `inverseName`, `isToOneRelationship`, `minimumModelCount`, `maximumModelCount`, `options`, `hashModifier`, `originalName`, `keypath`. Its `valueType` is **snapshot-qualified** (`Optional<drinkpulse.SchemaV4.DrinkTemplate>` in V4, `Optional<drinkpulse.DrinkTemplate>` in V5), so it must not be fingerprinted; use `destination` + `isToOneRelationship` instead.
- `Attribute.defaultValue` is **not** stable: `uuid` default is a fresh random `UUID` per process (`07F069F4-...` then `1C123CBF-...` in one run). Exclude it from the fingerprint. It is usable for the D-08 "non-default" guard (everything else prints `Optional(0)`, `Optional("")`, `Optional(drinkpulse.DrinkCategory.beer)`, `nil`, dates at epoch).
- Stored-property counts per version (entities sorted by name; relationships included): V1 = 13 + 9 + 10, V2 = 14 + 11 + 11, V3 = 15 + 11 + 11, V4 = 16 + 11 + 11, V5 = 16 + 11 + 10 (ConsumptionEvent + DrinkTemplate + UserProfile). V5 has 37 `Entity.property` keys.

In-repo values read this session (verbatim):
- `MigrationPlan.schemas` = `[SchemaV1.self, SchemaV2.self, SchemaV3.self, SchemaV4.self, SchemaV5.self]` and `stages` = `[v1ToV2, v2ToV3, v3ToV4, v4ToV5]` [VERIFIED: drinkpulse/Domain/Persistence/MigrationPlan.swift:10-16]. Stage kinds: `v1ToV2` and `v2ToV3` are `MigrationStage.custom(fromVersion:toVersion:willMigrate:didMigrate:)`; `v3ToV4` and `v4ToV5` are `MigrationStage.lightweight(fromVersion:toVersion:)` [VERIFIED: MigrationPlan.swift:20-65].
- Version identifiers: `SchemaV5.versionIdentifier` is `Schema.Version(5, 0, 0)`, `SchemaV4` is `Schema.Version(4, 0, 0)`, `SchemaV1` is `Schema.Version(1, 0, 0)` [VERIFIED: SchemaV5.swift:5-7, SchemaV4.swift:5-7, SchemaV1.swift:5-7]. `SchemaV5.models` = `[DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self]` (live classes) [VERIFIED: SchemaV5.swift:10-12].
- `MigrationStage` is `public enum MigrationStage : Sendable` with cases `lightweight(fromVersion:toVersion:)` and `custom(fromVersion:toVersion:willMigrate:didMigrate:)` [VERIFIED: SwiftData.swiftinterface:855-858]. Both from/to types are `any VersionedSchema.Type`, so a test can `switch` on a stage and compare `ObjectIdentifier`.
- The live `ConsumptionEvent` initializer needs `volumeMl`, `abv`, `category`, `icon` (no `init()`); the frozen snapshots V1-V4 are built with `init()` plus assignment (V4) or full initializers (V1) [VERIFIED: ConsumptionEvent.swift:36-49, MigrationFixtures+V4.swift:50-95].

## Architecture Patterns

### System Architecture Diagram

```
 StoreFailureFixture.with(category) { fixture in ... }          (builder, self-cleaning)
      |  seeds via Schema(versionedSchema:) ModelContainer, adjusts files
      v
 fixture.storeURL ──┬──> open path (production-like)
                    |      ModelContainer(for: live Schema, migrationPlan: MigrationPlan, ...)
                    |         |-- throws SwiftDataError ──> StoreErrorShapeTests  (FOUND-02, hard pin)
                    |         '-- opens ───────────────────> record "opens without error" (empty, 5b, 8)
                    |
                    '──> SQLite3 read-only probe (test-support reader)
                          |-- rc table (open/prepare/step) ──> StoreErrorShapeTests (D-14 re-pins)
                          '-- Z_METADATA plist ──────────────> StoreFingerprint (FOUND-03)

 Schema(versionedSchema: SchemaVn) ──> StructuralFingerprint (canonical sorted text)
                                          \
                                           >─> SchemaGoldenHashTests ──> pass | AMENDED | OS-hash-change message
                                          /
 container(SchemaVn) ──> Z_METADATA ──> StoreFingerprint (hashes + digest + HashesVersion)

 MigrationPlan.schemas / .stages ──> MigrationPlanTests (unique, increasing, stage chain, digest uniqueness)
 seedVn(url) (frozen container) ──> reopen under MigrationPlan ──> MigrationPropertyCoverageTests (FOUND-04, D-08 guard)
```

### Recommended Project Structure

Flat in the existing folder, matching the current layout (existing fixtures are not in a `Support/` subfolder):

```
drinkpulseTests/Domain/Persistence/
├── StoreMetadataReader.swift          # SQLite3 read-only: Z_METADATA plist + rc probe (nonisolated, ~100 lines)
├── StoreFailureFixture.swift          # enum StoreFailureCategory + StoreFailureFixture.with(_:) (~150 lines)
├── StoreFailureFixture+Seeding.swift  # live-WAL seeding, truncation, chmod, SchemaV99 write (split if >200)
├── SchemaV99+TestOnly.swift           # test-only VersionedSchema: V5 shape + one property, version 99.0.0
├── StoreErrorShapeTests.swift         # FOUND-02 characterization + D-14 probe re-pins
├── SchemaFingerprint.swift            # structural + store fingerprint builders (no assertions)
├── GoldenSchemaTable.swift            # Swift constants: canonical text + store hashes per version
├── SchemaGoldenHashTests.swift        # FOUND-03
├── MigrationPlanTests.swift           # FOUND-04: identifiers, stage chain, digest uniqueness
├── MigrationFixtures+V5.swift         # seedV5Store (non-default for every V5 property)
├── MigrationPropertyCoverage.swift    # D-08 registry: dispositions per version/entity/property
└── MigrationPropertyCoverageTests.swift
```

Phase directory deliverable: `.planning/phases/12-test-foundation-and-error-characterization/12-ERROR-SHAPES.md` (D-11).

### Pattern 1: Structural fingerprint (canonical text, public API only)

**What:** One line per fact, sorted, built from `Schema.entities`. Include exactly the D-02 fields. Use booleans (`isUnique`, `isTransformable`, `isCodable`) plus `options.count` instead of `String(describing:)` on the opaque `Option` struct, so an OS change in how `Option` prints cannot fake an "amendment". Use `String(describing:)` (module-free) for attribute `valueType`. Exclude `defaultValue` (random UUID), exclude relationship `valueType` (snapshot-qualified), exclude `hashValue`.

```swift
// Source: public SwiftData API (SwiftData.swiftinterface, read 2026-12-07); field choice per CONTEXT D-02.
enum SchemaFingerprint {
    static func structural(of schema: Schema) -> String {
        var lines: [String] = []
        for entity in schema.entities.sorted(by: { $0.name < $1.name }) {
            lines.append("entity \(entity.name) unique=\(entity.uniquenessConstraints.map { $0.sorted() }.sorted { $0.joined() < $1.joined() }) index=\(entity.indices.map { $0.sorted() }.sorted { $0.joined() < $1.joined() })")
            for property in entity.storedProperties.sorted(by: { $0.name < $1.name }) {
                if let a = property as? Schema.Attribute {
                    var line = "  A \(a.name) type=\(String(describing: a.valueType)) opt=\(a.isOptional) orig=\(a.originalName) hm=\(a.hashModifier ?? "-") unique=\(a.isUnique) transf=\(a.isTransformable) codable=\(a.isCodable) opts=\(a.options.count)"
                    if let c = a as? Schema.CompositeAttribute {
                        line += " composite=[" + c.properties.sorted { $0.name < $1.name }
                            .map { "\($0.name):\(String(describing: $0.valueType)):\($0.isOptional)" }.joined(separator: ",") + "]"
                    }
                    lines.append(line)
                } else if let r = property as? Schema.Relationship {
                    lines.append("  R \(r.name) dest=\(r.destination) delete=\(r.deleteRule.rawValue) inv=\(r.inverseName ?? "-") toOne=\(r.isToOneRelationship) min=\(r.minimumModelCount.map(String.init) ?? "-") max=\(r.maximumModelCount.map(String.init) ?? "-") orig=\(r.originalName) hm=\(r.hashModifier ?? "-")")
                }
            }
        }
        return lines.joined(separator: "\n")
    }
}
```

The executor must run it once and confirm the output is byte-identical in two separate test runs before freezing the table (the `String(describing:)` of `Optional<UnitSystem>` was not measured; `String(reflecting:)` was and gives `Swift.Optional<drinkpulse.UnitSystem>`; either is acceptable if pinned consistently, `describing` is preferred because it survives a module rename).

### Pattern 2: Store fingerprint from `Z_METADATA`

```swift
// Source: SQLite3 C API (sqlite.org), measured on iOS 27.2 simulator 2026-12-07.
import SQLite3
enum StoreMetadataReader {
    struct Metadata: Equatable {
        var identifiers: [String]
        var entityHashes: [String: String]   // entity name -> lowercase hex
        var digest: String
        var hashesVersion: Int
        var frameworkVersion: Int
    }
    enum ReadError: Error, Equatable { case open(Int32), prepare(Int32), noRow, badPlist }

    static func read(at url: URL) throws -> Metadata {
        var db: OpaquePointer?
        let o = sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil)
        defer { sqlite3_close(db) }
        guard o == SQLITE_OK else { throw ReadError.open(o) }
        var stmt: OpaquePointer?
        let p = sqlite3_prepare_v2(db, "SELECT Z_PLIST FROM Z_METADATA", -1, &stmt, nil)
        defer { sqlite3_finalize(stmt) }
        guard p == SQLITE_OK else { throw ReadError.prepare(p) }
        guard sqlite3_step(stmt) == SQLITE_ROW, let blob = sqlite3_column_blob(stmt, 0) else { throw ReadError.noRow }
        let data = Data(bytes: blob, count: Int(sqlite3_column_bytes(stmt, 0)))
        guard let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
              let hashes = plist["NSStoreModelVersionHashes"] as? [String: Data],
              let ids = plist["NSStoreModelVersionIdentifiers"] as? [String],
              let digest = plist["NSStoreModelVersionHashesDigest"] as? String else { throw ReadError.badPlist }
        return Metadata(
            identifiers: ids,
            entityHashes: hashes.mapValues { $0.map { String(format: "%02x", $0) }.joined() },
            digest: digest,
            hashesVersion: plist["NSStoreModelVersionHashesVersion"] as? Int ?? -1,
            frameworkVersion: plist["NSPersistenceFrameworkVersion"] as? Int ?? -1)
    }
}
```

Use `sqlite3_errmsg` text only inside failure messages, never in the golden table. A second function runs `PRAGMA quick_check` and returns `(openRC, prepareRC, stepRC, firstText)` for the D-14 re-pins; for a `quick_check` that returns a multi-line report, compare only `== "ok"` versus not.

### Pattern 3: Three-way golden failure message (D-03, D-05)

Evaluate per `MigrationPlan.schemas` element, keyed by `versionIdentifier.description`:

1. No golden row for the version: fail with "no golden entry for SchemaVn; add this entry" plus the printed fresh entry (this is how Phase 17 adds V6 without touching existing rows).
2. Structural text differs from the row: fail with the **AMENDED** message (D-03 first text). Print a line diff (set difference of lines) so the moved property is visible. Never suggest regenerating.
3. Structural text equal, but entity hashes or digest differ: fail with the **OS/SwiftData hash change** message (D-03 second text) and append `hashesVersion` and `frameworkVersion` now versus golden; if `hashesVersion` differs, say "hash algorithm version changed: OS/SwiftData update, expected". Also say "if `git diff` shows any change under `drinkpulse/Domain/`, treat it as an amendment, not an OS change", because the structural fingerprint cannot see every possible model change (for example a new relationship option) and would then misattribute it. Print the fresh entry ready to paste.
4. Both equal: pass.

Use `#expect(cond, "<message>")` (or `Issue.record`) so the message appears in the Xcode failure. Keep the owner-accepted message shape from CONTEXT `<specifics>`.

### Pattern 4: Failure fixture builder with guaranteed cleanup

Closure-based, because a struct has no `deinit` and permissions must be restored before the directory can be removed:

```swift
// Shape only. Categories per D-09; recipes from the Measured Behaviour tables.
enum StoreFailureCategory: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case garbage, empty, truncated, unreadable, readOnlyDirectory,
         unknownModelVersion, storeNewerThanApp, mainWithoutWal
    var testDescription: String { rawValue }
}

@MainActor
enum StoreFailureFixture {
    struct Fixture { let directory: URL; let storeURL: URL; let category: StoreFailureCategory }

    static func with<T>(_ category: StoreFailureCategory, _ body: (Fixture) throws -> T) throws -> T {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("store-failure-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { restorePermissionsThenRemove(dir) }   // chmod 0o755 dir and 0o644 files first
        let fixture = try make(category, in: dir)
        return try body(fixture)
    }
}
```

Recipes that must hold:
- `garbage`: write a deterministic 4096-byte pattern (not `random`), for reproducible runs.
- `empty`: `FileManager.createFile(atPath:contents: Data())`. Note: this category does **not** throw; pin "opens, creates fresh store, 0 events".
- `truncated`: seed 200 events through a `Schema(versionedSchema: SchemaV5)` container, release it, then cut the main file. Keep `-shm` and an empty `-wal` in place for the variant that reaches rc 11 (sidecars removed gives rc 14 instead). Pin all three cut points or at least 100 B (header cut) and half.
- `unreadable`: `setAttributes([.posixPermissions: 0o000])` on the main file of a valid store; restore in cleanup. Reproduces faithfully on the simulator because the simulator process is not root (measured). Locked-device behaviour is a different mechanism: mark `UNVERIFIED on device` (D-12).
- `readOnlyDirectory`: pin 5a (no store) and 5c (store without sidecars) as throwing, and 5b (sidecars present) as "opens". Restore `0o755` before removing.
- `unknownModelVersion`: V5 store opened with a test-only plan `[V1..V4]` (6a). A test-only `PlanV1toV4` type in the test target is enough (works as a nested/top-level type; verified compiling in a snippet). Optional extra: an amended-shape store (same identifier, different hash) via a second test-only schema; its error is expected identical to 6a, which is precisely the point of 14-CONTEXT D-03.
- `storeNewerThanApp`: `SchemaV99` store written through an unversioned `Schema(SchemaV99.models)`, then opened with the production `MigrationPlan` and the live schema (D-07). Measure first; `[ASSUMED]` result is `unknownDataStoreSchema`.
- `mainWithoutWal`: seed 200 events and keep the container alive with `withExtendedLifetime(container) { copy main file only }`. Swift may release the container after its last use, which would checkpoint the WAL and make the copy complete (case 8a): the lifetime extension is mandatory.

### Pattern 5: Per-property coverage guard (D-08)

A registry `[versionIdentifier: [entityName: [propertyName: Disposition]]]` where `Disposition` is one of `.preserved`, `.renamed(from:)`, `.backfilled`, `.dropped`. The coverage test asserts, for every shipped `SchemaVn`, that the registry's key set equals `Set(entity.storedProperties.map(\.name))` per entity (both directions, so a V6 property fails until registered, and a registry entry for a removed property also fails). The migration tests then execute the registered assertion per property. The non-default check: for each attribute property in the seeded record, `String(describing: seededValue) != String(describing: attribute.defaultValue)`; relationships assert linkage; explicit allow-list: `UserProfile.id` (private(set), always `"singleton"`, equals its default by design) and the `uuid` properties (their default is random and never equal). Optional properties must be seeded non-nil on at least one record (the existing V1-V4 fixtures use two events, one with every optional set, one with none; keep that, and require the union to be non-default).

Known dispositions from the five schemas (read from the probe): V1 `ConsumptionEvent.name` is dropped at V2; V1 `UserProfile.id` loses `@Attribute(.unique)` at V2; `ConsumptionEvent.timestamp` becomes `consumptionDate` (rename, `originalName: "timestamp"`, V3 onward); `creationDate` backfilled V2 to V3; `healthKitUUID` added V4; `UserProfile.dateOfBirth` dropped at V5; `uuid`/`modifiedDate` backfilled V1 to V2.

### Anti-Patterns to Avoid
- **Asserting on `String(describing: error)` or `localizedDescription`:** contains private fields and the absolute temp path; unstable across OS updates and a (test-only) path leak. Assert `~=`, `domain`, `code`, `userInfo.isEmpty`, no underlying error.
- **Copying the main file after releasing the container and calling it "main without `-wal`":** the data is already in the main file (case 8a); the fixture then proves nothing.
- **Treating `sqlite3_prepare` rc 14 on a store without sidecars as corruption:** it is the read-only/WAL limitation (also rc 14 for `chmod 000` at open). Only rc 11 and rc 26 (and a non-`ok` `quick_check`) are corruption evidence.
- **Fingerprinting `defaultValue`, relationship `valueType`, or `hashValue`:** random per process or snapshot-qualified (measured).
- **Using the JSON-encoded `Schema` as the fingerprint:** attribute order is `Set`-driven and changes between processes; mangled type names.
- **Pinning version identity by `NSStoreModelVersionIdentifiers`:** production-written stores always read `1.0.0`.
- **Defining `SchemaV99` anywhere under `drinkpulse/`:** D-07; keep it in `drinkpulseTests`.
- **Editing any frozen `SchemaVn` or the live models in this phase:** forbidden by AGENTS.md; the phase must leave `drinkpulse/` untouched (the only legitimate production-adjacent change is none).

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Reading store hashes | Parsing the SQLite file format by hand | `sqlite3_open_v2(... SQLITE_OPEN_READONLY ...)` + `PropertyListSerialization` | Rc codes are the corruption signal; the format is not documented. |
| Enumerating model properties | `Mirror` over `@Model` classes | `Schema(versionedSchema:).entities[].storedProperties` | Mirror misses SwiftData-synthesized backing storage and relationships; `Schema` is the source SwiftData itself uses. |
| Matching which `SwiftDataError` was thrown | Switching on `NSError.code` (always 1) or on strings | `SwiftDataError.x ~= error` (iOS 18+) | Codes are constant; strings leak paths. |
| Test-case parameterization | Loops inside one `@Test` | `@Test(arguments: StoreFailureCategory.allCases)` | Per-case reporting and per-case reruns. Arguments must be `Sendable`; a `String`-raw enum also supports "run selected test cases". [CITED: developer.apple.com/documentation/Testing/ParameterizedTesting] |
| Temp-dir lifecycle with permission changes | Ad-hoc `defer` per test | One closure-based `StoreFailureFixture.with` | A leaked `0o000` file or `0o555` directory breaks later cleanup of the temp folder. |
| Digest of a whole schema | Custom hashing of the structural text | `NSStoreModelVersionHashesDigest` from `Z_METADATA` | Already computed by the framework and deterministic across processes. |

**Key insight:** every discriminating fact the Phase 14 classifier needs (sidecar presence, rc codes, hash map, identifier stamping) is observable only by opening real files on the simulator; nothing here should be mocked or faked. Do not fake `SwiftDataError`; feed crafted files through the real `ModelContainer`.

## Runtime State Inventory

Not a rename/refactor/migration phase. Omitted per the template. (The phase reads and writes only temp stores created by the tests; nothing persists in the app container, UserDefaults, or `RecoveredStores/`.)

## Common Pitfalls

### Pitfall 1: Container released too early (or too late) in the WAL fixture
**What goes wrong:** the `-wal` is checkpointed to 0 bytes when the container deinitializes; a "main without `-wal`" fixture built after release holds every event and opens fine.
**Why it happens:** ARC releases a local after its last use; SwiftData checkpoints on last-connection close.
**How to avoid:** `withExtendedLifetime(container) { ... copy ... }`; assert in the fixture builder that the `-wal` is non-empty before copying (`#require` on size > 0), so the fixture cannot silently degrade.
**Warning signs:** the "main without `-wal`" test reports 200 events instead of 0.

### Pitfall 2: Read-only SQLite probe rc 14 mistaken for a verdict
**What goes wrong:** a probe on a copied main file (or on a truncated file whose sidecars were removed) returns rc 14 at prepare, which looks like "cannot open" but says nothing about health.
**How to avoid:** the fixture builder keeps `-shm` and an empty `-wal` for the truncated variant that must reach rc 11; the characterization pins both variants and labels rc 14 "unknown".
**Warning signs:** `quick_check` never returns rc 11 for truncated files.

### Pitfall 3: Empty file and damaged page both "succeed"
**What goes wrong:** a test that only expects throws fails on `empty` (fresh store, no error) and a damaged-page fixture opens and fetches everything.
**How to avoid:** categories are pinned by *measured outcome*, including "opens". The damaged-page result is an extra row in `12-ERROR-SHAPES.md` (open success is not a health proof); do not add it as a ninth required category.

### Pitfall 4: Golden table pins a snapshot, not the shipped binary
**What goes wrong:** V1-V4 hashes are computed from the frozen snapshot classes as they exist today. If a snapshot ever drifted from what shipped (the owner's incident class), the golden table records the drifted hash and stays green. (PITFALLS A3-1-d.)
**How to avoid:** accept and document it (D-06 already accepts a similar limit); the table protects against *future* edits. Optional cross-check in Open Question 1.

### Pitfall 5: V5 is pinned against live classes
**What goes wrong:** the structural row for V5 is generated from the live `DrinkTemplate`/`ConsumptionEvent`/`UserProfile`; ordinary edits to those classes now fail the golden test (intended, D-04). When Phase 17 freezes V5 as a nested snapshot, the V5 rows must stay byte-identical; if they do not, the freeze is wrong.
**How to avoid:** keep relationship `valueType` out of the fingerprint (it is the only place where live versus nested names differ); write the V5 failure message per D-04 ("freeze V5 as a nested snapshot and add V6 plus a stage").

### Pitfall 6: Seeding V5 with live classes will not survive Phase 17
**What goes wrong:** `seedV5Store` written against the live `ConsumptionEvent(...)` initializer breaks when V5 becomes `SchemaV5.ConsumptionEvent` (V4 style `init()` + assignment).
**How to avoid:** write `seedV5Store` in the V4 style (`SchemaV5.X()` is not available today, so use the live types through a small adapter and leave a one-line comment naming the Phase 17 retarget) or keep the seeding behind one function the V6 plan will replace. Flag the retarget in the plan so Phase 17 does not discover it late.

### Pitfall 7: Parallel Swift Testing and shared temp state
**What goes wrong:** test cases of one parameterized test run in parallel; a shared directory or `chmod` on a shared path races.
**How to avoid:** every case gets its own UUID directory (the builder does this). `@MainActor` struct suites are already the project pattern; keep SwiftData work on the main actor.

### Pitfall 8: Doc/message drift
**What goes wrong:** the `12-ERROR-SHAPES.md` table diverges from the tests after an OS bump.
**How to avoid:** tests are the source of truth (D-11); the table header states the OS/simulator and date; a hard-pin failure message tells the developer to update both.

## Code Examples

### Hard-pin assertion for one category (shape of D-10)

```swift
// SwiftDataError ~= is public since iOS 18 (SwiftData.swiftinterface:502-504).
private func expectShape(_ error: Error, is expected: SwiftDataError, for category: StoreFailureCategory,
                         sourceLocation: SourceLocation = #_sourceLocation) {
    let ns = error as NSError
    let hint = "error shape changed for \(category): review the Phase 14 classifier"
    #expect(expected ~= error, Comment(rawValue: hint), sourceLocation: sourceLocation)
    #expect(ns.domain == "SwiftData.SwiftDataError", Comment(rawValue: hint), sourceLocation: sourceLocation)
    #expect(ns.code == 1, Comment(rawValue: hint), sourceLocation: sourceLocation)
    #expect(ns.userInfo.isEmpty, Comment(rawValue: hint), sourceLocation: sourceLocation)
    #expect(ns.userInfo[NSUnderlyingErrorKey] == nil, Comment(rawValue: hint), sourceLocation: sourceLocation)
}
```

Also assert that no *other* known `SwiftDataError` case matches (helper loops over `[.loadIssueModelContainer, .unknownDataStoreSchema, .backwardMigration, .unknownSchema]`), so a drift to a different case fails even if `~=` for the expected one were loosened.

### Parameterized test over the categories (D-09)

```swift
@MainActor
struct StoreErrorShapeTests {
    @Test(arguments: StoreFailureCategory.allCases)
    func openingFixture_producesPinnedOutcome(category: StoreFailureCategory) throws {
        try StoreFailureFixture.with(category) { fixture in
            let outcome = StoreFailureFixture.open(fixture)    // returns .opened(eventCount:) or .threw(Error)
            // switch on category; hard-pin per the Measured Behaviour table
        }
    }
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Every open failure throws `loadIssueModelContainer` | `unknownDataStoreSchema` (iOS 27+) for a store whose schema is in neither the current schema nor the plan; `backwardMigration` when the plan knows a version newer than the requested schema | iOS 27.0 | Both measured on iOS 27.2; neither carries a code or underlying error. |
| `NSStoreModelVersionIdentifiers` identifies the schema version | Identifier is the `Schema.version` of whatever schema opened the store; production opens with an unversioned schema, so it is always `1.0.0` | n/a (app design) | Use the hash map, not identifiers, as the schema identity. |
| Host (macOS) experiments as evidence | Simulator characterization as repository tests | This phase | Resolves C3 for the items re-pinned here. |

**Deprecated/outdated:** none relevant. Per AGENTS.md, no API is judged replaceable merely for being old; none is replaced by this phase.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Opening a `SchemaV99` store (V5 plus one property, written through an unversioned schema) with the production plan throws `unknownDataStoreSchema` | Measured Behaviour row 7 | Low: the test measures it before pinning; Phase 14 would only change a branch. If it is `backwardMigration` instead, C4's discriminator is not "plan knows the version". |
| A2 | `String(describing: valueType)` yields module-free stable names such as `Optional<UnitSystem>` | Pattern 1 | Low: executor prints and confirms before freezing; `String(reflecting:)` (measured) is the fallback. |
| A3 | The three-file set behaviour on a real device filesystem equals the simulator's (sidecar need for read-only open, checkpoint on close) | Read-only probe table | Medium for Phase 14 only; Phase 12 labels entries `UNVERIFIED on device` where relevant (D-12). |
| A4 | A new `Schema` property/option introduced by a future OS could change the structural text without a model change | Pitfalls / Pattern 3 | Low: message directs the developer to `git diff`. |
| A5 | `chmod 000` reproduces on the xcodebuild simulator exactly as in the preview-set simulator used for the probes (non-root process) | Fixture recipe `unreadable` | Low: the existing G3 test already relies on it. |

## Open Questions (RESOLVED)

1. **Cross-check the golden hashes against a real shipped store?**
   - What we know: the table pins hashes produced by today's snapshot classes and today's SwiftData. The owner has real stores on the physical device and a real `RecoveredStores/` snapshot (ROADMAP Phase 15 D15).
   - What's unclear: whether the V5 digest `3isGTFHlkNFB...` equals the digest in the owner's real V5 store.
   - Recommendation: not a Phase 12 blocker (simulator-only rule). Add a note in `12-ERROR-SHAPES.md` and offer the owner a one-time read-only `Z_METADATA` comparison during Phase 15 device acceptance.
   - RESOLVED: deferred to Phase 15 device acceptance. Phase 12 does not compare against the owner's real V5 store (simulator-only rule); it records the open comparison as a note in `12-ERROR-SHAPES.md` (implemented in 12-03 Task 3), and the read-only `Z_METADATA` comparison is offered to the owner during Phase 15 device acceptance.

2. **Should the golden table also record `NSStoreModelVersionHashesVersion` and framework version?**
   - Recommendation: yes, as metadata used only to word the failure message (`hashesVersion` 3, framework 1634 today), not as an assertion on their own.
   - RESOLVED: adopted. `GoldenSchemaRow` stores `hashesVersion` and `frameworkVersion`, used only in the store-hash-changed message, never asserted alone (implemented in 12-04 Tasks 1-2).

3. **Where does the SQLite reader live?**
   - What we know: Phase 12 "adds no production behavior"; Phase 14 D-01 wants the same code path in production.
   - Recommendation: test target now, one self-contained file (`StoreMetadataReader.swift`), so Phase 14 moves it into `Domain/Persistence/` as a file move and brings it under the 100% Domain coverage rule then. Putting it in production now would add unused Domain code that must already reach 100% coverage.
   - RESOLVED: adopted. `StoreMetadataReader.swift` is one self-contained file in the test target under `drinkpulseTests/Domain/Persistence/` (implemented in 12-01 Task 1); Phase 14 moves it into production.

4. **Include a "damaged page" row?**
   - Recommendation: record it as an extra measured finding in `12-ERROR-SHAPES.md` (open succeeds, `quick_check` fails) without making it a ninth required category.
   - RESOLVED: adopted. The damaged-page probe is a test in `StoreProbeCharacterizationTests` and an extra-finding row in `12-ERROR-SHAPES.md`, not a ninth `StoreFailureCategory` (implemented in 12-03 Task 3).

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Xcode + MCP bridge | builds, tests, snippets | ✓ | Xcode 27.2 (`xcode-select` `/Applications/Xcode.app/Contents/Developer`) | `xcodebuild` (worktrees only) |
| iPhone 18 Pro simulator, iOS 27.2 | characterization, all tests | ✓ | active run destination "iPhone 18 Pro", OS 27.2; `simctl` lists it (Shutdown) | — |
| `SQLite3` system module | reader, probes | ✓ | compiled and ran in the simulator (RunCodeSnippet) | — |
| Swift Testing | all new tests | ✓ | in the project already (1309 enabled tests listed) | — |
| Physical iPhone | — | not used | — | Owner rule: simulator only |

**Missing dependencies:** none. Workspace identifier at research time: `windowtab-gyGYL4TLt7` (ends with `drinkpulse.xcodeproj`); resolve again with `XcodeListWorkspaces` at execution time, do not hard-code.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | Swift Testing (new tests, `@MainActor` structs); legacy XCTest left as is |
| Config file | none; target `drinkpulseTests` is a `PBXFileSystemSynchronizedRootGroup` (new files auto-included, no pbxproj edit) |
| Quick run command | MCP `RunSomeTests` with `{targetName: "drinkpulseTests", testIdentifier: "<Suite>"}` (see below) |
| Full suite command | **Never started by an agent.** Propose to the owner at task end (AGENTS.md); phase recommendation: yes at phase close (3+ test classes affected, shared Domain tests). |

MCP is the default (main checkout, not a worktree). Before the first run, confirm the active destination is the iPhone 18 Pro iOS 27.2 simulator (`XcodeListRunDestinations`), and verify the result via the xcresult. CLI equivalent (worktree only), with `LOCAL_IOS_27_UDID` resolved per AGENTS.md:

```bash
xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug \
  -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" \
  -only-testing:drinkpulseTests/StoreErrorShapeTests \
  -only-testing:drinkpulseTests/SchemaGoldenHashTests \
  -only-testing:drinkpulseTests/MigrationPlanTests \
  -only-testing:drinkpulseTests/MigrationPropertyCoverageTests
```

### Phase Requirements → Test Map
| Req ID | Behavior | Test Type | Automated Command (suite names proposed) | File Exists? |
|--------|----------|-----------|------------------------------------------|-------------|
| FOUND-01 | Builder produces each of 8 categories; each category's postcondition holds (for example `mainWithoutWal` has a non-empty source `-wal` and a main-only copy; `unreadable` is not readable; cleanup restores permissions and removes the directory) | unit | `-only-testing:drinkpulseTests/StoreFailureFixtureTests` | ❌ Wave 0 |
| FOUND-01 | Each category is consumed by at least one test (parameterized over `allCases`, so adding a case without coverage fails) | unit | `-only-testing:drinkpulseTests/StoreErrorShapeTests` | ❌ Wave 0 |
| FOUND-02 | Each category's open outcome pinned: `SwiftDataError` case via `~=`, domain `SwiftData.SwiftDataError`, code 1, empty `userInfo`, no underlying error; "opens" outcomes pinned for empty, 5b, 8 | unit | `-only-testing:drinkpulseTests/StoreErrorShapeTests` | ❌ Wave 0 |
| FOUND-02 / D-14 | Read-only SQLite probe rc table (live WAL visible, `quick_check` ok, rc 14 without sidecars, rc 11 truncated with sidecars, rc 26 garbage, open rc 14 unreadable) | unit | `-only-testing:drinkpulseTests/StoreErrorShapeTests` (or `StoreMetadataReaderTests`) | ❌ Wave 0 |
| FOUND-03 | Structural + store fingerprint equals the golden row for V1..V5; mutating a row in-test (inject an altered golden) yields the AMENDED message; altering only a store hash yields the OS-change message; a missing row yields the "add entry" message | unit | `-only-testing:drinkpulseTests/SchemaGoldenHashTests` | ❌ Wave 0 |
| FOUND-04 | `MigrationPlan.schemas` identifiers unique and strictly increasing; `stages.count == schemas.count - 1`; stage `i` goes from `schemas[i]` to `schemas[i+1]`; last schema's models equal the live types; no two schemas share a store-hash digest (guards the "duplicate version checksums" crash vector for a V6 without `hashModifier`) | unit | `-only-testing:drinkpulseTests/MigrationPlanTests` | ❌ Wave 0 |
| FOUND-04 | Per-version fixture (V1..V5) migrates to latest with `didRecover == false`; registry covers every stored property of every version (both directions); seeded values non-default; every property assertion executes | unit | `-only-testing:drinkpulseTests/MigrationPropertyCoverageTests` plus existing `MigrationChainV1Tests`, `MigrationChainV2V3Tests`, `MigrationV4ToV5Tests` | ❌ Wave 0 (new) + ✅ existing |
| Regression | existing G3 test still passes with its setup moved onto the builder | unit | `-only-testing:drinkpulseTests/StoreBootstrapTests` | ✅ |

Negative tests for the golden message (FOUND-03 success criterion 3) must not edit a real schema: inject a modified copy of a golden row (a pure function `evaluate(golden:fresh:) -> Verdict`) and assert the verdict and the message text. That makes "amending a frozen SchemaVn fails the test" provable without amending anything.

UI test requirement: not applicable. The phase adds no user-facing behavior (AGENTS.md UI-test rule applies to user-facing features); state this explicitly in the plan.

### Sampling Rate
- **Per task commit:** the single new suite touched (for example `-only-testing:drinkpulseTests/SchemaGoldenHashTests`).
- **Per wave merge:** all Persistence suites: `StoreFailureFixtureTests`, `StoreErrorShapeTests`, `SchemaGoldenHashTests`, `MigrationPlanTests`, `MigrationPropertyCoverageTests`, `MigrationTests`, `MigrationChainV1Tests`, `MigrationChainV2V3Tests`, `MigrationV4ToV5Tests`, `MigrationSweepTests`, `StoreBootstrapTests`.
- **Phase gate:** the scoped Persistence set green, plus the end-of-task checklist items (zero-warning build, file-size find command, living docs audit). Propose (do not start) the full suite and record the owner's decision in `execution.md`/SUMMARY.

### Wave 0 Gaps
- [ ] `StoreMetadataReader.swift`, `StoreFailureFixture.swift` (+ seeding extension), `SchemaV99+TestOnly.swift` — shared infrastructure for FOUND-01/02/03
- [ ] `StoreErrorShapeTests.swift`, `StoreFailureFixtureTests.swift` — FOUND-01/02
- [ ] `SchemaFingerprint.swift`, `GoldenSchemaTable.swift`, `SchemaGoldenHashTests.swift` — FOUND-03 (golden values generated by a first run, then pasted)
- [ ] `MigrationPlanTests.swift`, `MigrationFixtures+V5.swift`, `MigrationPropertyCoverage.swift`, `MigrationPropertyCoverageTests.swift` — FOUND-04
- [ ] `12-ERROR-SHAPES.md` written from the pinned results (D-11)
- Framework install: none.

## Security Domain

`security_enforcement` is enabled (absent from config means on; the config sets `security_asvs_level: 1`).

### Applicable ASVS Categories
| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | — (no accounts) |
| V3 Session Management | no | — |
| V4 Access Control | no | — |
| V5 Input Validation | limited | The reader treats store files as untrusted input: every `sqlite3_*` rc is checked, the plist cast is guarded (`as?`), no force unwraps. |
| V6 Cryptography | no | — (no crypto; digests are the framework's, only compared) |
| V8 Data Protection | yes | Fixtures use synthetic values only; temp directories removed in cleanup; no `print`/`Logger` of paths or error descriptions; never weaken file protection; no `.sqlite` binary committed (D-06). |

### Known Threat Patterns for this phase
| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Test fixtures leak a real user store | Information disclosure | Fixtures are built from synthetic code only; the reader opens only paths the test created; never point it at the app container. |
| Leaked temp artifacts keep health-like data | Information disclosure | `defer`-based cleanup that restores permissions first, then removes the directory. |
| Path disclosure through error descriptions in test output or `12-ERROR-SHAPES.md` | Information disclosure | Record only case name, domain, code, `userInfo` emptiness; never `String(describing: error)` or `localizedDescription`. |
| SQLite probe mutating the file under test | Tampering | `SQLITE_OPEN_READONLY` only (measured: sizes unchanged); never `immutable=1` (ignores WAL, 14-CONTEXT D-02). |

## Project Constraints (from CLAUDE.md / AGENTS.md)

- Apple documentation first via Xcode MCP `DocumentationSearch`; cited here: `Schema`/`Entity`/`Attribute`/`Relationship`/`Index` symbol pages (`/documentation/SwiftData/Schema/...`), `SwiftDataError` pages including `unknownDataStoreSchema`, `SchemaMigrationPlan`/`MigrationStage`/`ModelContainer.init(for:migrationPlan:configurations:)`, and Swift Testing `ParameterizedTesting`. The SDK `SwiftData.swiftinterface` was read directly for exact signatures. SQLite3 has no DocC page; behaviour is measured.
- Xcode MCP for builds, tests, snippets; always pass `workspaceIdentifier` from `XcodeListWorkspaces`. CLI only in a worktree.
- Simulator only (iPhone 18 Pro, iOS 27.x); never the physical iPhone. Never start `RunAllTests`; propose it and let the owner decide.
- SwiftData persistence only; no Core Data (also in tests, D-01); no network; no third-party SDKs; no analytics.
- Never edit a shipped/committed `VersionedSchema` in place; this phase does not touch `drinkpulse/` at all.
- Swift 6 strict concurrency; fix warnings (zero-warning build); no force unwraps in production code (tests may use `try!` but prefer `try #require`).
- Swift Testing for new tests; tests mirror the source tree (`drinkpulseTests/Domain/Persistence/`); name tests by behaviour; one assertion concept per test.
- 300-line file ceiling; split `GoldenSchemaTable.swift` per version range if needed.
- All documentation and comments in English.
- No `print` in production code; tests may use it sparingly (prefer none).
- End-of-task checklist applies at phase close (living docs: `docs/architecture.md` persistence section gets the test-foundation note and, if the planner chooses, the error-shape table; `docs/DEVLOG.md`, `.planning/ROADMAP.md`, `.claude/context/current-focus.md`, `.claude/context/open-questions.md`).
- Commit messages: reference the plan, no AI attribution in commit text beyond what the harness appends; never push without explicit per-push permission.

## Sources

### Primary (HIGH confidence)
- iOS 27.2 SDK `SwiftData.swiftinterface` (`arm64-apple-ios-simulator`), read this session: `SwiftDataError` (471-505), `MigrationStage`, `VersionedSchema`, `SchemaMigrationPlan` (855-870), `Schema`/`Entity`/`Attribute`/`CompositeAttribute`/`Relationship`/`Index` (873-1260).
- Xcode MCP `RunCodeSnippet` probes on the iPhone 18 Pro iOS 27.2 simulator, 2026-12-07 (five runs: schema API dump, `Z_METADATA` reads, error shapes for all categories, WAL/`quick_check`/live-container behaviour, truncated and damaged variants with sidecars, digest stability, identifier stamping through the production path, `defaultValue` reachability). No app data touched; temp directories only.
- Repository files read: `drinkpulse/Domain/Persistence/MigrationPlan.swift`, `StoreBootstrap.swift`, `Schemas/SchemaV1.swift`, `SchemaV4.swift`, `SchemaV5.swift`, `drinkpulse/Domain/ConsumptionEvent.swift`, `drinkpulseTests/Domain/Persistence/MigrationFixtures.swift`, `MigrationFixtures+V4.swift`, `MigrationFixtureValues.swift`, `MigrationV4ToV5Tests.swift`, `MigrationSweepTests.swift`, `StoreBootstrapTests.swift`, `.planning/research/{STACK,PITFALLS,SUMMARY}.md`, `12-CONTEXT.md`, `14-CONTEXT.md` (D-01 to D-06).

### Secondary (MEDIUM confidence)
- Apple docs via Xcode MCP DocumentationSearch (2026-12-07): `SwiftDataError.unknownDataStoreSchema` discussion; `ModelContainer.init(for:migrationPlan:configurations:)`; `SchemaMigrationPlan`; `MigrationStage`; `Schema.Entity`, `Schema.Attribute` (`hashModifier`, `originalName`, `options`, `defaultValue`), `Schema.Relationship`; Swift Testing "Implementing parameterized tests".

### Tertiary (LOW confidence)
- None used for decisions. The `SchemaV99` outcome is `[ASSUMED]` (A1).

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH, system frameworks only, compiled and run on the target simulator.
- Architecture / fingerprint fields: HIGH, every field printed from the real `Schema` objects for all five schemas; hash determinism confirmed across two processes.
- Error shapes: HIGH for 7 of 8 categories (measured); MEDIUM for `SchemaV99` (predicted).
- Pitfalls: HIGH for the sidecar/WAL behaviour (measured), MEDIUM for Phase 14 implications (not exercised here).

**Research date:** 2026-12-07
**Valid until:** 2027-01-06 (30 days), or until the next iOS/Xcode update, whichever is first; an OS bump is precisely what the tests are built to detect.
