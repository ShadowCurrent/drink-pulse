---
phase: 12-test-foundation-and-error-characterization
plan: 02
subsystem: testing
tags: [swiftdata, swift-testing, migration, schema-versioning, coverage-guard, fixtures]

requires:
  - phase: 11
    provides: "Shipped SchemaV1..V5 and MigrationPlan (V5 points at the live classes)"
provides:
  - "D-08 coverage guard: PropertyDisposition, NonDefaultExemption, VersionCoverage, PropertyAssertionLedger, MigrationPropertyCoverage (all, coverageGaps, nonDefaultViolations, ledgerGaps, describeUnwrapped)"
  - "VersionCoverage.v5 registry: all 37 V5 stored properties .preserved, exactly 3 non-default exemptions"
  - "V5Seed, V5Expectation and MigrationFixtures.seedV5Store(at:) with a non-default value for every V5 attribute"
  - "MigrationPlanShape.identifierViolations / stageEndpoints and MigrationPlanTests (identifier order, stage chain, live models last)"
affects: [12-05 V1-V4 registries, 12-06 phase gate, phase-17 SchemaV6]

actuals:
  tokens: 7900
  tasks: 3
  commits: 6
plan_head_before: c776aa98273af4fa5935e0b0d3460a314624a3be
plan_head_after: a9c3af28e03c88f20971d5d96c192ddfa7b2f393

tech-stack:
  added: []
  patterns:
    - "Ledger-wrapped assertions: every after-migration #expect runs inside ledger.check(entity, property), and ledgerGaps compares the ledger to the live schema in both directions"
    - "Registry keyed by source-version stored property name; exemptions stay registered and asserted"
    - "Seed constants in a nonisolated V5Seed enum so the Sendable registry can describe them"

key-files:
  created:
    - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage.swift
    - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V5.swift
    - drinkpulseTests/Domain/Persistence/MigrationFixtures+V5.swift
    - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageTests.swift
    - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageGuardTests.swift
    - drinkpulseTests/Domain/Persistence/MigrationPlanTests.swift
  modified: []

key-decisions:
  - "VersionCoverage stores makeSchema as a @Sendable closure instead of a schema metatype, so no nonisolated(unsafe) is needed"
  - "nonDefaultViolations also reports an attribute with no seeded description as 'unseeded', so a new attribute fails the guard even before its seed is written"
  - "MigrationPlanShape.stageEndpoints returns an optional tuple: a future MigrationStage case records an Issue and returns nil instead of a fabricated endpoint"
  - "Identifier order is compared on the (major, minor, patch) tuple, not on Schema.Version's Comparable conformance"

patterns-established:
  - "A coverage-guard negative test alters a local copy of VersionCoverage.v5 and never the shared static"
  - "The seedV5Store comment names the Phase 17 retarget to frozen SchemaV5 snapshot types"

requirements-completed: [FOUND-04]

coverage:
  - id: D1
    description: "A code-seeded V5 store reopens under the production MigrationPlan with didRecover == false, and every one of its 37 stored properties is registered, seeded non-default (or exempt) and asserted through the ledger"
    requirement: FOUND-04
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageTests.swift#v5Store_reopensUnderPlan_withEveryStoredPropertyAsserted()"
        status: pass
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/MigrationV4ToV5Tests.swift (2 tests, regression)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The guard reports an unregistered property, a phantom entry, a default-valued seed, a never-checked live property and a checked name the schema lacks; describeUnwrapped removes every Optional layer"
    requirement: FOUND-04
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageGuardTests.swift (6 tests)"
        status: pass
    human_judgment: false
  - id: D3
    description: "MigrationPlan identifiers are unique and strictly increasing; injected duplicate and decreasing lists are reported; stage i goes from schemas[i] to schemas[i + 1]; the last schema's models are the live types"
    requirement: FOUND-04
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/MigrationPlanTests.swift (6 tests)"
        status: pass
    human_judgment: false
  - id: D4
    description: "No file under drinkpulse/ changed; no test file over 300 lines; zero build warnings"
    requirement: FOUND-04
    verification:
      - kind: other
        ref: "git diff --exit-code --name-only d29a465a -- drinkpulse/ && test -z \"$(git ls-files --others --exclude-standard -- drinkpulse/)\"; find ... | awk '$1 > 300'; GetBuildLog severity warning"
        status: pass
    human_judgment: false

duration: 5min
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 02: V5 property-coverage guard and MigrationPlan structure Summary

**A two-way D-08 coverage guard (registry, ledger and non-default check), proven on a code-seeded V5 store that migrates under the production plan with all 37 stored properties asserted. Also pure MigrationPlan shape checks that catch repeated or decreasing version identifiers. All work is in `drinkpulseTests/` and was verified on the iPhone 18 Pro iOS 27.2 simulator.**

## Performance

