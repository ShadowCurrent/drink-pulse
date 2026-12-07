---
phase: 12-test-foundation-and-error-characterization
plan: 04
subsystem: testing
tags: [swiftdata, schema, golden-hash, migration-safety, swift-testing, sqlite3]

requires:
  - phase: 12-01
    provides: "StoreMetadataReader.read(at:) for Z_METADATA; MigrationFixtures.makeTempStoreURL / removeStoreFiles"
provides:
  - "SchemaFingerprint.structural(of:) canonical text and SchemaFingerprint.store(for:)"
  - "GoldenSchemaRow, FreshSchemaFingerprint (pasteableEntry), GoldenVerdict, GoldenSchemaCheck (evaluate / message)"
  - "GoldenSchemaTable with hand-pasted rows for SchemaV1 to SchemaV5 (V5 = live classes)"
  - "SchemaGoldenHashTests: every MigrationPlan schema checked, distinct digests, one row per schema"
  - "GoldenSchemaVerdictTests: 10 negative/positive tests on injected rows"
affects: [phase-14 store classifier (known-schema digests), phase-17 SchemaV6 freeze, 12-06 scoped gate]

actuals:
  tokens: 12310
  tasks: 3
  commits: 5
plan_head_before: f6c2000c791fb77a89b3e52335e0690acae74150
plan_head_after: 4d2f7de37f5e7a9a8f390e8e13a35d89528de42b

tech-stack:
  added: []
  patterns:
    - "Two-fingerprint golden guard: canonical structural text (exact String equality) plus Z_METADATA hashes and digest"
    - "Golden rows are Swift constants pasted from the failure message; the test never writes them"
    - "Verdict logic is a pure function tested on injected rows, so no real schema is amended to prove the guard"

key-files:
  created:
    - drinkpulseTests/Domain/Persistence/SchemaFingerprint.swift
    - drinkpulseTests/Domain/Persistence/GoldenSchemaVerdict.swift
    - drinkpulseTests/Domain/Persistence/GoldenSchemaTable.swift
    - drinkpulseTests/Domain/Persistence/GoldenSchemaTable+V4V5.swift
    - drinkpulseTests/Domain/Persistence/SchemaGoldenHashTests.swift
    - drinkpulseTests/Domain/Persistence/GoldenSchemaVerdictTests.swift
  modified: []

key-decisions:
  - "Golden table stores the full canonical structural text (not a hash of it), so an AMENDED failure names the changed lines"
  - "Structural text uses only public Schema API fields from RESEARCH Pattern 1; default values, relationship value types, seeded hashes and encoder output are excluded; relationship originalName reads back as the property name (`orig=template`) and is pinned as measured"
  - "GoldenSchemaRow.identifier is informational only; hashesVersion and frameworkVersion only word the OS-change message (RESEARCH Open Question 2)"
  - "Schema display name is String(describing: versioned), measured as SchemaV1..SchemaV5"
  - "All five measured digests and entity hash prefixes equal RESEARCH (no OS/SwiftData drift since research)"

patterns-established:
  - "Golden failure messages: 'no golden entry for <SchemaVn>; add this entry', '<SchemaVn> structural fingerprint changed -> you AMENDED a shipped schema', '<SchemaVn> store hash changed, structure unchanged -> OS/SwiftData hash change'"
  - "Phase 17 adds a V6 row in a new GoldenSchemaTable+V6.swift appended to rows, without touching existing rows"

requirements-completed: [FOUND-03]

coverage:
  - id: D1
    description: "Every MigrationPlan schema (SchemaV1..SchemaV5, V5 on the live classes) has a golden structural + store row and the fresh fingerprints equal it, deterministically across runs"
    requirement: FOUND-03
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/SchemaGoldenHashTests.swift#everyShippedSchema_matchesGoldenRow()"
        status: pass
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/SchemaGoldenHashTests.swift#goldenTable_hasExactlyOneRowPerShippedSchema()"
        status: pass
    human_judgment: false
  - id: D2
    description: "No two shipped schemas share a store digest (duplicate-checksum crash vector for a future V6)"
    requirement: FOUND-03
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/SchemaGoldenHashTests.swift#shippedSchemas_haveDistinctStoreDigests()"
        status: pass
    human_judgment: false
  - id: D3
    description: "AMENDED vs OS-change vs missing-row verdicts and D-03/D-04 wording, AMENDED precedence, never-regenerate rule, V5 freeze wording"
    requirement: FOUND-03
    verification:
      - kind: unit
        ref: "drinkpulseTests/Domain/Persistence/GoldenSchemaVerdictTests.swift (10 @Test)"
        status: pass
    human_judgment: false
  - id: D4
    description: "Golden table is a Swift constant with no file-writing code; nothing under drinkpulse/ changed"
    requirement: FOUND-03
    verification:
      - kind: other
        ref: "12-04-PLAN Task 3 acceptance greps (FileManager/write(to:/createFile absent; git diff d29a465a -- drinkpulse/ empty)"
        status: pass
    human_judgment: false

