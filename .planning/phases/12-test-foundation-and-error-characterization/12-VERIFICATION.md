---
phase: 12-test-foundation-and-error-characterization
verified: 2026-12-11T13:29:16Z
status: passed
score: 10/10 must-have truths verified (9 VERIFIED, 1 PASSED via owner override)
covered_files: [".claude/context/current-focus.md",".claude/context/open-questions.md",".planning/ROADMAP.md",".planning/phases/12-test-foundation-and-error-characterization/12-01-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-01-SUMMARY.md",".planning/phases/12-test-foundation-and-error-characterization/12-02-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-02-SUMMARY.md",".planning/phases/12-test-foundation-and-error-characterization/12-03-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-03-SUMMARY.md",".planning/phases/12-test-foundation-and-error-characterization/12-04-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-04-SUMMARY.md",".planning/phases/12-test-foundation-and-error-characterization/12-05-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-05-SUMMARY.md",".planning/phases/12-test-foundation-and-error-characterization/12-06-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-06-SUMMARY.md","docs/DEVLOG.md","docs/architecture.md","drinkpulseTests/Domain/Persistence/GoldenSchemaTable+V4V5.swift","drinkpulseTests/Domain/Persistence/GoldenSchemaTable.swift","drinkpulseTests/Domain/Persistence/GoldenSchemaVerdict.swift","drinkpulseTests/Domain/Persistence/GoldenSchemaVerdictTests.swift","drinkpulseTests/Domain/Persistence/MigrationFixtures+LegacyV2V3.swift","drinkpulseTests/Domain/Persistence/MigrationFixtures+V4.swift","drinkpulseTests/Domain/Persistence/MigrationFixtures+V5.swift","drinkpulseTests/Domain/Persistence/MigrationFixtures.swift","drinkpulseTests/Domain/Persistence/MigrationPlanTests.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V1V2.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V3V4.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V5.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageGuardTests.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests+Assertions.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageTests.swift","drinkpulseTests/Domain/Persistence/SchemaFingerprint.swift","drinkpulseTests/Domain/Persistence/SchemaGoldenHashTests.swift","drinkpulseTests/Domain/Persistence/SchemaV99+TestOnly.swift","drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift","drinkpulseTests/Domain/Persistence/StoreErrorShape.swift","drinkpulseTests/Domain/Persistence/StoreErrorShapeTests+Variants.swift","drinkpulseTests/Domain/Persistence/StoreErrorShapeTests.swift","drinkpulseTests/Domain/Persistence/StoreFailureFixture+Open.swift","drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift","drinkpulseTests/Domain/Persistence/StoreFailureFixture.swift","drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift","drinkpulseTests/Domain/Persistence/StoreMetadataReader.swift","drinkpulseTests/Domain/Persistence/StoreMetadataReaderTests.swift","drinkpulseTests/Domain/Persistence/StoreProbeCharacterizationTests.swift"]
covered_digest: "v4:sha256:cc4f39ca0c664f8a9a0e4057492f29bdb55cf3e5acf247843c3973f5a558cc08"
behavior_unverified: 0
overrides_applied: 1
overrides:
  - must_have: "Amending any frozen SchemaVn in place makes the golden-hash test fail for every kind of amendment"
    reason: "Owner-narrowed scope (12-UAT.md test 1, option a, 2026-12-07). The store-digest backstop is accepted for Attribute.defaultValue and relationship valueType, which Apple documents as outside the store version hash. Option identity is encoded by WR-05 (05aba3df). Residual risk: an in-place edit of only a default value in a frozen SchemaVn passes silently (DEVLOG 2026-12-07 16:22)."
    accepted_by: "owner (12-UAT.md test 1)"
    accepted_at: "2026-12-07T15:22:40Z"