- **Duration:** about 5 min
- **Started:** 2026-12-07T10:42:38Z
- **Completed:** 2026-12-07T10:47:23Z
- **Tasks:** 3 (all complete)
- **Files created:** 6 (0 modified, none under `drinkpulse/`)

## Accomplishments

- `MigrationPropertyCoverage.coverageGaps` reports problems in both directions: "unregistered" when the schema has a property the registry lacks, and "phantom" when the registry names a property the schema lacks. `nonDefaultViolations` compares seeded descriptions with `Schema.Attribute.defaultValue` after unwrapping every Optional layer. It skips relationships and the three exemptions, and reports any attribute that has no seed. `ledgerGaps` reports a live stored property that was never asserted, and a checked name that the live schema does not have.
- `VersionCoverage.v5` registers all 37 V5 stored properties as `.preserved`: ConsumptionEvent 16, DrinkTemplate 11, UserProfile 10. It has exactly three non-default exemptions: `UserProfile.id` and the two `uuid` properties, each with a stated reason.
- `seedV5Store(at:)` seeds one profile, one template and two events through `Schema(versionedSchema: SchemaV5.self)`. The linked event has every optional set and a `healthKitUUID`. The plain event has no optionals and no template. Every attribute of the linked event, the template and the profile differs from its default.
- `MigrationPlanTests` (6 tests) proves:
  - Identifiers are unique and strictly increasing; a repeated neighbour is reported as a duplicate, not merged, and a decrease is reported.
  - The stage chain follows the schema order.
  - The last schema's models are exactly `DrinkTemplate`, `ConsumptionEvent` and `UserProfile`.
  - None of this needed an edit to `MigrationPlan`.
- Final scoped run on the iPhone 18 Pro iOS 27.2 simulator, through Xcode MCP `RunSomeTests`: `MigrationPropertyCoverageTests`, `MigrationPropertyCoverageGuardTests`, `MigrationPlanTests` and `MigrationV4ToV5Tests` passed 15/15 (counts from the xcresult). `GetBuildLog` reports 0 warnings.

## Task Commits

1. **Task 1 (tracer): V5 fixture with every stored property asserted:** `808305c6` (test, RED), `2c48ea0c` (feat, GREEN). The tracer gate (end-of-phase mode, automated verify only) was re-run and passed before expansion.
2. **Task 2: Guard negative tests:** `a3856132` (test), then `a9c3af28` (fix, warning removal; see Deviations).
3. **Task 3: MigrationPlanTests:** `22c744aa` (test, RED), `707910de` (feat, GREEN).

## Files Created/Modified

- `drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage.swift`: guard types and functions
- `drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V5.swift`: V5 registry, exemptions, seeded descriptions
- `drinkpulseTests/Domain/Persistence/MigrationFixtures+V5.swift`: `V5Expectation`, `V5Seed`, `seedV5Store(at:)` (with the Phase 17 retarget note)
- `drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageTests.swift`: migrate-and-assert-every-property test
- `drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageGuardTests.swift`: 6 negative tests
- `drinkpulseTests/Domain/Persistence/MigrationPlanTests.swift`: `MigrationPlanShape` and 6 plan tests

## Apple API sources

Checked through Xcode MCP `DocumentationSearch` on 2026-12-07, and confirmed against the iOS 27.2 SDK `SwiftData.swiftinterface`:
- `Schema.Attribute.defaultValue: Any?` (`/documentation/SwiftData/Schema/Attribute/defaultValue`). In the interface, `Schema.CompositeAttribute` subclasses `Schema.Attribute` (line 1130), so enum-typed properties pass the `as? Schema.Attribute` cast. `Schema.Relationship` is a separate class (line 1144), so the cast skips it.
- `Schema.Entity.storedProperties` and `storedPropertiesByName` (`/documentation/SwiftData/Schema/Entity#Managing-properties`).
- `MigrationStage.lightweight(fromVersion:toVersion:)` and `.custom(fromVersion:toVersion:willMigrate:didMigrate:)` (`/documentation/SwiftData/MigrationStage#Migration-stages`). The interface (line 855) declares the enum without `@frozen`, so `@unknown default` is valid and compiles without a warning.
- `Schema.Version` `major`, `minor`, `patch` (`/documentation/SwiftData/Schema/Version-swift.struct`). The interface declares `Comparable` (line 897), but the DocC page does not list it, so the plan's tuple comparison was kept.
- `SchemaMigrationPlan.schemas` / `stages`; `VersionedSchema.versionIdentifier` / `models`.

## Decisions Made

