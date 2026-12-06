# Phase 12: Test foundation and error characterization - Context

**Gathered:** 2026-12-06
**Status:** Ready for planning

<domain>
## Phase Boundary

Phase 12 is test-only groundwork. Every later recovery and schema decision rests on it. It delivers:

- a single fixture builder for every store failure category (FOUND-01);
- characterization tests on the iOS 27.2 simulator that pin the exact error thrown when each fixture is opened (FOUND-02);
- a golden-hash test for every shipped `SchemaVn` that tells an in-place amendment apart from an OS-caused hash change (FOUND-03);
- migration-plan tests: unique, strictly increasing version identifiers, and a fixture from every shipped version migrating to the latest version with every stored property intact (FOUND-04).

Requirements: FOUND-01, FOUND-02, FOUND-03, FOUND-04.

Not in this phase:
- the open-failure classifier, probes in production code, backup, markers and the blocking screen (Phase 14);
- UI-test stabilization (Phase 13);
- the `#Index` / `hashModifier` hash experiment (the Phase 17 spike);
- freezing `SchemaV5` as a nested snapshot (Phase 17).

Phase 12 adds no production behavior. It may add a small read-only `SQLite3` reader. The planner decides whether that reader lives in the test target or in production code shared with Phase 14.

</domain>

<decisions>
## Implementation Decisions

### Carried forward
- **Core Data ban (Phase 14 D-01, which resolves research D1):** read store metadata only through `import SQLite3`, read-only. Read `Z_METADATA` through `PropertyListSerialization`. Do not use `NSPersistentStoreCoordinator`, `NSManagedObjectModel` or `metadataForPersistentStore`.
- **D-01:** The Core Data ban **also applies to the test target**. Tests use the same tools as production: `SQLite3` and the public SwiftData `Schema` API. No Core Data type serves as a test oracle. This way the tests exercise the same path the Phase 14 classifier will use.

### Golden hash (FOUND-03)
- **D-02:** Each shipped schema version gets **two fingerprints**:
  1. **Structural fingerprint**, built from the public `Schema` API for the version's models: entity names, `storedProperties` (name, value type, optionality, attribute options, `originalName`, `hashModifier`), relationships (destination, delete rule, inverse, to-many), and `indices`. Build it from a canonical, sorted description. Do not use `hashValue`: it is seeded per process. `Schema` types are `Codable`, so the encoded form is one possible input. Researcher confirms which fields are reachable and stable.
  2. **Store fingerprint:** the entity version hashes (`NSStoreModelVersionHashes`) and version identifiers (`NSStoreModelVersionIdentifiers`) in the `Z_METADATA` plist of a store created in the test from that schema version, read through `SQLite3`.
- **D-03:** The failure message tells the two causes apart:
  - The structural fingerprint changed: "you AMENDED a shipped schema (SchemaVn). Revert it; add SchemaV(N+1) and a MigrationStage." This must never be fixed by regenerating the table.
  - Only the store fingerprint changed and the structure did not: "OS or SwiftData hash change. Run the migration tests, confirm they pass, then regenerate the golden table."
- **D-04:** **`SchemaV5` is pinned too.** It is shipped and points at the live model classes. Any change to the live classes without a new version must fail the test, with a message telling the developer to freeze V5 as a nested snapshot and add V6 plus a stage. This is the guard Phase 17 relies on.
  — **Reversibility:** reversible — test-only.
- **D-05:** The golden table is a **Swift constant in the test file**. On a mismatch the failure message prints the fresh, ready-to-paste entry. Regenerate it manually, on purpose. The test never rewrites the table, so every regeneration shows up in a commit diff.