re_verification:
  previous_status: human_needed
  previous_score: "8/9 as recorded (table showed 9 VERIFIED and 1 UNCERTAIN of 10 truth rows; the recorded count was an arithmetic slip)"
  gaps_closed:
    - "WR-01 seedNewerThanAppStore now checkpoints its seed store (1be77cb0)"
    - "WR-02 golden diff lines are entity-qualified; a removed line shared by two entities is no longer lost (2c8d1427)"
    - "WR-03 #expect operands are scalars; temp paths no longer reach failure output (4d4b5ebc)"
    - "WR-04 StoreMetadataReader.read throws .step(rc) for non-row results; StoreMetadataReaderTests added (fb2beab6)"
    - "WR-05 structural fingerprint names attribute options; golden table changed token-only (05aba3df)"
    - "Truth 6b human item resolved by owner decision (12-UAT.md, option a)"
    - "12-VALIDATION.md nyquist_compliant frontmatter reconciled (674b30e6)"
  gaps_remaining: []
  regressions: []
deferred:
  - truth: "Golden V5 store digest matches the owner's real device store"
    addressed_in: "Phase 15"
    evidence: "context/open-questions.md item 1: cross-check during Phase 15 device acceptance; ROADMAP Phase 15 owner decision D15 (owner's device snapshot as acceptance fixture). Measured on the simulator only"
  - truth: "Device-only store error rows (unreadable, readOnlyDirectory, sidecar variants, mainWithoutWal) behave the same on a device"
    addressed_in: "Phase 15 (device acceptance)"
    evidence: "context/open-questions.md item 2 (sidecar and permission rows UNVERIFIED on a device); 12-ERROR-SHAPES.md labels each device-only row 'UNVERIFIED on device'. The sidecar rows are not explicitly named under a phase; the Phase 15 placement follows the device-acceptance decision"
coincidental_reliance_items: []
advisory: []
---

# Phase 12: Test foundation and error characterization Verification Report

**Phase Goal:** Every later recovery and schema decision rests on measured iOS 27.2 simulator error shapes and on tests that catch an in-place schema amendment, so the owner's earlier data loss cannot recur unnoticed. Runs first because the classifier (Phase 14) and the SchemaV6 work (Phase 17) both depend on its fixtures and hash guards.
**Verified:** 2026-12-11
**Status:** passed
**Re-verification:** Yes — after code review fixes WR-01..WR-05 and the UAT decision on Truth 6b. Supersedes the 2026-12-07 report (human_needed).

## Goal Achievement

### Observable Truths