duration: 6min
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 04: Golden schema-hash guard Summary

**Every shipped schema (SchemaV1 to SchemaV5, V5 on the live model classes) is now pinned by a canonical structural text plus its `Z_METADATA` entity hashes and digest; an in-place amendment fails with "you AMENDED a shipped schema", an OS-only hash change fails with a distinct "OS/SwiftData hash change" message, and a missing row prints a ready-to-paste entry.**

## Performance

- **Duration:** 6 min
- **Started:** 2026-12-07T11:02:42Z
- **Completed:** 2026-12-07T11:08:37Z
- **Tasks:** 3 (all complete)
- **Files:** 6 created, 0 modified (none under `drinkpulse/`)

## Accomplishments

- `SchemaFingerprint.structural(of:)`: one line per entity (`unique=` / `index=` sorted) and per stored property sorted by name. Attributes: type (`String(describing:)`), optionality, originalName, hashModifier, isUnique, isTransformable, isCodable, options count, composite sub-attributes. Relationships: destination, delete rule, inverse, to-one, min/max, originalName, hashModifier.
- `SchemaFingerprint.store(for:)`: temp store from `Schema(versionedSchema:)` with no plan, `StoreMetadataReader.read(at:)` inside `withExtendedLifetime(container)`, files removed in `defer`.
- `GoldenSchemaCheck.evaluate`: nil row is `missingRow`; a structural difference is `amended` (takes precedence over any store difference); otherwise a hash or digest difference is `storeHashChanged`; else `match`. `message(...)` follows the owner-accepted shape from 12-CONTEXT. The AMENDED text never contains "regenerate". For the last plan schema it adds "freeze it as a nested snapshot and add the next SchemaV plus a MigrationStage".
- Golden rows for V1 to V5 pasted from the RED runs. Measured digests: V1 `Zq28yPJNlnBT…`, V2 `jnDNw3sNbdmv…`, V3 `J2+LzC5eQl8R…`, V4 `scni1021YgLp…`, V5 `3isGTFHlkNFB…`, all equal to RESEARCH. `hashesVersion` 3 and `frameworkVersion` 1634 for every row.
- Scoped runs (Xcode MCP `RunSomeTests`, iPhone 18 Pro iOS 27.2, active destination confirmed with `XcodeListRunDestinations`; the xcresult lists 13 executed test cases on iPhone 18 Pro 27.2): `SchemaGoldenHashTests` 3/3 and `GoldenSchemaVerdictTests` 10/10, green in two consecutive runs. `XcodeRefreshCodeIssuesInFile`: 0 diagnostics in all six new files; `GetBuildLog` (warning severity): 0 entries.

## Task Commits

1. **Task 1 (tracer): SchemaV1 fingerprinted and pinned**: `0f67356a` (test, RED), `94c5b52c` (feat, GREEN)
2. **Task 2: verdict negative tests**: `31ea4ae3` (test)
3. **Task 3: V2-V5 rows, every schema checked, distinct digests**: `11e00e66` (test, RED), `4d2f7de3` (feat, GREEN)

## TDD evidence (recorded by hand from the MCP result / xcresult)

- Task 1 RED: `schemaV1_matchesGoldenRow` failed with "no golden entry for SchemaV1; add this entry:" plus the entry. GREEN passed in two runs; the RED run produced the same text in a third process, which shows the text is deterministic.
- Task 2: the verdict logic was written in Task 1, as the plan specifies, so the new tests could not fail on the committed code. RED evidence came from a temporary mutation that was never committed: the structural and store checks in `evaluate` were swapped. `structuralAndStoreHashesChanged_isAmended_notStoreHashChanged` then failed 3 expectations: the verdict was `.storeHashChanged` and the message contained "regenerate". The original was restored and the run went 10/10.
- Task 3 RED: `everyShippedSchema_matchesGoldenRow` failed with "no golden entry" for SchemaV2 to SchemaV5. `goldenTable_hasExactlyOneRowPerShippedSchema` failed with `["SchemaV1"]` against five names. `shippedSchemas_haveDistinctStoreDigests` passed already, because it guards a condition that is true today. GREEN passed 13/13 twice.

