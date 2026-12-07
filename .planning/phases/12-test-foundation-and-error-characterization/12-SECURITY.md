---
phase: "12"
slug: "test-foundation-and-error-characterization"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
created: "2026-12-07"
---

# Phase 12 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Test target ↔ production target | All Phase 12 code lives in `drinkpulseTests/`; nothing under `drinkpulse/` changes | Shipped schemas and migration plan are read, never written |
| Test process ↔ on-disk store files | Fixtures are synthetic stores in per-fixture temp directories, probed read-only with SQLite3 | Synthetic values only; no user data |
| Test output ↔ logs/docs | Failure messages, `12-ERROR-SHAPES.md` and living docs | Case names, rc codes and counts only; no paths or error descriptions |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-12-01 | Information disclosure | StoreFailureFixture.with / restorePermissionsThenRemove | low | mitigate | `defer { restorePermissionsThenRemove(directory) }` in `StoreFailureFixture.swift`; `cleanup_runsWhenBodyThrows` test | closed |
| T-12-02 | Tampering | StoreMetadataReader.probe / read | medium | mitigate | `sqlite3_open_v2(..., SQLITE_OPEN_READONLY, nil)` at both open sites; no `immutable` URI | closed |
| T-12-03 | Elevation of privilege | SchemaV99, PlanV1toV4 | medium | mitigate | `grep -rn SchemaV99 drinkpulse` → no match (exit 1) | closed |
| T-12-04 | Information disclosure | Reader errors and test assertions | low | mitigate | `sqlite3_errmsg` appears only in a doc comment stating it is never used; thrown values carry rc codes | closed |
| T-12-05 | Information disclosure | seedV5Store temp stores | low | mitigate | `defer { MigrationFixtures.removeStoreFiles(at: url) }` in `MigrationPropertyCoverageTests` | closed |
| T-12-06 | Tampering | MigrationPlan / SchemaVn / live models | high | mitigate | `git diff --exit-code d29a465a -- drinkpulse/` clean and no untracked files under `drinkpulse/` | closed |
| T-12-07 | Repudiation | coverage exemptions | medium | mitigate | Exactly 3 `because:` entries in `MigrationPropertyCoverage+V5.swift` | closed |
| T-12-08 | Information disclosure | StoreErrorShape messages, 12-ERROR-SHAPES.md | medium | mitigate | No `description`/`localizedDescription` in `StoreErrorShape.swift`; 0 absolute paths in `12-ERROR-SHAPES.md`; 12-03 converts facts to Bool/Int before `#expect` | closed |
| T-12-09 | Tampering | read-only probes on fixtures | low | mitigate | Read-only opens (see T-12-02); size-unchanged assertions in `StoreProbeCharacterizationTests` | closed |
| T-12-10 | Repudiation | pinned shapes drifting from the doc | low | mitigate | `12-ERROR-SHAPES.md` header names the source-of-truth suites and says to update both together | closed |
| T-12-11 | Tampering | SchemaV1..SchemaV5, live models | high | mitigate | `GoldenSchemaVerdict` AMENDED message; `GoldenSchemaVerdictTests` asserts precedence and no "regenerate" | closed |
| T-12-12 | Repudiation | GoldenSchemaTable | medium | mitigate | No file-writing code (`write(to` / `FileManager`) in `GoldenSchemaTable*.swift` | closed |
| T-12-13 | Denial of service | duplicate version checksums | medium | mitigate | `SchemaGoldenHashTests.shippedSchemas_haveDistinctStoreDigests` | closed |
| T-12-14 | Repudiation | VersionCoverage v1-v4 dispositions | medium | mitigate | Two-directional guard plus `dispositionMismatches` check (12-05); green in scoped run | closed |
| T-12-15 | Tampering | fixture constant changes | low | mitigate | Synthetic constants only; pre-existing migration suites re-run green (12-05, 12-06 unit target 1310/1310) | closed |
| T-12-16 | Information disclosure | docs/DEVLOG.md, docs/architecture.md, context files | low | mitigate | No added line with `/Users/`, `/private/` or `CoreSimulator` in the docs diff | closed |
| T-12-17 | Repudiation | full-suite decision | low | mitigate | Owner's unit-only choice (2026-12-07) and result recorded in DEVLOG and 12-06-SUMMARY | closed |
| T-12-SC | Tampering | package installs | low | accept | No package installs; system frameworks only (SwiftData, Testing, SQLite3, Foundation) | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-12-01 | T-12-SC | No package installs; only Apple system frameworks are used (RESEARCH Package Legitimacy Audit) | plan-time disposition (all six plans) | 2026-12-07 |

*Accepted risks do not resurface in future audit runs.*

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-07 | 18 | 18 | 0 | gsd-secure-phase (orchestrator, ASVS L1 grep-depth; register authored at plan time) |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-07
