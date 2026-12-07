---
phase: "12"
slug: "test-foundation-and-error-characterization"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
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
- **After every plan wave:** Run the scoped Persistence set: `StoreFailureFixtureTests`, `StoreErrorShapeTests`, `SchemaGoldenHashTests`, `MigrationPlanTests`, `MigrationPropertyCoverageTests`, `MigrationTests`, `MigrationChainV1Tests`, `MigrationChainV2V3Tests`, `MigrationV4ToV5Tests`, `MigrationSweepTests`, `StoreBootstrapTests`
- **Before `/gsd-verify-work`:** Scoped Persistence set green; full suite proposed to the owner (owner decides)
- **Max feedback latency:** 180 seconds

---

## Per-Task Verification Map

Filled by the planner per task. Requirement → suite mapping (from 12-RESEARCH.md § Validation Architecture):

| Requirement | Behavior | Test Type | Suite | File Exists |
|-------------|----------|-----------|-------|-------------|
| FOUND-01 | Builder produces each of 8 failure categories with its postcondition; cleanup restores permissions and removes the directory | unit | `StoreFailureFixtureTests` | ❌ W0 |
| FOUND-01 | Every category consumed by at least one test (parameterized over `allCases`) | unit | `StoreErrorShapeTests` | ❌ W0 |
| FOUND-02 | Each category's open outcome pinned (case, domain, code, `userInfo`, underlying error; "opens" outcomes pinned) | unit | `StoreErrorShapeTests` | ❌ W0 |
| FOUND-02 | Read-only SQLite probe rc table | unit | `StoreErrorShapeTests` / `StoreMetadataReaderTests` | ❌ W0 |
| FOUND-03 | Fingerprint equals golden row V1..V5; injected amendment → AMENDED message; store-hash-only change → OS-change message; missing row → add-entry message | unit | `SchemaGoldenHashTests` | ❌ W0 |
| FOUND-04 | Plan identifiers unique and strictly increasing; stage chain consistent; no shared store-hash digest | unit | `MigrationPlanTests` | ❌ W0 |
| FOUND-04 | Per-version fixture V1..V5 migrates to latest with every stored property intact | unit | `MigrationPropertyCoverageTests` + existing chain tests | ❌ W0 / ✅ |
| Regression | G3 test passes with setup moved onto the builder | unit | `StoreBootstrapTests` | ✅ |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `StoreMetadataReader.swift`, `StoreFailureFixture.swift` (+ seeding extension), `SchemaV99+TestOnly.swift` — shared infrastructure for FOUND-01/02/03
- [ ] `StoreErrorShapeTests.swift`, `StoreFailureFixtureTests.swift` — FOUND-01/02
- [ ] `SchemaFingerprint.swift`, `GoldenSchemaTable.swift`, `SchemaGoldenHashTests.swift` — FOUND-03
- [ ] `MigrationPlanTests.swift`, `MigrationFixtures+V5.swift`, `MigrationPropertyCoverage.swift`, `MigrationPropertyCoverageTests.swift` — FOUND-04
- [ ] `12-ERROR-SHAPES.md` written from the pinned results

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Golden hashes match the owner's real shipped V5 store | FOUND-03 | Needs the real device store; deferred to Phase 15 device acceptance | Compare store digest prefix against the golden V5 row |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 180s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
