---
phase: 12-test-foundation-and-error-characterization
verified: 2026-12-07T13:00:00Z
status: human_needed
score: 8/9 must-have truths verified (1 uncertain, routed to human decision)
covered_files: [".claude/context/current-focus.md",".claude/context/open-questions.md",".planning/ROADMAP.md",".planning/phases/12-test-foundation-and-error-characterization/12-01-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-01-SUMMARY.md",".planning/phases/12-test-foundation-and-error-characterization/12-02-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-02-SUMMARY.md",".planning/phases/12-test-foundation-and-error-characterization/12-03-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-03-SUMMARY.md",".planning/phases/12-test-foundation-and-error-characterization/12-04-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-04-SUMMARY.md",".planning/phases/12-test-foundation-and-error-characterization/12-05-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-05-SUMMARY.md",".planning/phases/12-test-foundation-and-error-characterization/12-06-PLAN.md",".planning/phases/12-test-foundation-and-error-characterization/12-06-SUMMARY.md","docs/DEVLOG.md","docs/architecture.md","drinkpulseTests/Domain/Persistence/GoldenSchemaTable+V4V5.swift","drinkpulseTests/Domain/Persistence/GoldenSchemaTable.swift","drinkpulseTests/Domain/Persistence/GoldenSchemaVerdict.swift","drinkpulseTests/Domain/Persistence/GoldenSchemaVerdictTests.swift","drinkpulseTests/Domain/Persistence/MigrationFixtures+LegacyV2V3.swift","drinkpulseTests/Domain/Persistence/MigrationFixtures+V4.swift","drinkpulseTests/Domain/Persistence/MigrationFixtures+V5.swift","drinkpulseTests/Domain/Persistence/MigrationFixtures.swift","drinkpulseTests/Domain/Persistence/MigrationPlanTests.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V1V2.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V3V4.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V5.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageGuardTests.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests+Assertions.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests.swift","drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageTests.swift","drinkpulseTests/Domain/Persistence/SchemaFingerprint.swift","drinkpulseTests/Domain/Persistence/SchemaGoldenHashTests.swift","drinkpulseTests/Domain/Persistence/SchemaV99+TestOnly.swift","drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift","drinkpulseTests/Domain/Persistence/StoreErrorShape.swift","drinkpulseTests/Domain/Persistence/StoreErrorShapeTests+Variants.swift","drinkpulseTests/Domain/Persistence/StoreErrorShapeTests.swift","drinkpulseTests/Domain/Persistence/StoreFailureFixture+Open.swift","drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift","drinkpulseTests/Domain/Persistence/StoreFailureFixture.swift","drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift","drinkpulseTests/Domain/Persistence/StoreMetadataReader.swift","drinkpulseTests/Domain/Persistence/StoreProbeCharacterizationTests.swift"]
covered_digest: "v4:sha256:15891693be142d6af1364dae5757906563a45e86b10be1f1f91136251e2d581e"
behavior_unverified: 0
overrides_applied: 0
gaps: []
deferred:
  - truth: "Golden V5 store digest matches the owner's real device store"
    addressed_in: "Phase 15"
    evidence: "12-06-SUMMARY Phase 14/15 inputs; project notes classify the device digest cross-check as manual-only and deferred"
  - truth: "Device-only store error rows (unreadable, readOnlyDirectory, sidecar variants, mainWithoutWal) behave the same on a device"
    addressed_in: "Phase 15"
    evidence: "12-ERROR-SHAPES.md labels each row 'UNVERIFIED on device' with the reason; the phase success criteria name the iOS 27.2 simulator only"
coincidental_reliance_items: []
advisory:
  - finding: "WR-01 to WR-05 and IN-01 to IN-04 from 12-REVIEW.md remain open (disposition 'open', not triaged)"
    category: other
    reason: "Non-blocking code-review warnings; WR-05 is the substance of the FOUND-03 uncertainty and is routed to human_verification below"
    evidence_status: "none provided"
human_verification:
  - test: "Decide the FOUND-03 scope for amendments that the structural fingerprint does not encode (see Truth 6b)"
    expected: "Owner records one of: (a) accept the store-digest backstop as sufficient for option identity, defaults and relationship valueType changes, with the reason in DEVLOG; or (b) request a fix that encodes those properties (WR-05 style), followed by an owner-run golden regeneration after the fix"
    why_human: "Whether Core Data/SwiftData's store digest changes for option, default or relationship-valueType amendments was not measured; the decision needs the owner's risk call"
