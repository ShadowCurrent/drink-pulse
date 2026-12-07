---
phase: 12-test-foundation-and-error-characterization
plan: 01
subsystem: testing
tags: [swiftdata, sqlite3, swift-testing, fixtures, persistence, schema-versioning]

requires:
  - phase: 11
    provides: "Shipped SchemaV1..V5 and MigrationPlan (V5 points at the live classes)"
provides:
  - "StoreFailureCategory (8 cases) and self-cleaning StoreFailureFixture.with(_:_:) builder"
  - "Read-only SQLite3 StoreMetadataReader (probe rc table + Z_METADATA plist read)"
  - "Test-only SchemaV99 (V5 + futureNote, 99.0.0) and PlanV1toV4"
  - "StoreFailureFixture.open(_:) production-path open returning OpenOutcome"
  - "Public recipe helpers: seedValidStore, truncate, removeSidecars, setReadOnly, sidecarURL, fileSize"
affects: [12-03 error-shape characterization, 12-04 golden hash, phase-14 classifier tests, phase-17 V6]

actuals:
  tokens: 8581
  tasks: 2
  commits: 4
plan_head_before: 430214ecfe1d4f854c69cf42d5de4c088903b0fb
plan_head_after: de5bdc980550e6ce4efcb38e9b6de3be391c5bd2

tech-stack:
  added: []
  patterns:
    - "Closure-based fixture lifetime: with(_:_:) restores 0o755/0o644 then removes the UUID dir in defer"
    - "withExtendedLifetime(container) around a main-file copy to keep the WAL live"
    - "Production-path open without the recovering bootstrap (never moves fixture files)"

key-files:
  created:
    - drinkpulseTests/Domain/Persistence/StoreFailureFixture.swift
    - drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift
    - drinkpulseTests/Domain/Persistence/StoreFailureFixture+Open.swift
    - drinkpulseTests/Domain/Persistence/StoreMetadataReader.swift
    - drinkpulseTests/Domain/Persistence/SchemaV99+TestOnly.swift
    - drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift
  modified: []

key-decisions:
  - "StoreMetadataReader lives in the test target as one self-contained nonisolated file; Phase 14 moves it into drinkpulse/Domain/Persistence/ by a file move"
  - "Unknown-model-version variant = V5 store opened with Schema(versionedSchema: SchemaV4) + test-only PlanV1toV4 (RESEARCH row 6a)"
  - "StoreMetadataReader.read throws badPlist when NSStoreModelVersionHashesVersion or NSPersistenceFrameworkVersion is missing (strict, no -1 fallback)"
  - "truncated recipe throws BuildError.seedFailed if the -shm is missing after release instead of fabricating one"

patterns-established:
  - "Fixture postconditions are checked with FileManager directly in tests, never through the builder's own helpers"
  - "SchemaV99 and PlanV1toV4 exist only under drinkpulseTests/; guarded by grep -rn SchemaV99 drinkpulse"

requirements-completed: [FOUND-01]

coverage:
  - id: D1
    description: "Builder produces all eight failure categories, each with its file-level postcondition"
    requirement: FOUND-01
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift#fixture_meetsItsPostcondition(category:) (8 argument cases)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Self-cleaning: directory removed after return and after a throwing body, 0o000/0o555 included; idempotent cleanup; distinct UUID directories"
    requirement: FOUND-01
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift#cleanup_runsWhenBodyThrows()"
        status: pass
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift#twoFixturesOfOneCategory_useDistinctDirectories()"
        status: pass
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift#restorePermissionsThenRemove_isIdempotent()"
        status: pass
    human_judgment: false
  - id: D3
    description: "Garbage fixture end to end: deterministic bytes, read-only quick_check prepare rc 26, production open throws, directory removed"
    requirement: FOUND-01
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift#garbageFixture_isNotADatabase_andIsRemovedAfterUse()"
        status: pass
    human_judgment: false
  - id: D4
    description: "SchemaV99 and PlanV1toV4 stay out of the app target; no file under drinkpulse/ changed"
    requirement: FOUND-01
    verification:
      - kind: other
        ref: "grep -rn SchemaV99 drinkpulse; test $? -eq 1 && git diff --exit-code --name-only d29a465a -- drinkpulse/"
        status: pass
    human_judgment: false

duration: 7min
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 01: Store-failure fixture builder Summary

**One self-cleaning `StoreFailureFixture` builder for all eight store-failure categories, a read-only `SQLite3` `Z_METADATA`/rc reader, and a test-only `SchemaV99` (V5 + `futureNote`, 99.0.0), all in `drinkpulseTests/` and verified on the iPhone 18 Pro iOS 27.2 simulator**

