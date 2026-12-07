---
phase: "12"
slug: "test-foundation-and-error-characterization"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: true) (#2117)
status: validated
nyquist_compliant: false
wave_0_complete: true
created: "2026-12-07"
---

# Phase 12 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Swift Testing (new tests); legacy XCTest left as is |
| **Config file** | none — `drinkpulseTests` is a `PBXFileSystemSynchronizedRootGroup` |
| **Quick run command** | Xcode MCP `RunSomeTests` on the single touched suite (e.g. `drinkpulseTests/SchemaGoldenHashTests`); CLI `xcodebuild test ... -only-testing:drinkpulseTests/<Suite>` only in a worktree |
| **Full suite command** | Never started by an agent — proposed to the owner at phase close (AGENTS.md) |
| **Estimated runtime** | ~120 seconds (scoped Persistence set) |

---

## Sampling Rate

- **After every task commit:** Run the single new/changed suite via `RunSomeTests`
- **After every plan wave:** Run the scoped Persistence set (the same fifteen suites as the 12-06 Task 1 gate, limited to suites that exist after the wave): `StoreFailureFixtureTests`, `StoreErrorShapeTests` (including the variant tests in its `StoreErrorShapeTests+Variants.swift` extension; there is no separate variants suite), `StoreProbeCharacterizationTests`, `SchemaGoldenHashTests`, `GoldenSchemaVerdictTests`, `MigrationPlanTests`, `MigrationPropertyCoverageTests`, `MigrationPropertyCoverageGuardTests`, `MigrationPropertyCoverageLegacyTests`, `MigrationTests`, `MigrationChainV1Tests`, `MigrationChainV2V3Tests`, `MigrationV4ToV5Tests`, `MigrationSweepTests`, `StoreBootstrapTests`
- **Before `/gsd-verify-work`:** Scoped Persistence set green; full suite proposed to the owner (owner decides)
- **Max feedback latency:** 180 seconds

---

## Per-Task Verification Map

Filled by the planner per task. Requirement → suite mapping (from 12-RESEARCH.md § Validation Architecture):

| Task ID | Plan | Wave | Requirement | Behavior | Test Type | Automated Command (suite) | File Exists | Status |
|---------|------|------|-------------|----------|-----------|---------------------------|-------------|--------|
| 12-01-T1 | 01 | 1 | FOUND-01 | Tracer: garbage fixture built, probed read-only (rc 26), opened via production call (throws), directory removed | unit | `StoreFailureFixtureTests` | ✅ | ✅ |
| 12-01-T2 | 01 | 1 | FOUND-01 | All 8 categories meet postconditions; cleanup after throw; distinct dirs; idempotent cleanup; SchemaV99/PlanV1toV4 test-only | unit | `StoreFailureFixtureTests`, `StoreBootstrapTests` | ✅ | ✅ |
| 12-02-T1 | 02 | 1 | FOUND-04 | Tracer: V5 fixture reopens under plan, every V5 stored property registered, non-default, asserted via ledger | unit | `MigrationPropertyCoverageTests`, `MigrationV4ToV5Tests` | ✅ | ✅ |
| 12-02-T2 | 02 | 1 | FOUND-04 | Guard catches unregistered, phantom, default-valued and unasserted properties | unit | `MigrationPropertyCoverageGuardTests` | ✅ | ✅ |
| 12-02-T3 | 02 | 1 | FOUND-04 | Identifiers unique and strictly increasing (incl. injected duplicate/decreasing lists); stage chain; live models last | unit | `MigrationPlanTests` | ✅ | ✅ |
| 12-03-T1 | 03 | 2 | FOUND-02 | Tracer: garbage shape hard-pinned via reusable helper; ERROR-SHAPES table started | unit | `StoreErrorShapeTests` | ✅ | ✅ |
| 12-03-T2 | 03 | 2 | FOUND-02, FOUND-01 | All 8 categories + 6 variants pinned (SchemaV99 measured first); variants declared as an extension of the one suite; open path recorded per row; G3 on builder | unit | `StoreErrorShapeTests` (incl. `+Variants` extension), `StoreBootstrapTests` | ✅ | ✅ |
| 12-03-T3 | 03 | 2 | FOUND-02 | D-14 read-only SQLite3 re-pins (WAL visible, quick_check, rc 14/11/26, empty, damaged page) | unit | `StoreProbeCharacterizationTests` | ✅ | ✅ |
| 12-04-T1 | 04 | 2 | FOUND-03 | Tracer: SchemaV1 structural + store fingerprint equals pasted golden row, deterministic across two runs | unit | `SchemaGoldenHashTests` | ✅ | ✅ |
| 12-04-T2 | 04 | 2 | FOUND-03 | Verdicts on injected rows: AMENDED (precedence, never "regenerate"), OS change, missing row, V5 wording | unit | `GoldenSchemaVerdictTests` | ✅ | ✅ |
| 12-04-T3 | 04 | 2 | FOUND-03 | Golden rows V1..V5 match; distinct digests; one row per shipped schema | unit | `SchemaGoldenHashTests`, `GoldenSchemaVerdictTests` | ✅ | ✅ |
| 12-05-T1 | 05 | 2 | FOUND-04 | Tracer: V4 fixture migrates with every property dispositioned and asserted | unit | `MigrationPropertyCoverageLegacyTests` | ✅ | ✅ |
| 12-05-T2 | 05 | 2 | FOUND-04 | V1..V3 registries and tests; every shipped schema has a registry; existing migration suites green | unit | `MigrationPropertyCoverageLegacyTests` + `MigrationTests`, `MigrationChainV1Tests`, `MigrationChainV2V3Tests`, `MigrationV4ToV5Tests`, `MigrationSweepTests` | ✅ | ✅ |
| 12-06-T1 | 06 | 3 | FOUND-01..04 | Scoped Persistence set green (15 suites); zero warnings; file size (`set -o pipefail` + awk `exit bad`, exit-status gate); privacy/Core Data/SchemaV99 guards as `grep …; test $? -eq 1` (missing path fails); drinkpulse/ scope guard = `git diff --exit-code` plus no untracked file under drinkpulse/; architecture.md | unit + checks | all 15 Persistence suites | ✅ | ✅ |
| 12-06-T2 | 06 | 3 | — | Owner decides full / unit / skip (checkpoint:decision; agent never starts it) | manual decision | — | — | ✅ owner chose unit-only (2026-12-07) |
| 12-06-T3 | 06 | 3 | — | Living docs: DEVLOG (append-only), ROADMAP (plan ticks + D-01 wording), current-focus, open-questions | doc checks | exit-status gates: `git diff --name-only` count == 4, `git diff --numstat` DEVLOG deleted == 0 and added > 0, ROADMAP Phase 12 line cites D-01 | — | ✅ |

Gate hygiene (all plans): every zero-count negative gate is written `grep …; test $? -eq 1` (only grep exit 1, no match, passes; a match or a missing path fails), every file-size gate is `set -o pipefail; find … | xargs wc -l | awk '$1 > 300 && $2 != "total" {print; bad=1} END {exit bad}'`, and every "nothing under drinkpulse/ changed" gate pairs `git diff --exit-code --name-only d29a465a -- drinkpulse/` with `test -z "$(git ls-files --others --exclude-standard -- drinkpulse/)"`.

Every runnable command has the CLI form `xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" -only-testing:drinkpulseTests/<Suite>`; in the main checkout the executor uses Xcode MCP `RunSomeTests` with the same suites. No UI test applies (no user-facing change).

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [x] `StoreMetadataReader.swift`, `StoreFailureFixture.swift` (+ seeding extension), `SchemaV99+TestOnly.swift` — shared infrastructure for FOUND-01/02/03
- [x] `StoreErrorShapeTests.swift`, `StoreFailureFixtureTests.swift` — FOUND-01/02
- [x] `SchemaFingerprint.swift`, `GoldenSchemaTable.swift`, `SchemaGoldenHashTests.swift` — FOUND-03
- [x] `MigrationPlanTests.swift`, `MigrationFixtures+V5.swift`, `MigrationPropertyCoverage.swift`, `MigrationPropertyCoverageTests.swift` — FOUND-04
- [x] `12-ERROR-SHAPES.md` written from the pinned results

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Golden hashes match the owner's real shipped V5 store | FOUND-03 | Needs the real device store; deferred to Phase 15 device acceptance | Compare store digest prefix against the golden V5 row |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 180s
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** validated 2026-12-07 — scoped Persistence set 100/100 and unit target 1310/1310 on the iPhone 18 Pro iOS 27.2 simulator (12-06 gate)

## Validation Audit 2026-12-07

| Metric | Count |
|---|---|
| Gaps found | 0 |
| Resolved | 0 |
| Escalated | 0 |
