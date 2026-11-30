---
phase: quick-261130-e6q
plan: 01
subsystem: persistence
tags: [swiftdata, dedup, logging, swift-testing]
requires: []
provides:
  - PersistenceFetch.all fetch seam with error-level failure log
  - Tie and clock-skew tests for the de-dup winner rule (events, templates, profile)
affects: [RecordDeduplicator, UserProfileStore]
key-files:
  created:
    - drinkpulse/Domain/Persistence/PersistenceFetch.swift
    - drinkpulseTests/Domain/Persistence/PersistenceFetchTests.swift
  modified:
    - drinkpulse/Domain/Persistence/RecordDeduplicator.swift
    - drinkpulse/Domain/Persistence/UserProfileStore.swift
    - drinkpulseTests/Domain/Persistence/RecordDeduplicatorTests.swift
    - drinkpulseTests/Domain/Persistence/UserProfileStoreTests.swift
    - docs/architecture.md
    - docs/DEVLOG.md
    - .claude/context/open-questions.md
    - .claude/context/current-focus.md
decisions:
  - Winner rule unchanged; only three fetch lines replaced
  - Log line gated by source grep, not runtime
commits: 4
plan_head_before: d0949ad520f295f0077d70d93daed3353137ce74
plan_head_after: d700ec451b426bee067ad313917c8dccabdc94b3
status: complete
---

# Phase quick-261130-e6q Plan 01: De-dup winner rule pinned, fetch failures logged

Audit item S4: a failed SwiftData fetch in the sweep, the insert-time guard and the profile de-dup is now logged once at error level (type, domain, code only) and still returns an empty result; equal-stamp ties and cross-device clock skew are pinned by Swift Testing tests that fail under an equal-stamp mutation.

## Apple documentation consulted (Xcode MCP DocumentationSearch)

DocumentationSearch returned no availability line on any of these pages. The symbols compile against the iOS 27.2 SDK used by the project. This is a gap against the plan's "read the availability line" step.

- SwiftData `ModelContext.fetch(_:)`: `func fetch<T>(_ descriptor: FetchDescriptor<T>) throws -> [T]`, empty array when nothing matches. Rationale: a throw is a real failure, logged; the caller-visible fallback stays an empty array.
- os `Logger.error(_:)` and message privacy (interpolations redacted unless marked public). Rationale: error level, only type name, domain, code, each public, same shape as `StoreBootstrap`.
- Swift Testing `@Test`, `#expect`, `#require`, `@Test(arguments:)`. Rationale: new tests use Swift Testing per AGENTS.md.
- SwiftData `PersistentModel.persistentModelID` and `PersistentIdentifier.isTemporary` (permanent identifier after `save()`). Rationale: tie tests compare by `persistentModelID` and save before snapshotting.

## What changed

- `PersistenceFetch.all(_:in:using:)` (`@MainActor`): do/catch around the fetch closure; on failure one `.error` log, returns `[]`. Default closure is the real fetch; the parameter makes the catch branch testable.
- `RecordDeduplicator.dedupe`, `RecordDeduplicator.ensureUniqueIdentity`, `UserProfileStore.deduplicated` call it. Production diff removes exactly 2 + 1 lines (the fetches); the strict `>` comparison and `max(by: { $0.modifiedDate < $1.modifiedDate })` are untouched.
- Tests: `PersistenceFetchTests` (4), `RecordDeduplicatorTests` +9 functions (14 cases), `UserProfileStoreTests` +6 functions (9 cases).

## Branch-to-test map

| Production branch | Covered by |
|---|---|
| `PersistenceFetch.all` success, default fetch | `all_returnsEveryStoredRow_onTheDefaultFetchPath` |
| `PersistenceFetch.all` success, injected fetch | `all_returnsTheRowsOfTheInjectedFetch` |
| `PersistenceFetch.all` failure (empty, no rethrow, single call) | `all_returnsEmpty_whenFetchThrows`, `all_callsFetchOnce_whenFetchThrows` |
| `dedupe` newer wins / older deleted | `dedupe_collapsesSameUUID_...`, `dedupe_newerEventWins_inEitherInsertionOrder`, `dedupe_laterStampWins_byOneMillisecond`, `dedupe_recordWithEpochStamp_losesToAStampedRecord` |
| `dedupe` tie keeps first | `dedupe_keepsFirstFetchedEvent_whenStampsTie`, `..._keepsFirstTopStampedEvent_whenTwoTieAboveAnOlderOne`, `..._keepsFirstFetchedTemplate_whenStampsTie`, `dedupe_isStable_whenRunTwiceOnATie` |
| `dedupe` clock skew | `dedupe_fastClockStaleEvent_...`, `dedupe_fastClockStaleTemplate_...` (both insertion orders) |
| `ensureUniqueIdentity` | `ensureUniqueIdentity_regeneratesOnCollision` (existing) |
| `deduplicated` max wins / tie / skew / epoch | `deduplicated_collapsesToNewestModifiedDate`, `deduplicated_keepsFirstFetchedProfile_whenStampsTie`, `..._keepsFirstTopStampedProfile_...`, `deduplicated_isStable_...`, `deduplicated_newerProfileWins_...`, `deduplicated_fastClockStaleProfile_...`, `deduplicated_profileWithEpochStamp_...` |
| `sweep` | `sweep_collapsesEventsTemplatesAndProfiles`, `MigrationSweepTests` |

