---
phase: quick-261130-e6v
plan: 01
subsystem: docs
tags: [planning, docs, cloudkit, swift6]
status: complete
requirements: [S9]
key-files:
  modified:
    - .planning/todos/CLUSTERS.md
    - docs/architecture.md
    - docs/DEVLOG.md
  moved:
    - .planning/todos/pending/2026-09-15-migrate-project-to-ios-27-and-modernize-codebase.md -> .planning/todos/completed/
actuals:
  tokens: 9000
  tasks: 3
  commits: 3
plan_head_before: 382d853108ed500e80831e72429ceab64fdfb504
plan_head_after: b11f655109405fe20741acceb48637ed24d7fc9f
---

# Phase quick-261130-e6v Plan 01: S9 stale planning entries Summary

Closed the iOS 27 migration todo with an honest closing note, corrected cluster A to the real Swift 6.0 state, and reworded `docs/architecture.md` Overview and Sync to say CloudKit sync is planned, not enabled.

## Commits

- 3d242c82: todo moved to `completed/` (git rename) with `## Closing note`
- 670e8f57: CLUSTERS.md cluster A and architecture.md Overview/Sync
- b11f6551: DEVLOG entry (2026-11-30 11:01)

## Verification of claims (before writing)

- Deployment target: every `IPHONEOS_DEPLOYMENT_TARGET` line in `project.pbxproj` is 27.0; Xcode MCP `GetTargetBuildSettings` (app target) = 27.0.
- Swift: every `SWIFT_VERSION` line is 6.0; app target `SWIFT_STRICT_CONCURRENCY` = `complete`.
- Entitlements: no iCloud/CloudKit key.
- Apple docs (Xcode MCP `DocumentationSearch`, SwiftData `ModelConfiguration.CloudKitDatabase.automatic`): "Enables managed CloudKit sync using the primary ubiquity container from the app's entitlements." `cloudKitDatabase` default is `.automatic` in the `ModelConfiguration` initializers. The doc claim supports the architecture.md sentence. Availability was not in the search result; the docs sentence makes no availability claim.

## Deviations from Plan

### Instruction-driven (not a plan defect)

**1. STATE.md not edited.** The plan told Task 1 to drop one Pending Todos bullet from `.planning/STATE.md`. The batch orchestrator owns STATE.md, so it was left untouched. Consequence: the Task 1 automated check `state-bullet` (expects 0 matches of `Migrate project to iOS 27 and modernize codebase` in STATE.md) would still report 1. Every other Task 1 check passed.

**Needed STATE.md change (for the orchestrator):** in `### Pending Todos`, delete exactly this bullet (line 156 at the time of execution):

`- [2026-09-15] [general] Migrate project to iOS 27 and modernize codebase — [todo file](.planning/todos/pending/2026-09-15-migrate-project-to-ios-27-and-modernize-codebase.md) — Needs Plan and implement a full migration:.`

Keep the `Deferred Items` table row (`| todos | 2026-09-15-migrate-project-to-ios-27-and-modernize-codebase.md | (presence-only) | 2026-11-18 | v1.4 |`, line 226): it is plain-text history.

**2. Commit attribution.** The session context asks for a Co-Authored-By trailer, but the task constraints and AGENTS.md forbid AI attribution in commits. The three commits carry none.

Otherwise: none; plan executed as written.

## Scope guard

Changed paths against the starting HEAD (382d8531): CLUSTERS.md, the moved todo, DEVLOG.md, architecture.md. No Swift, project, entitlement, plist or string-catalog file. DEVLOG diff has 0 removed lines. README.md, AGENTS.md, CLAUDE.md, PROJECT.md, STATE.md unchanged. No build or test run (docs only).

## Open question for the owner (recorded in DEVLOG, not acted on)

`StoreBootstrap.productionConfiguration` leaves `cloudKitDatabase` at `.automatic`. Adding an iCloud entitlement alone would switch sync on without the Phase B step. Consider an explicit `cloudKitDatabase: .none` until Phase B is approved. Code change, needs approval.

## Known Stubs

None.

## Threat Flags

None.

## Self-Check: PASSED

- Moved todo exists in `completed/`, absent from `pending/`, last heading is `## Closing note`.
- Commits 3d242c82, 670e8f57, b11f6551 are ancestors of HEAD.
