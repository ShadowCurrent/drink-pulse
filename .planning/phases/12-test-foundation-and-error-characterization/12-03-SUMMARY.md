---
phase: 12-test-foundation-and-error-characterization
plan: 03
subsystem: testing
tags: [swiftdata, sqlite3, swift-testing, error-characterization, persistence, store-recovery]

requires:
  - phase: 12-01
    provides: "StoreFailureCategory, StoreFailureFixture builder/open, StoreMetadataReader, SchemaV99, PlanV1toV4"
provides:
  - "StoreErrorShape.expect(_:is:for:) hard-pin helper with the D-10 tripwire message (reusable by Phase 14)"
  - "PinnedOutcome (throwsError / opens(eventCount:)) and StoreErrorCase (four known SwiftDataError cases)"
  - "Hard pins for all eight store-failure categories plus six variants on the iOS 27.2 simulator"
  - "D-14 read-only SQLite3 probe re-pins (StoreProbeCharacterizationTests) and the damaged-page finding"
  - "12-ERROR-SHAPES.md Phase 14 classifier reference table"
  - "seedValidStore now guarantees an empty -wal on return; makeSeededContainer is shared"
affects: [phase-14 store classifier, phase-14 backup, 12-06 scoped gate, phase-15 device acceptance]

actuals:
  tokens: 10038
  tasks: 3
  commits: 7
plan_head_before: 00fa174288659ac2af7bdfe7b42de2701038ceb7
plan_head_after: 102e0b4565b0bf158f59640ddf8a66f83896a8ff

tech-stack:
  added: []
  patterns:
    - "Reduce every checked fact to Bool/Int before #expect so failure output never prints an error's debug text (which holds the store path)"
    - "Variant tests declared as `extension StoreErrorShapeTests` so one -only-testing suite name runs them all"
    - "Release a seeding container inside autoreleasepool, then wait (bounded) for the -wal to empty"

key-files:
  created:
    - drinkpulseTests/Domain/Persistence/StoreErrorShape.swift
    - drinkpulseTests/Domain/Persistence/StoreErrorShapeTests.swift
    - drinkpulseTests/Domain/Persistence/StoreErrorShapeTests+Variants.swift
    - drinkpulseTests/Domain/Persistence/StoreProbeCharacterizationTests.swift
    - .planning/phases/12-test-foundation-and-error-characterization/12-ERROR-SHAPES.md
  modified:
    - drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift
    - drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift
    - drinkpulseTests/Domain/Persistence/StoreFailureFixture.swift

key-decisions:
  - "storeNewerThanApp (SchemaV99) measured as unknownDataStoreSchema on iOS 27.2, exclusively: RESEARCH A1 confirmed (C4 answered for Phase 14)"
  - "All production-path pins match the RESEARCH table although the tests use the unversioned live Schema instead of Schema(versionedSchema: SchemaV5.self)"
  - "StoreErrorShape reduces each fact to Bool/Int before #expect: Swift Testing printed the full SwiftDataError (with NSFilePath) for a failed `expected.error ~= error`"
  - "seedValidStore waits for the -wal to empty after release: the close checkpoint is asynchronous, so a 200-event seed could leave a 94-99 KB -wal in parallel runs"
  - "Full error-shape table lives only in 12-ERROR-SHAPES.md; docs/architecture.md gets a pointer in 12-06"

patterns-established:
  - "Store-open tripwire: StoreErrorShape.expect(outcome, is: pinned, for: label) with 'error shape changed for <label>: review the Phase 14 classifier'"
  - "Probe tripwire comment: 'probe result changed for <case>: review Phase 14 D-02 corruption evidence'"

requirements-completed: [FOUND-02, FOUND-01]