| #   | Truth | Status | Evidence |
| --- | ----- | ------ | -------- |
| 1 | Fixture builder produces each of the 8 failure categories; file-level postconditions hold (FOUND-01) | ✓ VERIFIED | `StoreFailureCategory` has the 8 cases (`StoreFailureFixture.swift` line 8). `StoreFailureFixtureTests` (6 `@Test`) covers postconditions. WR-03 changed only `#expect` operands. Passed in the 2026-12-07 unit run (1313/1313, post-WR) and the 2026-12-11 `RunAllTests` |
| 2 | Fixtures self-clean, use distinct UUID directories, cleanup is idempotent, no order dependence (FOUND-01) | ✓ VERIFIED | `StoreFailureFixtureTests` uses `#require(directory)` and asserts the directory is gone after cleanup, including on throw (lines 35-63), distinct directories per build (line 90), and a parameterized `allCases` run. Same test run as Truth 1 |
| 3 | Reader is strictly read-only and leaves file sizes unchanged (FOUND-01, D-01) | ✓ VERIFIED | `StoreMetadataReader.swift` opens with `SQLITE_OPEN_READONLY` at both sites (`probe`, `read`). WR-04 added `sqlite3_busy_timeout` to `read` only, so it adds no write. `StoreProbeCharacterizationTests` (8 `@Test`) pins the D-14 rc values and size checks |
| 4 | Error shapes measured on iOS 27.2 simulator and recorded for the Phase 14 classifier, with a drift message (FOUND-02) | ✓ VERIFIED | `StoreErrorShape.swift` line 48 emits `error shape changed for <label>: review the Phase 14 classifier`. `StoreErrorShapeTests` (1 parameterized over `allCases`) and `StoreErrorShapeTests+Variants` (6) pin each category. `12-ERROR-SHAPES.md` has 0 hits for absolute paths, `localizedDescription` or `CoreSimulator`. Device-only rows carry "UNVERIFIED on device" (8 rows), see Deferred |
| 5 | Golden-hash guard fails on an in-place amendment of a frozen `SchemaVn`; AMENDED message never advises regenerating (FOUND-03, structural path) | ✓ VERIFIED | `SchemaGoldenHashTests.everyShippedSchema_matchesGoldenRow` iterates `MigrationPlan.schemas` (V1..V5; V5 is live). `shippedSchemas_haveDistinctStoreDigests` and `goldenTable_hasExactlyOneRowPerShippedSchema` exist. `GoldenSchemaCheck.amendedMessage` says "Revert; add SchemaV(N+1) + stage" and contains no regenerate instruction. WR-02 entity-qualifies diff lines. Golden tables are Swift constants, and no test writes them |
| 6a | An OS-caused store-hash change is distinguished from an amendment (FOUND-03, SC3 message) | ✓ VERIFIED | `storeHashChangedMessage` prints "OS/SwiftData hash change", asks to treat any `drinkpulse/Domain/` git change as an amendment, and reports hashesVersion and frameworkVersion. `GoldenSchemaVerdictTests` (11 `@Test`) covers each verdict and message |
| 6b | "Amending any frozen SchemaVn in place makes the golden-hash test fail, for every kind of amendment" (FOUND-03) | ✓ PASSED (override) | Owner decision, `12-UAT.md` test 1, option (a): store-digest backstop accepted for `defaultValue` and relationship `valueType`. Apple's documented `versionHash` inputs exclude both, so these edits cannot cause "unknown model version". Option identity is now encoded: `SchemaFingerprint.optionNames` sorts `String(describing:)` of each option (WR-05). Accepted residual risk: a default-only in-place edit of a frozen `SchemaVn` passes silently (DEVLOG 2026-12-07 16:22). Counted as an override, see frontmatter |
| 7 | Migration-plan identifiers are unique and strictly increasing; repeats and decreases fail (FOUND-04) | ✓ VERIFIED | `MigrationPlanShape.identifierViolations` is a pure function (`MigrationPlanTests.swift` line 12) tested with injected duplicate and decreasing lists (6 `@Test`). `MigrationPlan.schemas` is `[V1, V2, V3, V4, V5]` with 4 stages. No production change |
| 8 | A fixture from every shipped schema (V1..V5) migrates to latest with every stored property intact (FOUND-04) | ✓ VERIFIED | `MigrationPropertyCoverageLegacyTests` (6 `@Test`, V1..V4) and `MigrationPropertyCoverageTests` (V5) are present and were in the passing 2026-12-07 and 2026-12-11 runs. Registry guard tests (`MigrationPropertyCoverageGuardTests`, 6) present. No fixture or registry changed by the WR fixes except the golden and diff code |
| 9 | No production code changed, no schema amended, quality gates hold (phase prohibitions) | ✓ VERIFIED | `git diff --name-only d29a465a 9e0478f6 -- drinkpulse/ drinkpulseUITests/` is empty, so phase 12 commits touch no production file. `git diff --stat 9e0478f6 HEAD -- drinkpulse/Domain/Persistence/` is empty. No `SchemaV99` or `PlanV1toV4` under `drinkpulse/`. No Core Data type in `drinkpulseTests/Domain/Persistence`. No `print`, `debugPrint`, `dump` or `NSLog` call there (word-boundary grep). No `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` or `PLACEHOLDER` in the phase test files. No `.swift` file in the three targets exceeds 300 lines. Zero-warning build relies on the recorded `BuildProject` result in 12-REVIEW-FIX.md |

