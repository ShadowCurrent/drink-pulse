---
phase: "14"
slug: "store-recovery-hardening-safety-net"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
created: "2026-12-13"
---

# Phase 14 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| store file -> app | On-disk SQLite file (possibly damaged, newer or foreign) is untrusted input to probes and classifier | Full health history (sensitive) |
| app -> unified log | Log lines leave the process into the system log | Enum case names, booleans, counts only |
| state file / manifest on disk -> app | JSON from an earlier or later build, possibly truncated or newer | Store state, journal, recovery manifests |
| app -> Files (exporter) | Store copies leave the container on explicit user request | Full health history (sensitive) |
| app -> device backup | Backup folders are included in iCloud/Finder device backups (D-15) | Full health history (sensitive) |
| app -> Mail / App Store (openURL) | Diagnostics leave only inside a mailto URL the user sends | Enum names and buckets only |
| app -> share sheet / Files | Diagnostics text and store copies leave only on explicit user action | Diagnostics text, store copies |
| launch arguments -> app | UI-test hooks read process arguments | Test switches (DEBUG only) |
| store + state file on disk -> coordinator | Files may be from a newer build, half-migrated or left by a killed process | Store files, journal |
| SwiftData migration -> store | Framework rewrites the live file during ModelContainer.init | Store files |
| test fixtures -> repository | Synthetic stores and measurements could leak into committed docs | Synthetic data only |
| docs -> owner decisions | Living docs drive future agents | Architecture/requirement claims |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-14-01 | Tampering | StoreBootstrap.makeContainer | high | mitigate | makeContainer has no move/remove; `recoverStore` is called only from `StoreRollback.swift:51` (journal-driven rollback, plan 14-04); `clearRecoveredStores` only from Delete All Data | closed |
| T-14-02 | Information disclosure | persistence logger, StartupDiagnostics | medium | mitigate | `StartupDiagnostics.swift` has no URL/Date/Int64/localizedDescription; every `privacy: .public` interpolation in Persistence is an enum case name, Bool, count or typed-throws enum without payload (`RollbackError`, `BackupError`, `PendingReason`) | closed |
| T-14-03 | Denial of service | StoreDiagnosis.classify | medium | mitigate | `StoreDiagnosis.swift:46` returns `.locked` before any evidence check; rc 14 `.cannotRun` documented as never evidence; diagnosis never authorizes file actions (D-14) | closed |
| T-14-04 | Elevation of privilege | ProtectedDataService (UIKit API) | low | accept | Owner-approved `UIApplication.isProtectedDataAvailable` behind a Services protocol; rationale in ADR-0017 | closed |
| T-14-05 | Tampering | StoreStateFile.load | high | mitigate | `StoreStateFile.swift:33-35` maps undecodable or newer `formatVersion` to `.unreadable` (pending-unknown, take a backup); no delete or move | closed |
| T-14-06 | Information disclosure | PreMigrationBackup, StoreCopyExport | medium | mitigate | `FileProtection.copy` applies the live file's protection class to backups and export copies; export copies live in one temp folder removed by `StoreCopyExport.cleanUp` | closed |
| T-14-07 | Denial of service | backup disk usage | medium | mitigate | Single-latest backup (D-18) plus free-space preflight (`StoreOpenCoordinator+Preflight.swift`); REC-16 peak test in 14-05 | closed |
| T-14-08 | Tampering | RecoveryRetention.prune | high | mitigate | `RecoveryRetention.isDeletable` returns false for missing `createdBuild`/`handledAt`; prune runs only after a successful open | closed |
| T-14-09 | Information disclosure | StartupDiagnosticsText, mail body, Share | high | mitigate | Renderer builds lines from enum names and bucket labels only; `StartupDiagnosticsTextTests` asserts no `/`, `.sqlite`, `localizedDescription` in output | closed |
| T-14-10 | Information disclosure | fileExporter | medium | mitigate | Startup error screen exports `StoreFileCopyItem` temp copies only; `ContainerLoader.swift:59-60` `.exportFinished` calls `StoreCopyExport.cleanUp` | closed |
| T-14-11 | Spoofing | mailto / App Store URLs | low | mitigate | `SupportLinks.updateURL` requires a non-empty ASCII-digits App Store ID; `mailURL` built with `URLComponents` from the constant support address; user text only in percent-encoded query items | closed |
| T-14-12 | Elevation of privilege | UI-test hooks | medium | mitigate | `UITestSeed+StoreFailure.swift` hooks inside `#if DEBUG` with `#else` stubs; each guarded by `isActive` (`-dp_uitest`) | closed |
| T-14-13 | Tampering | StoreOpenCoordinator+Failure | high | mitigate | `journalFailure` decides from journal, protected-data state and file probes; locked keeps journal; migrated store clears journal without rollback; newer-app store never moved | closed |
| T-14-14 | Repudiation | StoreRollback | high | mitigate | `rollingBack` journal phase saved before the first move (`stateSaveFailed` = no file moved); `resumeRollback` finishes a leftover `rollingBack` journal on next launch | closed |
| T-14-15 | Denial of service | block checks | medium | mitigate | Per-build failure marker, one outOfSpace retry per build (`retryRecorded`), one rollback per process (guards at `StoreOpenCoordinator+Failure.swift:33,79`) | closed |
| T-14-16 | Information disclosure | 12-ERROR-SHAPES row, DEVLOG, test output | low | mitigate | Synthetic fixtures only; rows record case, domain and code (14-05 Task 2 gate) | closed |
| T-14-17 | Repudiation | living docs and requirements | medium | mitigate | Negative grep for "set aside"/"set-aside" in `docs/architecture.md` and `.planning/REQUIREMENTS.md` returns nothing | closed |
| T-14-SC | Tampering | npm/pip/cargo installs | high | accept | No package installs in any phase 14 plan (Swift only, no SPM change) | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-14-01 | T-14-04 | `UIApplication` protected-data API is the documented source for data-protection state; wrapped behind `ProtectedDataService` protocol; no new UIKit component; recorded in ADR-0017 | Owner (plan 14-01 threat model, ADR-0017) | 2026-12-13 |
| AR-14-02 | T-14-SC | Supply-chain gate not triggered: no package installs, no SPM change in phase 14 | Owner (plan threat models 14-01..14-05) | 2026-12-13 |

*Accepted risks do not resurface in future audit runs.*

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-13 | 18 | 18 | 0 | gsd-secure-phase orchestrator (ASVS L1 grep-depth; auditor skipped per short-circuit rule) |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-13