coverage:
  - id: D1
    description: "Every one of the eight categories has a hard-pinned open outcome (case, domain, code 1, empty userInfo, no underlying error; or event count); a missing pin fails"
    requirement: FOUND-02
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreErrorShapeTests.swift#openingFixture_producesPinnedOutcome(category:) (8 argument cases)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Six variants pinned in the same suite (half cut, 5a, 5b, 6b backwardMigration, 8a, 8c)"
    requirement: FOUND-02
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreErrorShapeTests+Variants.swift (6 @Test, reported under StoreErrorShapeTests)"
        status: pass
    human_judgment: false
  - id: D3
    description: "D-14 read-only probe re-pins: live WAL count/quick_check with unchanged sizes, rc 14/11/14/26/14, empty file, damaged page"
    requirement: FOUND-02
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreProbeCharacterizationTests.swift (8 @Test)"
        status: pass
    human_judgment: false
  - id: D4
    description: "G3 unreadable-store recovery test builds its store with StoreFailureFixture.with(.unreadable); assertions unchanged"
    requirement: FOUND-01
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift#makeContainer_unreadableStore_recoversAndReturnsFreshContainer()"
        status: pass
    human_judgment: false
  - id: D5
    description: "12-ERROR-SHAPES.md mirrors every pin with its open path and device status; no paths or error descriptions"
    requirement: FOUND-02
    verification:
      - kind: other
        ref: "grep acceptance checks in 12-03-PLAN Task 2/3 (8 category rows, 7 UNVERIFIED entries, no absolute path)"
        status: pass
    human_judgment: false

duration: 10min
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 03: Store error-shape characterization Summary

**Every store-failure fixture now has a hard-pinned open outcome on the iPhone 18 Pro iOS 27.2 simulator (8 categories + 6 variants), the D-14 read-only SQLite3 probe results are repository tests, and `12-ERROR-SHAPES.md` mirrors them as the Phase 14 classifier reference. SchemaV99 measured as `unknownDataStoreSchema` (RESEARCH A1 confirmed).**

## Performance

- **Duration:** 10 min
- **Started:** 2026-12-07T10:49:51Z
- **Completed:** 2026-12-07T11:00:20Z
- **Tasks:** 3 (all complete)
- **Files:** 5 created, 3 modified (none under `drinkpulse/`)

## Accomplishments

- `StoreErrorShape.expect(_:is:for:)`: for a throw it asserts the pinned `SwiftDataError` case (`~=`), that none of the other three known cases matches, domain `SwiftData.SwiftDataError`, code 1, empty `userInfo` and no `NSUnderlyingErrorKey`. For an open it asserts the event count. A kind mismatch records one Issue naming the measured case. Every failure says `error shape changed for <label>: review the Phase 14 classifier`.
- Measured pins (production open = unversioned live `Schema` + `MigrationPlan`):
  - garbage, truncated, unreadable, readOnlyDirectory (5c): `loadIssueModelContainer`
  - unknownModelVersion (6a, `SchemaV4` + `PlanV1toV4`): `unknownDataStoreSchema`
  - storeNewerThanApp (`SchemaV99`): `unknownDataStoreSchema` (C4: matches RESEARCH A1)
  - empty: opens, 0 events; mainWithoutWal (8b): opens, 0 events (silent loss)
  - Variants: half cut and 5a `loadIssueModelContainer`; 5b opens 5; 6b (`SchemaV4` + full `MigrationPlan`) `backwardMigration`; 8a opens 200; 8c opens 200.
- Read-only probe pins: live WAL count `200` and `quick_check` `ok` with main/`-wal`/`-shm` sizes unchanged; main-only copy prepare rc 14; truncated with sidecars rc 11, without sidecars rc 14; garbage rc 26; `chmod 000` open rc 14; empty file `quick_check` `ok` and `Z_METADATA` prepare rc 1; damaged last page fails `quick_check` while the production open still fetches all 200 events.
- G3 now builds its store with `StoreFailureFixture.with(.unreadable)`; the manual chmod/restore lines are gone and the assertions are unchanged.
- Scoped runs (Xcode MCP `RunSomeTests`, iPhone 18 Pro iOS 27.2, active destination confirmed, results from the xcresult): `StoreErrorShapeTests` 14/14, `StoreBootstrapTests` 14/14, `StoreProbeCharacterizationTests` 8/8, `StoreFailureFixtureTests` 13/13. `GetBuildLog`: 0 warnings.

## Task Commits