See `key-decisions` in the frontmatter. In short:
- Registry entries are keyed by the source-version property name.
- Exempt properties are still asserted after migration; only the non-default check skips them.
- `unseeded` counts as a violation, so a new attribute fails the guard until its seed is written.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Two implicit-coercion warnings in the guard test**
- **Found during:** Task 3 verification (`GetBuildLog` severity warning)
- **Issue:** In `describeUnwrapped_removesEveryOptionalLayer`, passing a `Double??` to `Any?` produced "Expression implicitly coerced from 'Double??' to 'Any?'" (2 warnings). The project gate requires zero warnings.
- **Fix:** Explicit `Double??.some(...) as Any?`, which keeps both Optional layers.
- **Files modified:** `drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageGuardTests.swift`
- **Verification:** the scoped run passed 15/15, and `GetBuildLog` reports 0 warnings.
- **Commit:** `a9c3af28`

### Signature adjustment

- `MigrationPlanShape.stageEndpoints(_:)` returns `(from:to:)?` rather than a plain tuple. The `@unknown default` branch records an Issue and has no real endpoint to return.

### Process deviations

**2. [Rule 3 - Blocking] The RED-evidence classifier cannot read Xcode MCP output** (same as 12-01)
- The project rules forbid `xcodebuild` on the main checkout, so RED was assessed by hand from the MCP `RunSomeTests` results and xcresult. The records are in `.gsd/tdd-evidence/12-02/task{1,2,3}-red.json` (git-ignored). A ledger entry was appended to `.planning/WINDOWS.md` (kind `deviation`).

**3. Task 2 had no natural RED**
- The Task 1 tracer had already built the guard helpers, so all 6 guard tests passed on their first run. To show the tests are not vacuous, a mutation run disabled the phantom loop and the Optional unwrapping in `MigrationPropertyCoverage.swift`. The phantom test and the unwrapping test then failed (2 failed, 4 passed). The mutation was reverted before the commit; the committed helper is unchanged.

**Total deviations:** 1 auto-fixed bug (warnings), 1 signature adjustment, 2 process deviations. **Impact:** none on the delivered behaviour. All acceptance criteria pass.

## TDD Gate Compliance

- **Task 1 RED (`808305c6`):** `v5Store_reopensUnderPlan_withEveryStoredPropertyAsserted()` ran and failed only on the registry assertions.
  - Line 46: `gaps.isEmpty` was false, with 37 `unregistered:` lines.
  - Line 48: 35 `unseeded:` lines.
  - `didRecover`, the record counts and every ledger-wrapped value assertion passed.
  - Semantic assessment: valid RED for the intended reason.
- **Task 1 GREEN (`2c48ea0c`):** the registry was filled, and the test plus `MigrationV4ToV5Tests` passed 3/3.
- **Task 2 (`a3856132`):** no natural RED (see Deviation 3); mutation evidence was recorded instead.
- **Task 3 RED (`22c744aa`):** the stubbed `identifierViolations` (returning `[]`) and `stageEndpoints` (returning `nil`) made the duplicate, decrease and stage-chain tests fail on their planned assertions (6 tests: 3 failed, 3 passed).
- **Task 3 GREEN (`707910de`):** 6/6 passed.
- No refactor commit was needed.
- Machine classifier status: not run, because the MCP reporter format is unsupported. This is flagged for the end-of-phase TDD review.

## Issues Encountered

None beyond the deviations above.

## Known Stubs

None.

## Threat Flags

None. No new surface beyond the plan's threat model:
- T-12-05: synthetic values only; `defer removeStoreFiles` in the migration test.
- T-12-06: no `drinkpulse/` diff against d29a465a.
- T-12-07: exactly 3 `because:` entries.

## User Setup Required

None. No external service configuration is required.

## Next Phase Readiness

- Plan 12-05 can append V1-V4 entries to `MigrationPropertyCoverage.all`. They should use `.renamed(to:)` and `.dropped` (for example V1 `timestamp`, V1-V4 `dateOfBirth`), and reuse `coverageGaps`, `nonDefaultViolations` and `ledgerGaps` unchanged.
- Phase 17 must retarget `seedV5Store` to the frozen `SchemaV5` snapshot types and add a `VersionCoverage.v6`.
- Full suite: not started (AGENTS.md). Recommendation: not now. This plan only added test-target files, and the scoped run covers them. Propose the full suite at Phase 12 close.

## Self-Check: PASSED

- All 6 created files exist on disk.
- Commits 808305c6, 2c48ea0c, a3856132, 22c744aa, 707910de, a9c3af28 are ancestors of HEAD.
- Every acceptance criterion passes:
  - The grep counts for `seedV5Store`, `PropertyAssertionLedger`, `Phase 17`, `identifierViolations` and `MigrationPlan.stages` are each 1.
  - `because:` appears exactly 3 times, and the guard test has 6 `@Test`.
  - There is no `drinkpulse/` diff and no untracked file under `drinkpulse/`.
  - No Persistence test file is over 300 lines.
- Plan verification: the scoped run passed 15/15 with 0 build warnings.

---
*Phase: 12-test-foundation-and-error-characterization*
*Completed: 2026-12-07*