---

# Phase 12: Test foundation and error characterization Verification Report

**Phase Goal:** Every later recovery and schema decision rests on measured iOS 27.2 simulator error shapes and on tests that catch an in-place schema amendment, so the owner's earlier data loss cannot recur unnoticed. Runs first because the classifier (Phase 14) and the SchemaV6 work (Phase 17) both depend on its fixtures and hash guards.
**Verified:** 2026-12-07
**Status:** human_needed
**Re-verification:** No (initial verification)

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Fixture builder produces each of the 8 failure categories and each file-level postcondition holds (FOUND-01, SC1) | VERIFIED | `StoreFailureFixtureTests/fixture_meetsItsPostcondition(category:)` passed for garbage, empty, truncated, unreadable, readOnlyDirectory, unknownModelVersion, storeNewerThanApp, mainWithoutWal (scoped run 2026-12-07 12:41, 100/100). Every category is also opened by `StoreErrorShapeTests/openingFixture_producesPinnedOutcome(category:)`, so each fixture is used by a test |
| 2 | Fixtures self-clean, use distinct UUID directories, are idempotent on cleanup and do not depend on order (FOUND-01 edges) | VERIFIED | `cleanup_runsWhenBodyThrows`, `twoFixturesOfOneCategory_useDistinctDirectories`, `restorePermissionsThenRemove_isIdempotent`, `allCases_areTheEightCategoriesInDeclarationOrder` all passed. Each parameterized case builds its own fixture |
| 3 | Reader is strictly read-only and leaves file sizes unchanged (D-01, D-14) | VERIFIED | `StoreMetadataReader.swift` opens with `SQLITE_OPEN_READONLY` at both sites (lines 51, 73). `liveContainer_probeSeesWalRows_andChangesNoFile` and the rc re-pins (`truncatedWithSidecars_isMalformed_rc11`, `garbage_isNotADatabase_rc26`, `unreadable_failsAtOpen_rc14`, `empty_passesQuickCheck_butHasNoMetadataTable`, etc.) all passed |
| 4 | Error shapes are measured on the iOS 27.2 simulator and recorded for the Phase 14 classifier, with a drift message (FOUND-02, SC2) | VERIFIED | 8 category pins plus 6 variants passed in `StoreErrorShapeTests` (run 12:41). `StoreErrorShape.swift` emits "error shape changed for <category>: review the Phase 14 classifier". `12-ERROR-SHAPES.md` mirrors the tests; no absolute path or error description appears in it (grep returned no `/Users/`, `/private/`, `CoreSimulator`). Device-only rows are labelled UNVERIFIED on device, see deferred items |
| 5 | Golden-hash guard fails when a shipped schema's structural fingerprint changes, with an AMENDED message that never advises regenerating (FOUND-03, SC3, structural path) | VERIFIED | `SchemaGoldenHashTests/everyShippedSchema_matchesGoldenRow` passed over `MigrationPlan.schemas` (V1 to V5, live V5 last). `GoldenSchemaVerdictTests` (10 tests) passed, including `structuralLineChanged_isAmended_showsChangedLines_andNeverSaysRegenerate` and `amendedLatestSchema_saysFreezeAsNestedSnapshot`. Verdict logic, AMENDED precedence and OS-change wording are all in `GoldenSchemaVerdict.swift` (lines 101-143) |
| 6a | An OS-caused store-hash change is told apart from an amendment (FOUND-03, SC3 message) | VERIFIED | `onlyEntityHashChanged_isStoreHashChanged_withOSChangeMessage`, `onlyDigestChanged_isStoreHashChanged`, `hashesVersionChanged_saysHashAlgorithmVersionChanged` passed. The OS message reads "OS/SwiftData hash change" and says to treat any `drinkpulse/Domain/` git change as an amendment |
| 6b | "Amending any frozen SchemaVn in place makes the golden-hash test fail" holds for every kind of amendment (FOUND-03, SC3, must-have "any") | UNCERTAIN (WARNING, human decision) | The structural fingerprint encodes property name, type, optionality, uniqueness, indices, and only the **count** of attribute options (`SchemaFingerprint.swift` line 61). It excludes `Attribute.defaultValue` and relationship `valueType`. An option-identity change (for example `.externalStorage` to `.spotlight`) or a default/valueType change would leave structural text identical. Whether the store digest (`NSStoreModelVersionHashes`) changes for those cases was not measured. If it does not change, the test passes silently. If it does change, the message says "OS/SwiftData hash change" and advises regenerating the table, which is the wrong action for an amendment. Code review WR-05 raised the same point. Not a blocker: no test shows silent pass, and the gap is conditional on an unmeasured hash input |
| 7 | Migration-plan identifiers are unique and strictly increasing; repeats and decreases fail (FOUND-04, SC4) | VERIFIED | `MigrationPlanTests` (6 tests) passed: `identifiers_withEqualNeighbours_reportDuplicate`, `identifiers_withDecrease_reportNotIncreasing`, `migrationPlanIdentifiers_areUniqueAndStrictlyIncreasing`, `stages_chainTheSchemasInOrder`, `lastSchema_modelsAreTheLiveTypes`. Injected lists prove the rule without editing `MigrationPlan` |
| 8 | A fixture from every shipped schema (V1 to V5) migrates to the latest version with every stored property intact (FOUND-04, SC4) | VERIFIED | `MigrationPropertyCoverageLegacyTests` `v1Store`/`v2Store`/`v3Store`/`v4Store_migratesToLatest_withEveryStoredPropertyAccountedFor` and `MigrationPropertyCoverageTests/v5Store_reopensUnderPlan_withEveryStoredPropertyAsserted` passed. Also passed: `MigrationTests` (4), `MigrationChainV1Tests` (4), `MigrationChainV2V3Tests` (4), `MigrationV4ToV5Tests` (2), `MigrationSweepTests` (5), `StoreBootstrapTests` (14). Coverage guard negatives (`MigrationPropertyCoverageGuardTests`, 6) passed |
| 9 | No production code changed, no schema amended, all project quality gates hold (phase prohibitions) | VERIFIED | `git diff --quiet d29a465a -- drinkpulse/` exits 0 and no untracked files under `drinkpulse/`. No `SchemaV99` or `PlanV1toV4` under `drinkpulse/`. No Core Data identifier in `drinkpulseTests/Domain/Persistence`. No `print`/`debugPrint`/`dump`/`NSLog` call there. No `try!` there. No Swift file in `drinkpulse`, `drinkpulseTests` or `drinkpulseUITests` exceeds 300 lines (largest phase file: `RecordDeduplicatorTests.swift` 298, pre-existing). No TBD/FIXME/XXX added by this phase (`ROADMAP.md` "Plans: TBD" lines were present at d29a465a). Build-warning count (0) relies on 12-06 evidence; this verifier did not rebuild |