**Score:** 10/10 truths verified (9 VERIFIED, 1 PASSED via override). Zero FAILED, zero UNCERTAIN, zero PRESENT_BEHAVIOR_UNVERIFIED.

### Score correction

The previous report read "8/9". Its table had 9 VERIFIED rows and 1 UNCERTAIN row, so the count was 9/10 before 6b was resolved. The corrected count is 10/10 with the override.

### Test evidence (recorded, not re-run)

Per the owner's instruction, no `xcodebuild test`, `RunAllTests` or full-suite run was started by this verifier. Evidence is static code inspection plus these recorded results:

| Run | Scope | Result | Source |
| --- | ----- | ------ | ------ |
| 2026-12-07, after WR-01..WR-05 | `drinkpulseTests`, iPhone 18 Pro, iOS 27.2 (unit target only, owner choice) | 1313/1313 passed, 0 failed | `docs/DEVLOG.md` 2026-12-07 13:40 |
| 2026-12-11 01:10 | `RunAllTests` (Phase 13 closeout), iPhone 18 Pro, iOS 27.2 | 1557 passed, 0 failed, 16 skipped (opt-in accessibility audit); includes every phase-12 persistence suite | `docs/DEVLOG.md` 2026-12-11 01:10; `.planning/STATE.md` line 221 |

The 2026-12-11 run was recorded as the Phase 13 closeout, not as a phase 12 gate. It is still valid evidence here: it is a full run on the same simulator, after the WR fixes, and it includes the phase 12 suites.

### Deferred Items

| # | Item | Addressed In | Evidence |
|---|------|-------------|----------|
| 1 | Golden V5 store digest cross-checked against the owner's real device store | Phase 15 | `.claude/context/open-questions.md` item 1 (cross-check during Phase 15 device acceptance). Measured on the simulator only |
| 2 | Device behaviour of device-only store rows (unreadable, readOnlyDirectory, sidecar variants, mainWithoutWal) | Phase 15 (device acceptance) | `open-questions.md` item 2; `12-ERROR-SHAPES.md` "UNVERIFIED on device" rows. Phase 15 placement follows the device-acceptance decision, not a named success criterion |

These do not affect status (Step 9b).

### Required Artifacts

All declared artifacts from the six PLAN files exist and carry their expected content: the fixture builder, metadata reader, SchemaV99 (test target only), error-shape helper and variants, fingerprint, golden verdict and tables, migration-coverage registries and fixtures, `MigrationPlanTests`, `StoreMetadataReaderTests` (new in WR-04), `12-ERROR-SHAPES.md`, `docs/architecture.md`, and `docs/DEVLOG.md`. No stubs found. Level 4 (data-flow) does not apply: test-only phase.

### Key Link Verification

| From | To | Via | Status |
|------|----|-----|--------|
| `StoreFailureFixture+Open.swift` | `MigrationPlan.swift` | `migrationPlan: MigrationPlan.self` | WIRED |
| `StoreFailureFixture+Recipes.swift` | `SchemaV99+TestOnly.swift` | `Schema(SchemaV99.models)` (`seedNewerThanAppStore`, now checkpointed by WR-01) | WIRED |
| `SchemaFingerprint.swift` | `StoreMetadataReader.swift` | `read(at:)` while container alive | WIRED |
| `SchemaGoldenHashTests.swift` | `MigrationPlan.swift` | iterates `MigrationPlan.schemas` | WIRED |
| `MigrationPropertyCoverageLegacyTests.swift` | `MigrationFixtures.swift` | `seedV1Store`..`seedV4Store` | WIRED |
| `StoreProbeCharacterizationTests.swift` | `StoreMetadataReader.swift` | `probe(at:sql:)` | WIRED |
| `StoreErrorShapeTests.swift` | `StoreFailureFixture+Open.swift` | `open(_:) -> OpenOutcome` | WIRED |
| `docs/architecture.md` | `12-ERROR-SHAPES.md` | relative link | WIRED |