1. **Task 1 (tracer): garbage pinned through the helper**: `5cbc8e57` (test, RED), `4411cd80` (feat, GREEN)
2. **Task 2: all eight categories, six variants, G3 on the builder**: `0eabf846` (test, RED), `3359110d` (fix, seed release), `61c978b6` (feat, GREEN)
3. **Task 3: D-14 probe re-pins**: `ee04aa53` (refactor, shared seeding container), `102e0b45` (test)

## Files Created/Modified

- `drinkpulseTests/Domain/Persistence/StoreErrorShape.swift`: `PinnedOutcome`, `StoreErrorCase`, `StoreErrorShape.expect` / `caseName(of:)`
- `drinkpulseTests/Domain/Persistence/StoreErrorShapeTests.swift`: `pinned` table and the `allCases` parameterized test
- `drinkpulseTests/Domain/Persistence/StoreErrorShapeTests+Variants.swift`: six variant tests as `extension StoreErrorShapeTests`
- `drinkpulseTests/Domain/Persistence/StoreProbeCharacterizationTests.swift`: eight read-only probe tests
- `drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift`: G3 setup moved onto the builder
- `drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift`: `seedValidStore` waits for the checkpoint; `waitForWalCheckpoint`; `makeSeededContainer` internal
- `drinkpulseTests/Domain/Persistence/StoreFailureFixture.swift`: `BuildError.walNotCheckpointedAfterRelease`
- `.planning/phases/12-test-foundation-and-error-characterization/12-ERROR-SHAPES.md`: reference table, C4 note, D-14 probe section, Open Question 1 note

## Apple API sources

Checked through Xcode MCP `DocumentationSearch` on 2026-12-07:
- `SwiftDataError` (struct) and its constants `loadIssueModelContainer`, `unknownDataStoreSchema`, `backwardMigration`, `unknownSchema`. `unknownDataStoreSchema` is thrown only by processes linked on or after iOS 27 (earlier: `loadIssueModelContainer`). The public `~= (SwiftDataError, any Error) -> Bool` (iOS 18+) was confirmed in the iOS 27.2 SDK `SwiftData.swiftinterface` (lines 471-504).
- `ModelContainer.init(for:migrationPlan:configurations:)`.
- Swift Testing `Issue.record(_:sourceLocation:)` and `Comment`; test functions in an extension of a suite type belong to that suite.
- `autoreleasepool(invoking:)` (ObjectiveC). SwiftData "Syncing model data across a person's devices" uses an autorelease pool to make sure a persistent container is deallocated.

## Decisions Made

- The helper reduces every checked fact to `Bool`/`Int` before `#expect`. Reason: in a mutation check, a failed `#expect(expected.error ~= error)` printed the whole `SwiftDataError`, including `_underlyingCocoaError` with `NSFilePath` (an absolute simulator path). The privacy prohibition forbids that.
- Variants build `StoreFailureFixture.Fixture` values by hand. The category only selects the open path in `open(_:)`; every variant except 6b uses the production path, and 6b has its own raw open.
- RESEARCH measured with `Schema(versionedSchema: SchemaV5.self)`. The tests use the production unversioned schema, and every outcome matched, so no row needed a "differs" note.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Privacy] Failure output leaked the store path**
- **Found during:** Task 1 (tracer mutation check)
- **Issue:** Swift Testing expands the operands of a failed `#expect`. For `expected.error ~= error` it printed the full error, including `NSFilePath`.
- **Fix:** every fact is computed into a local `Bool`/`Int` first; mismatches report only case names, plus domain and code for an unknown error.
- **Files modified:** `StoreErrorShape.swift`
- **Commit:** `4411cd80`