**Score:** 8/9 must-have truths verified. Truth 6b is UNCERTAIN and routed to human decision. Zero FAILED truths.

### Deferred Items

| # | Item | Addressed In | Evidence |
|---|------|-------------|----------|
| 1 | Golden V5 store digest cross-checked against the owner's real device store | Phase 15 | 12-06-SUMMARY "open device cross-check of the golden V5 digest"; project notes classify this as manual-only |
| 2 | Device behaviour of device-only store rows (unreadable, readOnlyDirectory, sidecar variants, mainWithoutWal) | Phase 15 | `12-ERROR-SHAPES.md` marks each row "UNVERIFIED on device" with reason; phase SC2 scopes evidence to the simulator |

### Required Artifacts

Artifact check (`verify.artifacts`) across all six plans: all declared files exist and pass (6/6, 6/6, 5/5, 6/6, 3/3, 2/2 docs and reference files). Including `StoreMetadataReader.swift`, `StoreFailureFixture*.swift`, `SchemaV99+TestOnly.swift`, `StoreErrorShape*.swift`, `SchemaFingerprint.swift`, `GoldenSchemaVerdict.swift`, `GoldenSchemaTable*.swift`, `MigrationPropertyCoverage*.swift`, `MigrationFixtures+V5.swift`, `12-ERROR-SHAPES.md`, `docs/architecture.md`, `docs/DEVLOG.md`. None are stubs by the line-count and pattern checks.

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `StoreFailureFixture+Open.swift` | `MigrationPlan.swift` | `ModelContainer(for:migrationPlan:)` | WIRED | Pattern found |
| `StoreFailureFixture+Recipes.swift` | `SchemaV99+TestOnly.swift` | `Schema(SchemaV99.models)` | WIRED | Pattern found |
| `StoreFailureFixtureTests.swift` | `StoreMetadataReader.swift` | probe/read postconditions | WIRED | Pattern found |
| `MigrationPropertyCoverageTests.swift` | `StoreBootstrap.swift` | `makeContainerReportingRecovery` `didRecover == false` | WIRED | Pattern found |
| `MigrationPropertyCoverage.swift` | `SchemaV5.swift` | stored-property enumeration | WIRED | Pattern found |
| `MigrationPlanTests.swift` | `MigrationPlan.swift` | `schemas`, `stages` | WIRED | Pattern found |
| `SchemaFingerprint.swift` | `StoreMetadataReader.swift` | `read(at:)` while container alive | WIRED | Pattern found |
| `SchemaGoldenHashTests.swift` | `MigrationPlan.swift` | iterates `MigrationPlan.schemas` | WIRED | Pattern found |
| `StoreErrorShapeTests.swift` | `StoreFailureFixture+Open.swift` | `open(_:) -> OpenOutcome` | WIRED | Pattern found |
| `StoreProbeCharacterizationTests.swift` | `StoreMetadataReader.swift` | `probe(at:sql:)` | WIRED | Pattern found |
| `StoreBootstrapTests.swift` | `StoreFailureFixture.swift` | `with(.unreadable)` (G3) | WIRED | Pattern found |
| `docs/architecture.md` | `12-ERROR-SHAPES.md` | relative link | WIRED | Pattern found |
| `MigrationPropertyCoverageLegacyTests.swift` | `MigrationFixtures.swift` | `seedV1Store`..`seedV4Store` | WIRED | Pattern found |
| `MigrationPropertyCoverage.swift` | `MigrationPlan.swift` | plan-order match | NOT_MATCHED (informational) | Plan-declared pattern `MigrationPlan\.schemas` is absent from `MigrationPropertyCoverage.swift`. The binding actually lives in `MigrationPropertyCoverageLegacyTests.allShippedSchemas_haveACoverageRegistry` (line 76), which passed. The truth is verified; the plan's link target is simply the wrong file |