## Performance

- **Duration:** 7 min
- **Started:** 2026-12-07T10:31:57Z
- **Completed:** 2026-12-07T10:39:02Z
- **Tasks:** 2 (both complete)
- **Files created:** 6 (0 modified, none under `drinkpulse/`)

## Accomplishments

- `StoreFailureCategory` (garbage, empty, truncated, unreadable, readOnlyDirectory, unknownModelVersion, storeNewerThanApp, mainWithoutWal) and `StoreFailureFixture.with(_:_:)`. Each fixture gets its own `store-failure-<UUID>` directory. Cleanup restores permissions and then removes the directory, also when the body throws.
- The recipes match the RESEARCH measured table:
  - truncated: cut to 100 B, with the `-shm` and an empty `-wal` kept so a probe reaches rc 11.
  - readOnlyDirectory: case 5c, no sidecars and the directory set to 0o555.
  - mainWithoutWal: the main file is copied inside `withExtendedLifetime`. The recipe throws `walCheckpointedBeforeCopy` if the source `-wal` is empty.
- `StoreMetadataReader`: opens only with `SQLITE_OPEN_READONLY` and checks every return code. Its errors carry only codes, with no `errmsg` text and no path. It never uses `immutable`.
- `StoreFailureFixture.open(_:)` uses the exact production `ModelContainer(for:migrationPlan: MigrationPlan.self, configurations:)` call. The exception is `unknownModelVersion`, which opens with `SchemaV4` and `PlanV1toV4`.
- Scoped runs: `StoreFailureFixtureTests` (13 tests: all 8 argument cases plus 5 others) and `StoreBootstrapTests` (14 tests). 27/27 passed on the iPhone 18 Pro iOS 27.2 simulator through Xcode MCP `RunSomeTests`, confirmed in the xcresult. The build has zero warnings.

## Task Commits

1. **Task 1: Tracer, garbage fixture end to end**: `df32e115` (test, RED), `9ff72199` (feat, GREEN)
2. **Task 2: Remaining seven recipes, SchemaV99, PlanV1toV4, parameterized tests**: `24f316b3` (test, RED), `de5bdc98` (feat, GREEN)

No refactor commit: no cleanup was needed.

## Files Created/Modified

- `drinkpulseTests/Domain/Persistence/StoreFailureFixture.swift`: category enum, builder, `Fixture`, `BuildError`, temp-directory lifetime, permission-restoring cleanup
- `drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift`: `make(_:in:)`, the 8 recipes, and the public helpers
- `drinkpulseTests/Domain/Persistence/StoreFailureFixture+Open.swift`: `OpenOutcome`, `open(_:)`, test-only `PlanV1toV4`
- `drinkpulseTests/Domain/Persistence/StoreMetadataReader.swift`: read-only `SQLite3` probe and `Z_METADATA` reader
- `drinkpulseTests/Domain/Persistence/SchemaV99+TestOnly.swift`: test-only newer-than-app schema
- `drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift`: FOUND-01 postcondition, cleanup and idempotency tests

## Apple API sources

All checked through Xcode MCP `DocumentationSearch` on 2026-12-07; the signatures matched the RESEARCH notes:
- `ModelContainer.init(for:migrationPlan:configurations:)` (SwiftData)
- `ModelConfiguration.init(_:schema:url:allowsSave:cloudKitDatabase:)`
- Swift Testing `@Test(arguments:)`, `CustomTestStringConvertible.testDescription`, "Implementing parameterized tests" (test cases run in parallel by default, so each fixture gets its own UUID directory)

`SQLite3` has no DocC page. Its behaviour was taken from the RESEARCH simulator measurements and confirmed here: garbage gives prepare rc 26.

## Decisions Made

- The reader stays in the test target for now (RESEARCH Open Question 3). It is declared `nonisolated enum`, so the Phase 14 file move into the app target needs no isolation edits.
- `read(at:)` is strict: if a hash-version or framework-version key is missing it throws `badPlist` and does not fall back to -1. Real stores carry both keys (measured).
- The truncated recipe fails loudly (`seedFailed`) when the `-shm` is missing after release, so the rc-11 precondition can never degrade silently.
- `G3` in `StoreBootstrapTests` is left as is; the `.unreadable` category matches it (D-09 allows "moves onto it or is matched by it"). The behaviour rewrite of `G3` belongs to Phase 14.

## Deviations from Plan