## Mutation check

With `>=` in `dedupe` and `<=` inside `max(by:)`, exactly five tests failed:
`dedupe_keepsFirstFetchedEvent_whenStampsTie`, `dedupe_keepsFirstTopStampedEvent_whenTwoTieAboveAnOlderOne`, `dedupe_keepsFirstFetchedTemplate_whenStampsTie`, `deduplicated_keepsFirstFetchedProfile_whenStampsTie`, `deduplicated_keepsFirstTopStampedProfile_whenTwoTieAboveAnOlderOne`. Both files restored with `git checkout --`, `git diff --quiet HEAD -- drinkpulse` exited 0, classes green again.

## Test evidence

iPhone 18 Pro simulator (iOS 27.2) through Xcode MCP, scoped RunSomeTests: `PersistenceFetchTests` 4, `RecordDeduplicatorTests` 19, `UserProfileStoreTests` 15, `MigrationSweepTests` 5; 43 of 43 passed, names seen in the output. Build: GetBuildLog severity warning returned 0 entries; XcodeRefreshCodeIssuesInFile clean on all six Swift files. No RunAllTests, no UI class. File sizes: all six files at or under 300 (`RecordDeduplicatorTests.swift` 298, `UserProfileStoreTests.swift` 207).

## Mandatory statements

1. The emitted log level, subsystem and category are NOT runtime-checked. They are gated only by the source grep on `PersistenceFetch.swift` (error level, subsystem and category literals, exactly three public values, no other level, no raw error or description, no print) and by review. The failure branch is tested only through the injected fetch closure (empty result, single call).
2. The tie pins assume that two consecutive unsorted fetches of an unchanged in-memory context return one order. This is verified inside each tie test by `fetchInStoreOrder`, and says nothing about an on-disk or CloudKit-synced store. No instability was observed.

The full suite is still owed (shared Domain-layer code was touched); it is the owner's decision, not run.

## Deviations from Plan

**1. [Rule 1 - Bug in test premise] Epoch-stamp tests set the stamp explicitly.**
- Found during: Task 2 first test run (4 cases failed).
- Issue: the plan said a record built without a stamp carries the epoch default. The model initializers set `modifiedDate = .now`; only rows materialized without init (legacy, CloudKit) carry epoch.
- Fix: tests set `Date(timeIntervalSince1970: 0)` explicitly via `stamp: 0`; helper stamp parameter made non-optional; comment explains.
- Commit: caeb2c63.

**2. Apple availability lines unavailable.** DocumentationSearch exposes no availability line; recorded as a gap above and in the DEVLOG.

No production behavior deviations.

## Docs

Changed: `docs/architecture.md` (one bullet in "Record identity, singleton, de-dup"), `docs/DEVLOG.md` (appended entry, 0 lines removed), `.claude/context/open-questions.md` (new section a-d), `.claude/context/current-focus.md` (one line). Confirmed unchanged: README.md, docs/domain.md, .planning/PROJECT.md, ROADMAP.md, ADRs, STATE.md.

## Commits

- 9e5e2abb fix(persistence): log a failed fetch in the de-dup sweep instead of ignoring it
- c3036c3a fix(persistence): route the remaining de-dup fetches through the logged seam
- caeb2c63 test(persistence): pin tie and clock-skew behavior of the de-dup winner rule
- d700ec45 docs: record the de-dup winner-rule tests and logged fetch failures

All tagged `[quick-261130-e6q]`. Nothing pushed.

## Open items

See open-questions.md "Deduplication tie-break and fetch failures": (a) non-deterministic tie-break before CloudKit sync, (b) `fetchOrCreate` inserts a default profile (stamped now) if the profile fetch fails, (c) remaining silent optional-try fetches outside S4, (d) tie-pin assumption.

## Known Stubs

None.

## Threat Flags

None. No new network, auth or file surface; log message holds type, domain, code only (T-e6q-01 mitigated).

## Self-Check: PASSED

Files present: PersistenceFetch.swift, PersistenceFetchTests.swift, this SUMMARY. Commits 9e5e2abb, c3036c3a, caeb2c63, d700ec45 present in `git log`.
