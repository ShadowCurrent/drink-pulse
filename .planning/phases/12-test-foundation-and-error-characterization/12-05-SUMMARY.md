---
phase: 12-test-foundation-and-error-characterization
plan: 05
subsystem: testing
tags: [swiftdata, swift-testing, migration, schema-versioning, coverage-guard, fixtures]

requires:
  - phase: 12-test-foundation-and-error-characterization
    provides: "Plan 12-02 D-08 guard (VersionCoverage, PropertyAssertionLedger, coverageGaps, nonDefaultViolations, ledgerGaps) and VersionCoverage.v5"
provides:
  - "VersionCoverage.v1, .v2, .v3, .v4 registries; MigrationPropertyCoverage.all = [.v1, .v2, .v3, .v4, .v5] in MigrationPlan order"
  - "MigrationPropertyCoverage.dispositionMismatches: a .preserved/.renamed/.dropped entry the live schema contradicts"
  - "MigrationPropertyCoverageLegacyTests: V1-V4 stores migrate under the plan with every live stored property asserted through the ledger; registry list matches MigrationPlan.schemas"
  - "Shared ledger helper assertMigratedStore + DateExpectation / MigratedStoreExpectation for backfilled values"
  - "Nonisolated seed constants: MigrationFixtures.v2Seed, v3Seed, v4Seed, v1EventName and the V1/legacy value constants"
affects: [12-06 phase gate, phase-17 SchemaV6]

actuals:
  tokens: 10800
  tasks: 2
  commits: 4
plan_head_before: ee3b5843c353ec9ea980693f66c9d3fe1a3b84b6
plan_head_after: 706134dba550be02049e8b861d45bc222bbcad0f

tech-stack:
  added: []
  patterns:
    - "One ledger-wrapped assertion helper for every legacy version; stage backfills are expressed as DateExpectation (.exactly/.near/.within) and a nil uuid (must be distinct)"
    - "Seed values the registry describes live in nonisolated static lets, so the Sendable registry can read them"
    - "Exemptions are written inline per version so their count per file is checkable by grep"

key-files:
  created:
    - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V1V2.swift
    - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V3V4.swift
    - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests.swift
    - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests+Assertions.swift
  modified:
    - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage.swift
    - drinkpulseTests/Domain/Persistence/MigrationFixtures.swift
    - drinkpulseTests/Domain/Persistence/MigrationFixtures+LegacyV2V3.swift
    - drinkpulseTests/Domain/Persistence/MigrationFixtures+V4.swift

key-decisions:
  - "Added dispositionMismatches to the guard: coverageGaps alone cannot catch a lost property hidden behind a wrong disposition (for example dateOfBirth marked .preserved)"
  - "V2-V4 seeds use a female profile and a cider template and linked event: male and beer are the SchemaV2-V4 defaults, so the old seed could not tell a migrated value from a default one"
  - "V2, V3 and V4 seeds are now process-wide nonisolated constants (fixed uuids per process, like V5Seed) so the registries can describe them; no test seeds two stores that must differ in uuid"
  - "V1 backfills are live-side ledger assertions, not exemptions: fresh distinct uuids, event modifiedDate = timestamp, creationDate = consumptionDate, template and profile modifiedDate stamped inside the open window"

patterns-established:
  - "A new shipped schema version adds a VersionCoverage entry, appends it to MigrationPropertyCoverage.all and adds a vNStore test calling assertMigratedStore + expectComplete"

requirements-completed: [FOUND-04]