### Fixtures (FOUND-01, FOUND-04)
- **D-06:** Per-version migration fixtures are **generated in code**. Extend the existing `MigrationFixtures` pattern (seed through a frozen schema's own `ModelContainer`, release it, reopen under `MigrationPlan`) to cover V4 and V5 alongside V1 to V3. Commit no binary `.sqlite` files.
  - Known limit, recorded and accepted: a fixture is written by the current SwiftData, not by the one that created real old stores.
- **D-07:** **"Store newer than the app"** uses a **test-only `SchemaV99`** in `drinkpulseTests`: V5 plus one new stored property, higher version identifier. Write a store with it, then open it with the production `MigrationPlan` and the live schema. This measures research contradiction C4 (`backwardMigration` or `unknownDataStoreSchema`). `SchemaV99` must never reach the app target.
- **D-08:** "Every stored property intact" is enforced by **enumeration**. For each entity, the test gets `storedProperties` from `Schema` and requires:
  - the fixture sets every property to a non-default value;
  - every property has an explicit after-migration assertion.

  A stored property without coverage fails the test (coverage guard), so a field added in V6 cannot slip through. Value assertions stay explicit in `MigrationFixtureValues`.
- **D-09:** Failure-category fixtures come from **one builder keyed by a category enum**, for example `StoreFailureFixture.make(.truncated, in: tempDir)`. It covers the eight categories: garbage, empty, truncated, unreadable file (chmod 000), read-only directory, unknown model version, store newer than the app, and main file without `-wal`.
  - It is self-cleaning: it restores permissions and removes the temp directory.
  - It is used through parameterized Swift Testing (`@Test(arguments:)`).
  - It is built to be reused by the Phase 14 classifier tests.
  - The existing chmod fixture in `StoreBootstrapTests` (G3) moves onto it or is matched by it. The G3 behavior rewrite itself is Phase 14 (14-CONTEXT D-14).

### Error-shape characterization (FOUND-02)
- **D-10:** Characterization tests **assert hard** on the measured shape for each category:
  - the `SwiftDataError` case (matched with `~=`);
  - the bridged domain and code;
  - whether an underlying error is present.

  After an iOS update, a changed shape fails the test with a message like "error shape changed for <category>: review the Phase 14 classifier". They are tripwires, not record-only logs.
- **D-11:** Where the reference lives:
  - The **tests are the source of truth**.
  - A table in `12-ERROR-SHAPES.md` in the phase directory mirrors them for Phase 14 planners: category, fixture, thrown error, iOS version, simulator.
  - The planner decides whether the table also goes into `docs/architecture.md` (persistence section).
- **D-12:** A category the simulator **cannot reproduce faithfully** is still pinned. Example: chmod 000 still opens because of the simulator process's permissions. The test pins what actually happens, for example "opens without error", and the table marks the entry `UNVERIFIED on device` with the reason.
  - The locked-device state is out of scope. Phase 14 D-06 detects it with `isProtectedDataAvailable`, not by error shape.
- **D-13:** Characterization tests are **ordinary unit tests** in `drinkpulseTests/Domain/Persistence/`. They have no opt-in tag and run in every pass, so the tripwire is always active.

### C3 re-pin scope
- **D-14:** These items are re-run as repository tests on the iOS 27.2 simulator:
  1. the eight error shapes;
  2. the host-only PITFALLS experiments the Phase 14 classifier and backup depend on:
     - C4 (newer store and unknown version, through D-07 and a plan that does not know the store's version);
     - the main file without `-wal`;
     - whether a read-only `SQLite3` open sees WAL content and whether `PRAGMA quick_check` sees it, as needed by 14-CONTEXT D-02 (no `immutable=1`).

  Not re-run here: the `#Index` / `hashModifier` experiment, which stays the Phase 17 gate spike. Each re-pinned claim is listed in `12-ERROR-SHAPES.md` with its result on the simulator.

### Claude's Discretion
- Exact type and file names (fixture builder, fingerprint helper, `SQLite3` reader) and the split into files under 300 lines.
- Which `Schema` fields go into the structural fingerprint, provided D-02 is met and the researcher confirms stability.
- Whether the read-only `SQLite3` metadata reader lives in the test target now or in production code ready for Phase 14.
- How the "plan does not know this version" variant is built (for example a test-only plan that omits a version).

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Milestone scope and requirements
- `.planning/REQUIREMENTS.md`: FOUND-01 to FOUND-04
- `.planning/ROADMAP.md`: Phase 12 goal and success criteria; Phases 14 and 17 as consumers

### Research (v1.5)
- `.planning/research/SUMMARY.md`: Phase 12 section; contradictions C1 (`#Index` hash), C2 (no underlying error), C3 (host versus simulator), C4 (newer store error), C14 (probes and the Core Data rule); "Hash stability across OS and Xcode versions"
- `.planning/research/STACK.md`: §1 (SwiftDataError identity, probes 1 and 2), §1.4 (metadata probes; the Core Data variant is rejected)
- `.planning/research/PITFALLS.md`: findings 2 and 3; L1-b (no domain/code on the thrown error), L1-c (newer store), L1-d (three-file set), and the host-only experiments 1 to 9
- `.planning/phases/14-store-recovery-hardening-safety-net/14-CONTEXT.md`: D-01 (SQLite3-only probes), D-02 (proven-corrupt evidence; WAL / `quick_check` question), D-06 (locked state detected by `isProtectedDataAvailable`), D-14 (G3 rewrite is Phase 14)

### Project rules and ADRs
- `AGENTS.md`: no Core Data; never amend a shipped `VersionedSchema`; Swift Testing for new tests; tests mirror the source tree; 300-line limit; scoped test runs, full suite only on owner decision
- `docs/decisions/0009-versioned-schema-and-migration-plan.md`: schema versioning contract and snapshot-on-divergence
- `docs/architecture.md`: persistence section

### Apple documentation (Xcode MCP DocumentationSearch, 2026-12-06)
- SwiftData `Schema`, `Schema.Entity` (`storedProperties`, `indices`, Codable), `Schema.Attribute` (options, hashing), `Schema.Relationship`, `Schema.Version`: the inputs to the structural fingerprint. `Hashable` conformance is not usable as a persisted fingerprint (hash values are seeded per process).
- `SwiftDataError.unknownDataStoreSchema` (iOS 27+): see 14-CONTEXT canonical refs.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `drinkpulseTests/Domain/Persistence/MigrationFixtures.swift` (+`+LegacyV2V3`, `+V4`) and `MigrationFixtureValues.swift`: code-seeded per-version fixtures, `makeTempStoreURL()`, `removeStoreFiles(at:)`. Extend them to V5 and add the D-08 coverage guard.
- `StoreSnapshot` (test helper used by `MigrationSweepTests`): row-level snapshot of a context; useful for "intact" comparisons.
- `StoreBootstrapTests.swift:45`: the existing chmod 000 fixture with permission restore. This pattern goes into the D-09 builder.
- `drinkpulse/Domain/Persistence/MigrationPlan.swift`: `schemas` [V1 to V5] and `stages` [v1ToV2, v2ToV3, v3ToV4, v4ToV5]. These are the input to the identifier-order test.
- `drinkpulse/Domain/Persistence/Schemas/SchemaV1 to V5.swift`: V1 to V4 are frozen snapshots. V5 points at the live classes `DrinkTemplate`, `ConsumptionEvent` and `UserProfile`.

### Established Patterns
- Seed through a frozen schema's own `ModelContainer`, release it, then reopen under `MigrationPlan`, so the file is closed before the reopen.
- Migration tests assert no silent move-aside with `makeContainerReportingRecovery(...).didRecover == false`. The Phase 14 API change will touch them later; Phase 12 should not depend on `didRecover` more than it already does.
- Swift Testing for new tests; `@MainActor` test structs for SwiftData.

### Integration Points
- Phase 14 classifier tests reuse the D-09 builder and the D-10 pinned shapes.
- Phase 17 adds `SchemaV6`. The D-02 to D-05 golden table and the D-08 coverage guard must accept a new row without edits to the existing rows.

</code_context>

<specifics>
## Specific Ideas

- Test runs use the iPhone 18 Pro iOS 27.2 simulator only, never the physical iPhone. Scoped runs only; the owner decides about the full suite.
- Golden-hash failure message shape the owner accepted:

  ```
  SchemaV3 structural fingerprint changed
    -> you AMENDED a shipped schema.
       Revert; add SchemaV(N+1) + stage.

  SchemaV3 store hash changed, structure unchanged
    -> OS/SwiftData hash change.
       Verify migration tests, then regenerate golden table.
  ```

</specifics>

<deferred>
## Deferred Ideas

- Committed binary `.sqlite` fixtures from real older builds (rejected for now in D-06; revisit if a real-device migration diverges from the code-seeded fixtures).
- `#Index` / `hashModifier` hash re-pin on the simulator: Phase 17 spike.

### Reviewed Todos (not folded)
- `2026-11-13-export-dismiss-uitest-flaky.md`: stays in Phase 13 (`resolves_phase: 13`, UI-test stabilization).
- `2026-11-13-history-edit-uitests-failing.md`: stays in Phase 13 (`resolves_phase: 13`).
- `2026-11-22-finish-plan-0044-scoped-gate-run.md`: belongs with Phase 13 (scoped UI-class runs).

</deferred>

---

*Phase: 12-test-foundation-and-error-characterization*
*Context gathered: 2026-12-06*