**2. [Rule 1 - Bug] `seedValidStore` did not guarantee a checkpointed `-wal` on return**
- **Found during:** Task 2 (variant 8a failed in combined runs with 0 events instead of 200, and passed alone)
- **Issue:** releasing the seeding container checkpoints asynchronously. Measured in parallel scoped runs: `-wal` 98912 B and 94792 B right after return; an autorelease pool alone did not fix it.
- **Fix:** `seedValidStore` releases inside `autoreleasepool` and then waits (20 ms polls, 10 s limit) until the `-wal` is empty; it throws `walNotCheckpointedAfterRelease` otherwise. The 8a test also `#require`s an empty source `-wal`, so it cannot degrade silently. Stable over three combined runs (41/41, 41/41, 36/36).
- **Files modified:** `StoreFailureFixture+Recipes.swift`, `StoreFailureFixture.swift` (12-01 files, outside this plan's file list)
- **Commit:** `3359110d`

**3. [Rule 3 - Reuse] Shared live-container seeding**
- **Found during:** Task 3 (the probe test needed the same live 200-event container as variant 8c)
- **Fix:** `makeSeededContainer` became internal and the variant's private copy was removed.
- **Commit:** `ee04aa53`

### Process deviations

**4. RED evidence assessed manually (same as 12-01/12-02)**
- `gsd_run check tdd-red-evidence` cannot parse the Xcode MCP reporter output, and AGENTS.md forbids `xcodebuild` on the main checkout. RED was assessed from the real runs. Records are in `.gsd/tdd-evidence/12-03/` (git-ignored). A ledger entry was appended to `.planning/WINDOWS.md` (kind `deviation`).

**5. Task 3 has no RED run**
- The probe tests characterize the existing `StoreMetadataReader` from 12-01, so they passed on their first run. No honest failing state existed to commit. The damaged-page test checks its own damage step (`quick_check` is not `ok`), so a no-op overwrite would fail it.

---

**Total deviations:** 3 auto-fixed (1 privacy, 1 bug, 1 reuse) and 2 process. **Impact:** the delivered pins are unchanged. The seed fix makes the 12-01 helper keep the contract its doc comment already stated.

## TDD Gate Compliance

- Task 1: `test` 5cbc8e57, then `feat` 4411cd80. RED: the target `openingFixture_producesPinnedOutcome(category:)` (garbage) ran and failed on `no pinned outcome for garbage: measure and pin it`, the planned missing-pin `#require`. No build or load fault.
- Task 2: `test` 0eabf846, then `fix` 3359110d and `feat` 61c978b6. RED: 8 argument cases ran; garbage passed and 7 failed with `no pinned outcome for <category>`, as planned.
- Task 3: characterization only, no RED (see deviation 5).
- **RED evidence status:** the machine classifier was not used because the MCP reporter format is unsupported (deviation 4). The semantic assessment is above. Flagged for the end-of-phase TDD review.
- Tracer gate (Task 1): interactive, `human_verify_mode` end-of-phase, automated verify. The re-run passed, and a pin mutation (`unknownSchema`) failed with the D-10 message, so the work continued to Task 2.

## Issues Encountered

None beyond the deviations above.

## Known Stubs

None.

## Threat Flags

None. Only synthetic fixtures in temp directories are touched. The only writes are to fixture files (the damaged-page overwrite and truncation). No network access, no Core Data.

## User Setup Required

None.

## Next Phase Readiness

- Phase 14 can call `StoreErrorShape.expect` and `StoreErrorCase` from its classifier tests, and it can read `12-ERROR-SHAPES.md`. The table covers the per-category outcomes, the C4 answer (`unknownDataStoreSchema` for both 6a and SchemaV99; `backwardMigration` only when the plan knows the version), the corruption-evidence rc set (11, 26, non-`ok` quick_check), and the asynchronous-checkpoint finding.
- 12-06 scoped gate: `-only-testing:drinkpulseTests/StoreErrorShapeTests` runs all 14 tests (8 cases + 6 variants).
- Full suite: not started (AGENTS.md). Recommendation: propose it at Phase 12 close. This plan changed shared Persistence test helpers (`seedValidStore`), so the other suites that seed through them are worth one full run then. The owner decides.

## Self-Check: PASSED

- All 5 created files exist on disk.
- Commits 5cbc8e57, 4411cd80, 0eabf846, 3359110d, 61c978b6, ee04aa53, 102e0b45 are ancestors of HEAD.
- Acceptance checks re-run: all PASS (helper greps, 8 category rows, 7 `UNVERIFIED on device`, no absolute path, no Core Data in `drinkpulseTests`, no file over 300 lines, no `drinkpulse/` diff against d29a465a, no `immutable=1`).