### Requirements Coverage

PLAN frontmatter declares FOUND-01 (12-01, 12-03, 12-06), FOUND-02 (12-03, 12-06), FOUND-03 (12-04, 12-06) and FOUND-04 (12-02, 12-05, 12-06). That union equals the four IDs. `REQUIREMENTS.md` maps only FOUND-01..04 to Phase 12 (traceability lines 87-90), so there are no orphans and no unaccounted IDs.

| Requirement | Source Plans | Description | Status | Evidence |
| ----------- | ------------ | ----------- | ------ | -------- |
| FOUND-01 | 12-01, 12-03, 12-06 | Fixtures for all 8 failure categories | SATISFIED | Truths 1, 2, 3 |
| FOUND-02 | 12-03, 12-06 | Characterization on iOS 27.2 simulator records the real error per fixture | SATISFIED | Truth 4; `12-ERROR-SHAPES.md` |
| FOUND-03 | 12-04, 12-06 | Golden-hash test fails on in-place amendment; message separates OS change from amendment | SATISFIED | Truths 5, 6a, 6b (owner-accepted scope) |
| FOUND-04 | 12-02, 12-05, 12-06 | Identifier uniqueness/order; every shipped version migrates with properties intact | SATISFIED | Truths 7, 8 |

### Anti-Patterns and Carried-Forward Items

| File | Line | Pattern | Severity | Status |
|------|------|---------|----------|--------|
| `12-REVIEW.md` WR-01..WR-05 | - | Code-review warnings | Warning | FIXED (`12-REVIEW-FIX.md`, `12-REVIEW-DISPOSITION.md`); verified in code |
| `12-REVIEW.md` IN-01 | - | Unremoved temp store in `StoreBootstrapTests` | Info | Open (out of `--fix` scope). Test hygiene only |
| `12-REVIEW.md` IN-02 | - | File handles leak on the throw path in `StoreProbeCharacterizationTests` | Info | Open. Short-lived test process |
| `12-REVIEW.md` IN-03 | - | `fileSize` swallows attribute errors in `StoreFailureFixture+Recipes` | Info | Open. WAL wait can end early in a rare case |
| `12-REVIEW.md` IN-04 | - | Live-container size comparison in `StoreProbeCharacterizationTests` | Info | Open. Possible timing flake |
| `12-VALIDATION.md` | frontmatter | `nyquist_compliant` inconsistency | Warning | RESOLVED (`674b30e6`, `nyquist_compliant: true`) |
| `.planning/ROADMAP.md` | 73 | Phase 12 checkbox still `[ ]` | Info | Orchestrator item. Not modified by this verifier (per instruction) |

IN-01..IN-04 do not block the phase goal. They are recorded here as carried-forward info items. None is a debt marker (no TBD/FIXME/XXX).

### Human Verification Required

None outstanding. The single human item from the 2026-12-07 report (Truth 6b scope) was resolved by the owner in `12-UAT.md` (status complete, 1/1 passed, option a) and recorded as an override above. Code does not contradict that decision: option identity is encoded by WR-05.

### Gaps Summary

No gaps. Every must-have truth is VERIFIED or PASSED via owner override. The two deferred device items go to Phase 15 and do not affect status. The four requirement IDs are all satisfied.

Points for the orchestrator (not verifier actions):
- Tick Phase 12 in `.planning/ROADMAP.md` (line 73). This verifier did not modify ROADMAP or STATE.
- The WR-02 and WR-05 golden edits were checked: the normalized diff of `05aba3df` on both golden table files is identical once `opts=` tokens are removed, so only option tokens changed.

---

_Verified: 2026-12-11_
_Verifier: Claude (gsd-verifier)_