### Process deviations

**1. [Rule 3 - Blocking] The RED-evidence classifier cannot read the Xcode MCP reporter output**
- **Found during:** Task 1 RED and Task 2 RED
- **Issue:** `gsd_run check tdd-red-evidence` returned `INVALID_RED` / `invalid_record` ("Unsupported report format") for the `RunSomeTests` console log. The log comes from the xcresult and has no swift-testing `Test run with N tests` summary. The supported alternative is a direct `xcodebuild` run, and CLAUDE.md/AGENTS.md forbid `xcodebuild` on the main checkout (Xcode MCP is required there).
- **Resolution:** CLAUDE.md takes precedence, so the RED results were assessed manually from the real run and the xcresult:
  - Task 1: the target `garbageFixture_isNotADatabase_andIsRemovedAfterUse()` ran and failed on `Caught error: .recipeMissing(.garbage)`, which is the planned unimplemented recipe.
  - Task 2: `fixture_meetsItsPostcondition(category:)` ran 8 cases. 7 failed on `.recipeMissing(<category>)` and garbage passed (13 tests: 4 passed, 9 failed).
  - No build, compile or load faults occurred, so both RED runs failed for the intended reason.
- **Records:** `.gsd/tdd-evidence/12-01/task1-red.json` and `task2-red.json` (git-ignored). A ledger entry was appended to `.planning/WINDOWS.md` (kind `deviation`).

**2. [Rule 1 - Bug] AI attribution lines in the first RED commit**
- **Found during:** Task 1 RED commit
- **Issue:** The commit was created with Co-Authored-By/session trailers, which CLAUDE.md forbids.
- **Fix:** The commit was local and unpushed, so it was amended to remove the trailers (new hash `df32e115`). Later commits carry no attribution.

### Extra test (not in the plan's test list)

- `allCases_areTheEightCategoriesInDeclarationOrder()` makes the must-have "allCases order is the declaration order" testable.

---

**Total deviations:** 2 (1 process blocker documented, 1 commit-message fix), plus 1 extra test. **Impact:** none on the delivered code. All 8 categories are built and verified.

## TDD Gate Compliance

- RED and GREEN commits are present and in order for both tasks: `test` df32e115 then `feat` 9ff72199; `test` 24f316b3 then `feat` de5bdc98.
- **RED evidence status:** the machine classifier returned `INVALID_RED` (`invalid_record`, because the MCP reporter format is unsupported) for both tasks. Semantic assessment (above): in each run the target test executed and failed on the planned `recipeMissing` error for the intended reason. Under the project rules (MCP only on the main checkout) these runs could not be repeated with a classifier-supported reporter. This is flagged for the end-of-phase TDD review.
- Task 2 RED: `restorePermissionsThenRemove_isIdempotent()` and `allCases_...` were already green at RED, because Task 1 had implemented them. The RED target was the parameterized postcondition test.

## Issues Encountered

None beyond the deviations above.

## Known Stubs

None. `open(_:)`'s `unknownModelVersion` branch (`SchemaV4` + `PlanV1toV4`) is wired but not run by this plan's tests. Plan 12-03 measures and pins its error shape.

## User Setup Required

None. No external service configuration is required.

## Next Phase Readiness

- Plans 12-03 (error-shape characterization) and 12-04 (golden hash) can use `StoreFailureFixture.with`, `open(_:)`, `StoreMetadataReader.probe/read` and the public helpers directly. Variants (half-size cut, sidecar-free truncation, read-only directory cases 5a and 5b) are built from the helpers, not from new categories.
- Full suite: not started (AGENTS.md). Recommendation: not yet. This plan only added test-target files, so the scoped run is enough; propose the full suite at Phase 12 close, when the shared Persistence suites are affected.

## Self-Check: PASSED

- All 6 created files exist on disk.
- Commits df32e115, 9ff72199, 24f316b3, de5bdc98 are ancestors of HEAD.
- Re-run of every acceptance criterion: all PASS. `SchemaV99` is absent from `drinkpulse/`; there is no `drinkpulse/` diff against d29a465a; no file is over 300 lines; the grep counts are at or above 1; `makeContainerReportingRecovery` is absent from `+Open.swift`.
- Plan verification: scoped `StoreFailureFixtureTests` and `StoreBootstrapTests` passed 27/27 on the iPhone 18 Pro iOS 27.2 simulator; `GetBuildLog` reports 0 warnings; there is no Core Data import.

---
*Phase: 12-test-foundation-and-error-characterization*
*Completed: 2026-12-07*