### Data-Flow Trace (Level 4)

Not applicable. Phase 12 is test-only: no rendered UI and no production data path.

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Scoped Persistence set (15 suites) green on iPhone 18 Pro, iOS 27.2 | Xcode MCP `RunSomeTests`, suites `StoreFailureFixtureTests`, `StoreErrorShapeTests`, `StoreProbeCharacterizationTests`, `SchemaGoldenHashTests`, `GoldenSchemaVerdictTests`, `MigrationPlanTests`, `MigrationPropertyCoverageTests`, `MigrationPropertyCoverageGuardTests`, `MigrationPropertyCoverageLegacyTests`, `MigrationTests`, `MigrationChainV1Tests`, `MigrationChainV2V3Tests`, `MigrationV4ToV5Tests`, `MigrationSweepTests`, `StoreBootstrapTests` | 100 passed, 0 failed, 0 skipped (re-run by verifier, xcresult `Test-drinkpulse-2026.12.07_12-41-44`) | PASS |
| Full `drinkpulseTests` target green | Not re-run. Recorded in 12-06 gate: 1310/1310, xcresult `Test-drinkpulse-2026.12.07_12-32-23` | Recorded, not re-run | SKIP (owner-chosen scope; full suite not started by verifier, per AGENTS.md) |

### Probe Execution

No `scripts/*/tests/probe-*.sh` exists and no PLAN or SUMMARY declares a probe. Not applicable.

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| FOUND-01 | 12-01, 12-03, 12-06 | Fixtures for all 8 failure categories, incl. main-only copy without `-wal` | SATISFIED | Truths 1, 2, 3; `StoreFailureFixtureTests` 6/6 |
| FOUND-02 | 12-03, 12-06 | Characterization on iOS 27.2 simulator records real error per fixture | SATISFIED | Truth 4; `StoreErrorShapeTests` 14/14 and `StoreProbeCharacterizationTests` 8/8; `12-ERROR-SHAPES.md` |
| FOUND-03 | 12-04, 12-06 | Golden-hash test fails on in-place amendment; message separates OS change from amendment | SATISFIED WITH OPEN QUESTION | Truths 5, 6a verified. Truth 6b (full "any amendment" coverage) is uncertain and is the human item |
| FOUND-04 | 12-02, 12-05, 12-06 | Identifier uniqueness/order tests; every shipped version migrates with every property intact | SATISFIED | Truths 7, 8 |