coverage:
  - id: D1
    description: "A code-seeded store from each of SchemaV1-V4 migrates to the latest schema under the production MigrationPlan with didRecover == false and every live stored property asserted through the ledger"
    requirement: FOUND-04
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests.swift#v1Store_/v2Store_/v3Store_/v4Store_migratesToLatest_withEveryStoredPropertyAccountedFor()"
        status: pass
    human_judgment: false
  - id: D2
    description: "Every stored property of V1-V4 has a disposition (renamed timestamp, dropped V1 name, dropped dateOfBirth), no registry gap in either direction, no disposition the live schema contradicts, and no seeded attribute equal to its default except the registered exemptions (V1: 1, V2-V4: 3 each)"
    requirement: FOUND-04
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests+Assertions.swift#expectComplete (called by all four vN tests)"
        status: pass
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests.swift#dispositionMismatches_reportsDispositionsTheLiveSchemaContradicts()"
        status: pass
    human_judgment: false
  - id: D3
    description: "MigrationPropertyCoverage.all names exactly the MigrationPlan.schemas, in order, with matching identifiers, and each registry builds the same schema as its plan entry"
    requirement: FOUND-04
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests.swift#allShippedSchemas_haveACoverageRegistry()"
        status: pass
    human_judgment: false
  - id: D4
    description: "Pre-existing migration suites stay green after the fixture constant changes; no file under drinkpulse/ changed; no test file over 300 lines; zero build warnings"
    requirement: FOUND-04
    verification:
      - kind: unit
        ref: "MigrationTests, MigrationChainV1Tests, MigrationChainV2V3Tests, MigrationV4ToV5Tests, MigrationSweepTests, MigrationPropertyCoverageTests, MigrationPropertyCoverageGuardTests (32/32 with the legacy suite)"
        status: pass
      - kind: other
        ref: "git diff --exit-code --name-only d29a465a -- drinkpulse/; find drinkpulseTests/Domain/Persistence ... awk '$1 > 300'; GetBuildLog severity warning"
        status: pass
    human_judgment: false

duration: 7min
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 05: V1-V4 property-coverage registries Summary

**Every shipped schema (SchemaV1-V5) now has a D-08 coverage registry. A code-seeded store from each of V1-V4 migrates under the production MigrationPlan with no recovery, and every live stored property is asserted through the ledger. Every source property is dispositioned: `timestamp` is renamed to `consumptionDate`, the V1 event `name` and `dateOfBirth` are dropped. The guard also rejects a disposition the live schema contradicts. Only test files changed. Verified on the iPhone 18 Pro iOS 27.2 simulator.**

## Performance

- **Duration:** about 7 min
- **Started:** 2026-12-07T11:11:52Z
- **Completed:** 2026-12-07T11:18:33Z
- **Tasks:** 2 (both complete)
- **Files:** 4 created, 4 modified (none under `drinkpulse/`)

## Accomplishments

- **Registries:**
  - `VersionCoverage.v1`: 32 stored properties (13 + 9 + 10). `timestamp` is `.renamed(to: "consumptionDate")`. The event `name` and `dateOfBirth` are `.dropped`. The only exemption is `UserProfile.id`.
  - `.v2`: 36 properties (14 + 11 + 11). `timestamp` is renamed and `dateOfBirth` dropped. 3 exemptions.
  - `.v3`: 37 properties (15 + 11 + 11). `dateOfBirth` dropped. 3 exemptions.
  - `.v4`: 38 properties (16 + 11 + 11). `dateOfBirth` dropped. 3 exemptions.
  - `MigrationPropertyCoverage.all` is `[.v1, .v2, .v3, .v4, .v5]`.
- **`allShippedSchemas_haveACoverageRegistry`** checks three things against `MigrationPlan.schemas`: the names, the identifiers, and each registry's stored properties. A missing, extra or reordered version fails it.
- **`assertMigratedStore`** asserts every live stored property inside `ledger.check`. For a V1 source it checks the backfills from `MigrationChainV1Tests`:
  - every event and the template get a fresh, distinct uuid;
  - each event's `modifiedDate` equals its timestamp, and `creationDate` equals `consumptionDate`;
  - the template and profile `modifiedDate` fall inside the open window;
  - `healthKitUUID` is nil for V1-V3. For V4 it is the seeded UUID on the linked event only.
- **`dispositionMismatches`** (new) reports three contradictions: a `.preserved` property the live entity lacks, a `.renamed` property whose target is missing or whose source is still live, and a `.dropped` property that is still live.
- **Final scoped run** through Xcode MCP `RunSomeTests`: 32/32 passed, with counts from the xcresult `Test-drinkpulse-2026.12.07_12-17-58-+0100.xcresult`. The eight suites were `MigrationPropertyCoverageLegacyTests` (6), `MigrationPropertyCoverageTests`, `MigrationPropertyCoverageGuardTests`, `MigrationTests`, `MigrationChainV1Tests`, `MigrationChainV2V3Tests`, `MigrationV4ToV5Tests` and `MigrationSweepTests`. `GetBuildLog` reported 0 warnings.

## Task Commits