## Files Created/Modified

- `drinkpulseTests/Domain/Persistence/SchemaFingerprint.swift`: structural text and store fingerprint
- `drinkpulseTests/Domain/Persistence/GoldenSchemaVerdict.swift`: row/fresh types, verdict, messages, pasteable entry
- `drinkpulseTests/Domain/Persistence/GoldenSchemaTable.swift`: `rows`, `v1toV3` (V1-V3), header and Phase 14/17 notes
- `drinkpulseTests/Domain/Persistence/GoldenSchemaTable+V4V5.swift`: `v4toV5` (V4, V5)
- `drinkpulseTests/Domain/Persistence/SchemaGoldenHashTests.swift`: the three golden checks over `MigrationPlan.schemas`
- `drinkpulseTests/Domain/Persistence/GoldenSchemaVerdictTests.swift`: 10 verdict/message tests

## Apple API sources

Checked through Xcode MCP `DocumentationSearch` on 2026-12-07 and in the iOS 27.2 SDK `SwiftData.swiftinterface`:
- `Schema.Entity`: `storedProperties`, `uniquenessConstraints`, `indices`.
- `SchemaProperty`: `name`, `originalName`, `valueType`, `isOptional`, `isUnique`.
- `Schema.Attribute`: `options`, `hashModifier`, `isTransformable`, `isCodable` (swiftinterface lines 1062-1117).
- `Schema.CompositeAttribute.properties: [Schema.Attribute]` (line 1131).
- `Schema.Relationship`: `destination`, `inverseName`, `minimumModelCount`, `maximumModelCount`, `hashModifier`, `options` (lines 1148-1156), `deleteRule`, `isToOneRelationship`. `DeleteRule` is a `String` raw-value enum (line 1162).

No production API changed. These test-only reads need no availability gate: the deployment target is iOS 27.0.

## Decisions Made

See `key-decisions` in the frontmatter. The plan left these choices to Claude, and all of them can be reversed: the golden row stores the full text, it carries `hashesVersion` and `frameworkVersion` only for wording the message, and the rows are split over two files to stay under 300 lines (173 + 119).

## Deviations from Plan

**1. [TDD - process] Task 2 has no separate GREEN commit**
- **Found during:** Task 2
- **Issue:** The plan puts the whole `GoldenSchemaCheck` implementation in Task 1, so Task 2's tests pass against the committed code. A plain RED step was therefore not possible.
- **Fix:** A temporary, uncommitted precedence-swap mutation proved that the tests catch the defect (see TDD evidence). The tests were committed as `test(12-04)`, and no implementation change was needed.
- **Commit:** `31ea4ae3`

**2. [Scope] A tenth verdict test was added**
- `sameHashesVersion_doesNotClaimAlgorithmChange` is the negative half of the hash-algorithm wording. There are 10 tests against the plan's 8 or more.

**Total deviations:** 2 (process/scope, no code fixes). **Impact:** none on deliverables.

## Known Stubs

None.

## Next Phase Readiness

- Phase 17: freezing V5 as a nested snapshot must keep the V5 row byte-identical (relationship value types are excluded for this reason). V6 is added as a new `GoldenSchemaTable+V6.swift` appended to `rows`.
- Phase 14: the five digests are the candidate known-schema list for the store classifier.
- Ready for 12-05.

## Self-Check: PASSED

- All six created files exist on disk.
- Commits `0f67356a`, `94c5b52c`, `31ea4ae3`, `11e00e66` and `4d2f7de3` are ancestors of HEAD.
- Acceptance greps pass:
  - The AMENDED and OS-change phrases are present.
  - No `hashValue`, `JSONEncoder` or `defaultValue` appears in `SchemaFingerprint.swift`.
  - There are 5 distinct row names.
  - `MigrationPlan.schemas` is used.
  - The table files contain no file-writing code.
  - Nothing under `drinkpulse/` changed since `d29a465a`.
  - No file under `drinkpulseTests/Domain/Persistence` exceeds 300 lines.