Orphan check: `REQUIREMENTS.md` maps only FOUND-01 to FOUND-04 to Phase 12 (lines 87-90). All four appear in plan frontmatter. No orphans. The PLAN `requirements` fields cover FOUND-01 to FOUND-04 with no ID missing.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `drinkpulseTests/Domain/Persistence/SchemaFingerprint.swift` | 61 | Option encoded as count only (`opts=\(count)`) | Warning | Blind spot in Truth 6b; see WR-05 |
| `drinkpulseTests/Domain/Persistence/GoldenSchemaVerdict.swift` | 150-157 | Set-based diff can return an empty "Changed lines" list (WR-02) | Warning | Verdict still `amended`; the message gives no lines to revert |
| `drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift` | 167-190 | `seedNewerThanAppStore` skips the release-and-checkpoint protocol (WR-01) | Warning | Latent flake risk for the storeNewerThanApp fixture under parallel runs; did not fail in the 12:41 run |
| `drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift` and `StoreErrorShapeTests+Variants.swift` | multiple | `#expect` operands include paths/URLs (WR-03) | Warning | Absolute temp paths can appear in failure output in the local xcresult only, not in docs or in passing runs. Judgment call against FOUND-02's "no path in print or record" prohibition, which the owner should decide |
| `drinkpulseTests/Domain/Persistence/StoreMetadataReader.swift` | 82 | Any non-row step result mapped to `.noRow` (WR-04) | Warning | Would hide `SQLITE_BUSY`/`CORRUPT` as "no row" in the golden guard read path. Phase 14 plans to move this file to production |
| `drinkpulseTests/Domain/Persistence/SchemaFingerprint.swift` / golden tables | n/a | Golden rows never regenerated by a test (by design) | Info | Correct per prohibition |
| `.planning/phases/12-test-foundation-and-error-characterization/12-VALIDATION.md` | 7 vs 95 | Frontmatter `nyquist_compliant: false` while sign-off checklist says `nyquist_compliant: true` is set | Warning | Documentation inconsistency. Gate status is not affected; the frontmatter should be reconciled |
| `.planning/phases/12-test-foundation-and-error-characterization/12-REVIEW-DISPOSITION.md` | all rows | All 9 review findings still `open` (untriaged) | Warning | Phase closed without triage. Owner or orchestrator should disposition WR-01 to WR-05 |
| `drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift` | 24-31 | Temp store not removed (IN-01) | Info | Test hygiene only |
| `drinkpulseTests/Domain/Persistence/StoreProbeCharacterizationTests.swift` | 125-139 | File handles leak on throw path (IN-02) | Info | Short-lived test process |
| `drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift` | 78, 118-121 | `fileSize` swallows attribute errors (IN-03) | Info | WAL wait can end early in a rare case |
| `drinkpulseTests/Domain/Persistence/StoreProbeCharacterizationTests.swift` | 25-33 | Size-equality assertion on live container files (IN-04) | Info | Possible timing flake |

No TBD/FIXME/XXX marker added by this phase. No stub, placeholder or empty implementation in the phase's test code.

### Human Verification Required

#### 1. FOUND-03 scope decision for amendments the structural fingerprint does not encode

**Test:** Owner decides how the golden guard treats in-place amendments to attribute options, attribute defaults, or relationship `valueType`.
**Expected:** One of: (a) accept the store-digest backstop as sufficient, with the measured reason recorded in `docs/DEVLOG.md`; or (b) request a structural encoding of those properties (WR-05 style), followed by a deliberate owner-run golden regeneration. An agent must not regenerate the table.
**Why human:** Whether SwiftData's store digest changes for these property kinds was not measured. The decision is a risk call on the amendment-detection guarantee that Phase 17 relies on.

### Gaps Summary

No BLOCKER. Every phase goal component is present, wired and passing on the simulator. Production is untouched since `d29a465a`. The one open point (Truth 6b) is a coverage question about the golden guard, not a missing artifact, so the status is `human_needed` and not `gaps_found`. Code-review warnings WR-01 to WR-05 and the two documentation inconsistencies listed above are non-blocking but should be triaged before Phase 13 relies on this foundation.

Items for the orchestrator, outside this verifier's remit:
- Tick `Phase 12` in `.planning/ROADMAP.md` (line 73) after the owner accepts the human item.
- Reconcile `nyquist_compliant` in `12-VALIDATION.md`.
- Triage the 9 open review rows in `12-REVIEW-DISPOSITION.md`.

---

_Verified: 2026-12-07_
_Verifier: Claude (gsd-verifier)_