1. **Task 1 (tracer): V4 registry and ledger test.** `94ab8c4a` is the RED test commit and `6f339a50` the GREEN feat commit. Tracer gate (end-of-phase mode, automated verify only): the verify run was repeated after the commit and passed 5/5 before expansion.
2. **Task 2: V1, V2 and V3 registries and the registry-list test.** `a247bef0` is the RED test commit and `706134db` the GREEN feat commit.

## Files Created/Modified

- `drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V1V2.swift`: the V1 and V2 registries and the V1 seeded descriptions
- `drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V3V4.swift`: the V3 and V4 registries, `preserved(_:plus:)`, `legacySeededDescriptions` and `V4Expectation.legacy`
- `drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests.swift`: six tests and the per-version expectation factories
- `drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests+Assertions.swift`: `DateExpectation`, `MigratedStoreExpectation`, `assertMigratedStore` and `expectComplete`
- `drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage.swift`: `dispositionMismatches`, the full `all` list and the header comment
- `drinkpulseTests/Domain/Persistence/MigrationFixtures.swift`: V1 constants made nonisolated, plus `v1EventName`
- `drinkpulseTests/Domain/Persistence/MigrationFixtures+LegacyV2V3.swift`: legacy constants made nonisolated and changed to non-default values; `v2Seed` and `v3Seed`
- `drinkpulseTests/Domain/Persistence/MigrationFixtures+V4.swift`: `v4Seed`

## Apple API sources

Checked through Xcode MCP `DocumentationSearch` on 2026-12-07:
- `SchemaProperty` `name` and `originalName` (`/documentation/SwiftData/SchemaProperty#Instance-Properties`). `originalName` is the mechanism behind the V3 `@Attribute(originalName: "timestamp")` rename. `dispositionMismatches` checks the rename by name presence only, because the documentation does not say what `originalName` holds for a property that was never renamed.
- `Schema.Entity.storedProperties` (`/documentation/SwiftData/Schema/Entity#Managing-properties`) and `Schema.Attribute.defaultValue` (`/documentation/SwiftData/Schema/Attribute/defaultValue`). Both are used unchanged from plan 12-02.
- `SchemaMigrationPlan.schemas` and `VersionedSchema.versionIdentifier`, with `Schema.Version` `major`, `minor` and `patch`.

## Decisions Made

See `key-decisions` in the frontmatter.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing critical] Added a disposition-consistency check**
- **Found during:** Task 1
- **Issue:** `coverageGaps` only checks that every source property has *some* disposition. A wrong disposition could still hide data loss, for example `dateOfBirth: .preserved` or a rename to a property that is not live. This is threat T-12-14.
- **Fix:** Added `MigrationPropertyCoverage.dispositionMismatches(for:liveSchema:)` and called it from `expectComplete` for every legacy version. A negative test covers all three mismatch kinds.
- **Files modified:** `MigrationPropertyCoverage.swift`, `MigrationPropertyCoverageLegacyTests.swift`, `MigrationPropertyCoverageLegacyTests+Assertions.swift`
- **Commits:** `94ab8c4a` (RED), `6f339a50` (GREEN)

**2. [Rule 3 - Blocking] Seed values made nonisolated**
- **Found during:** Task 1
- **Issue:** The Sendable `VersionCoverage` static registries cannot read constants on the `@MainActor` `MigrationFixtures`. The V2-V4 seeds also drew their uuids and dates inside the seed function, so the registry could not describe them.
- **Fix:** The values are now `nonisolated static let` constants (`v2Seed`, `v3Seed`, `v4Seed`, the V1 and legacy value constants, and `v1EventName`), and the seed functions read them.
- **Effect:** uuids are now fixed for the process instead of fresh on each seed call. The pre-existing suites still pass 32/32.
- **Commits:** `6f339a50`, `706134db`

**3. [Plan step 4] Non-default constants changed**
- Three V2-V4 seed values equalled their SchemaV2-V4 defaults: the profile `biologicalSex .male`, the template category `.beer`, and the linked event category `.beer`.
- They are now `.female`, `"Dry Cider"` with `.cider`, and `.cider` with the icon "🍎".
- A mutation run that put back `.male` and the beer template proved the guard catches them: it reported `default-valued: DrinkTemplate.category = beer` and `default-valued: UserProfile.biologicalSex = male`. The mutation was reverted before the commit.
- No exemption was added.

### Process deviations

**4. [Rule 3 - Blocking] The RED-evidence classifier cannot read Xcode MCP output** (same as 12-01 and 12-02)
- The project rules forbid `xcodebuild` on the main checkout, so RED was assessed by hand from the MCP `RunSomeTests` results and the xcresult.
- The records are in `.gsd/tdd-evidence/12-05/task{1,2}-red.json`, which is git-ignored.

**Total deviations:** 1 missing-critical, 1 blocking fix, 1 planned constant change, 1 process deviation. **Impact:** the guard is stricter than planned. There is no scope creep outside the test target.

## TDD Gate Compliance

- **Task 1 RED (`94ab8c4a`)**, xcresult `Test-drinkpulse-2026.12.07_12-13-45-+0100.xcresult`:
  - `v4Store_migratesToLatest_withEveryStoredPropertyAccountedFor()` failed only at Assertions.swift:88 (38 `unregistered:`) and :92 (36 `unseeded:`). `didRecover`, the counts, the ledger gaps and every value assertion passed.
  - `dispositionMismatches_reportsDispositionsTheLiveSchemaContradicts()` failed at :43, because the stub returned `[]`.
  - Semantic assessment: valid RED for the intended reason.
- **Task 1 GREEN (`6f339a50`):** 9/9 passed across LegacyTests, PropertyCoverageTests, V4ToV5Tests and ChainV2V3Tests.
- **Task 2 RED (`a247bef0`)**, xcresult `Test-drinkpulse-2026.12.07_12-16-44-+0100.xcresult`:
  - The v1, v2 and v3 tests failed only on registry gaps (32, 36 and 37 `unregistered:`) and `unseeded:` lines. Every V1 backfill assertion already passed.
  - `allShippedSchemas_haveACoverageRegistry()` failed at :78, :79 and :84, because the registry list was `[SchemaV4, SchemaV5]`.
  - Semantic assessment: valid RED.
- **Task 2 GREEN (`706134db`):** 32/32 across the eight suites.
- No refactor commit was needed.
- Machine classifier: not run, because the MCP reporter format is unsupported. This is flagged for the end-of-phase TDD review.

## Issues Encountered

None. No property was lost in migration, so there is no finding to report to the owner.

## Known Stubs

None.

## Threat Flags

None. No new surface beyond the plan's threat model:
- T-12-14: dispositions are now checked in both directions against the frozen schemas and against the live schema. The `because:` counts are 4 (V1V2) and 6 (V3V4).
- T-12-15: only synthetic constants changed, and every pre-existing migration suite was re-run and passed.

## User Setup Required

None. No external service configuration is required.

## Next Phase Readiness

- FOUND-04 is complete. Identifier order comes from 12-02. A fixture from every shipped version (V1-V5) now migrates with every stored property accounted for, enforced by enumeration.
- Phase 17 (SchemaV6) needs four additions: a `VersionCoverage.v6`, an entry in `all`, a `seedV6Store`, and a `v5Store` legacy test that retargets `seedV5Store` to frozen snapshot types.
- Full suite: not started (AGENTS.md). Recommendation: not after this plan. Only test-target files changed, and the eight migration suites cover them. Propose the full suite at Phase 12 close (plan 12-06), and let the owner decide.

## Self-Check: PASSED

- All 4 created files and all 4 modified files exist.
- Commits 94ab8c4a, 6f339a50, a247bef0 and 706134db are ancestors of HEAD.
- Acceptance checks:
  - `static let v4` appears once.
  - `"dateOfBirth": .dropped` appears in V3V4 for V3 and for V4 (2 occurrences, at least 1 required).
  - `renamed(to: "consumptionDate")` appears exactly 2 times in V1V2.
  - `"name": .dropped` appears exactly once.
  - `because:` appears exactly 4 times in V1V2 and 6 times in V3V4.
  - `[.v1, .v2, .v3, .v4, .v5]` is present.
  - There is no `drinkpulse/` diff and no untracked file under `drinkpulse/` (since d29a465a).
  - No Persistence test file is over 300 lines.
- Plan verification: the scoped run passed 32/32 with 0 build warnings.

---
*Phase: 12-test-foundation-and-error-characterization*
*Completed: 2026-12-07*
