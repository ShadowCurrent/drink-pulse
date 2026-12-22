---
phase: 15-store-recovery-restore-and-surfacing
plan: 01
subsystem: persistence
tags: [swiftdata, migration, recovery, cryptokit, identity, crash-guard]

requires:
  - phase: 14-store-recovery-hardening-safety-net
    provides: RecoveryManifest, RecoveryRetention, StoreFileOps, StoreFileSet, StoragePreflight, QuiescentStoreReader, CurrentSchemaDigest
provides:
  - RecoveredRecords, the source-neutral value for preview, merge and export, with assignedIdentity
  - RecoveredCopyCatalog (list, store URL, handled date, delete)
  - RecoveredCopyReader (scratch copy through MigrationPlan into plain values)
  - RecoveredCopyLoader and RecoveredReadMarker (a read that ended the process is not repeated on its own)
  - RecoveredScratch.sweep for leftovers in the temporary directory
  - ADR 0018, status Proposed
affects: [15-03, 15-04, 15-05]

actuals:
  tokens: 25358
  tasks: 5
  commits: 8

plan_head_before: b113c0fd863afee0836455e91039a1664d247f17
plan_head_after: efa1a0bcb5a068a844185016964884f11fa7d3e3

tech-stack:
  added: []
  patterns:
    - "A schema version is recognised by its model-version digest, never by version identifiers"
    - "An id becomes a path only when the directory listing contains it"
    - "A marker file on disk before work that can end the process"

key-files:
  created:
    - drinkpulse/Domain/DataTransfer/RecoveredRecords.swift
    - drinkpulse/Domain/DataTransfer/RecoveredRecords+Identity.swift
    - drinkpulse/Domain/Persistence/Recovery/RecoveredCopyCatalog.swift
    - drinkpulse/Domain/Persistence/Recovery/RecoveredCopyReader.swift
    - drinkpulse/Domain/Persistence/Recovery/RecoveredCopyLoader.swift
    - drinkpulse/Domain/Persistence/Recovery/RecoveredReadMarker.swift
    - drinkpulse/Domain/Persistence/Recovery/RecoveredScratch.swift
    - drinkpulseTests/Domain/DataTransfer/RecoveredRecordsTests.swift
    - drinkpulseTests/Domain/Persistence/Recovery/RecoveredCopyFixture.swift
    - drinkpulseTests/Domain/Persistence/Recovery/RecoveredCopyCatalogTests.swift
    - drinkpulseTests/Domain/Persistence/Recovery/RecoveredCopyReaderTests.swift
    - drinkpulseTests/Domain/Persistence/Recovery/RecoveredCopyReaderTests+Identity.swift
    - drinkpulseTests/Domain/Persistence/Recovery/RecoveredCopyLoaderTests.swift
    - docs/decisions/0018-restore-policy-and-missing-profile.md
  modified:
    - drinkpulse/Domain/DataTransfer/ExportRecord.swift
    - drinkpulse/Domain/DataTransfer/TemplateRecord.swift
    - drinkpulse/Domain/DataTransfer/ProfileRecord.swift
    - drinkpulse/Domain/Persistence/CurrentSchemaDigest.swift
    - drinkpulse/Domain/Persistence/RecoveryManifest.swift
    - drinkpulse/Domain/Persistence/StoreCopyExport.swift
    - drinkpulseTests/Domain/Persistence/CurrentSchemaDigestTests.swift

key-decisions:
  - "Stored identity is decided by the model-version digest of the scratch copy against a run-time SchemaV1 digest; production stores always carry the identifier 1.0.0"
  - "An unreadable digest fails the read with versionUnreadable, because a wrong guess duplicates drinks or gives random identities"
  - "The owner accepted the content match for rows without a stored uuid only (assignedIdentity)"
  - "D-21 and D-23 changed with the owner's approval: no real recovered copy exists; 15-05 rehearses the restore on the simulator with the pre-migration backup placed as a recovered copy"
  - "On the iPhone there is nothing to restore; the owner checks there only that the app works normally and shows no recovery card"
  - "The container copy stays with the owner until the acceptance in 15-05 and is then deleted (D-22)"

requirements-completed: []

coverage:
  - id: D1
    description: "A copy written by any shipped schema is read into plain values, and the original stays byte-identical"
    requirement: "REC-08"
    verification:
      - kind: unit
        ref: "RecoveredCopyReaderTests, RecoveredCopyCatalogTests"
        status: pass
    human_judgment: false
  - id: D2
    description: "Rows without a stored uuid get the same uuid at every read; stored uuids are kept, also in a store written the production way"
    requirement: "REC-09"
    verification:
      - kind: unit
        ref: "RecoveredCopyReaderTests+Identity, RecoveredRecordsTests"
        status: pass
    human_judgment: false
  - id: D3
    description: "Crash guard, handled date, delete and sweep"
    requirement: "REC-10"
    verification:
      - kind: unit
        ref: "RecoveredCopyLoaderTests, RecoveredCopyCatalogTests, RecoveryRetentionTests"
        status: pass
    human_judgment: false
  - id: D4
    description: "Migration of real data from an older schema"
    verification: []
    human_judgment: true
    rationale: "No such real store exists any more; only synthetic fixtures cover it"

duration: 18min
completed: 2026-12-22
status: complete
---

# Phase 15 Plan 01: Reading Layer for Recovered Copies Summary

**A recovered copy is read through the real migration plan on a scratch copy into plain values, with content-derived uuids for rows that
never stored one and an on-disk marker that stops a crash loop. No screen uses it yet; that is 15-03.**

## Performance

- **Duration:** 18 min for Tasks 3 to 5 (2026-12-22T20:47:05Z to 21:04:47Z). Tasks 1 and 2 were done before by the orchestrator, not timed.
- **Tasks:** 5 of 5 (1 and 2 by the orchestrator with the owner, 3 to 5 here)
- **Files changed:** 24 (1773 insertions, 18 deletions), without the bookkeeping commits
- **Estimate and actual:** 75 000 tokens estimated, 25 358 in the realized diff (characters / 4)

## Rehearsal (Tasks 1 and 2, D-23)

The container copy has **no `RecoveredStores` folder**, and the owner has no other phone. The known pre-v1.5 snapshot no longer exists. The
cause is not known. With the owner's approval the rehearsal used the pre-migration backup and the live store in its place.

| Store | Files | Version identifiers | Opened | Drinks | Distinct uuids | Templates | Profiles | Rows outside `ImportValidation` |
|-------|-------|---------------------|--------|--------|----------------|-----------|----------|---------------------------------|
| Live store | 3 | `["1.0.0"]` | yes | 219 | 219 | 0 | 1 | 0 |
| Backup 1 | 3 | `["1.0.0"]` | yes | 218 | 218 | 0 | 1 | 0 |

- Backup against live: 0 new by uuid, 218 existing by uuid, 0 new drinks with equal content.
- Both have the same model-version digest, stored uuids and no null uuid.
- **What it proves:** real data at the current schema can be read. **What it does not prove:** a migration of real data from an older
  schema. Only synthetic fixtures cover that.
- The original files were byte-identical before and after, no scratch folder was left, and the working tree was clean.
- **Owner's answer on the content match** for rows of the first schema: "accepted". Stored-identity rows need none (0 with equal content).
  15-03 implements exactly this.

## How Stored Identity Is Detected

1. The reader takes the `NSStoreModelVersionHashesDigest` of the scratch copy before the container opens and migrates it.
2. It takes the same digest of an empty SchemaV1 store, created at run time inside the scratch folder (`CurrentSchemaDigest.read(schema:)`).
3. Equal: no stored identity, every drink and template uuid is derived. Different, and the store opened through `MigrationPlan`: stored uuids stay.
4. Either digest missing: the read fails with `versionUnreadable`. A file that is no store at all still fails as `openFailed`.

`read_keepsStoredUUIDs_ofAStoreWrittenTheProductionWay` pins it. It first checks that the fixture, written with the unversioned production
`Schema([...])`, carries `["1.0.0"]`, then that the stored uuids are kept and `assignedIdentity` is empty.

## Task Commits

1. **Task 3: Read one copy:** `2de44eab` (test), `007348dc` (feat)
2. **Task 4: Stable identity:** `20b154da` (test), `59f3285c` (feat)
3. **Task 5: Marker, sweep, handled state, delete, ADR:** `61591234` (test), `071e9a3b` (feat), `4d9bc784` (docs)
4. **Living docs:** `efa1a0bc` (docs)

## Red-Phase Evidence

Assessed by hand from the xcresult files, because the GSD evidence classifier does not support Xcode output (decision of 12-01).

| Task | Run | Examples of the failure lines |
|------|-----|-------------------------------|
| 3 | 40 test cases, 36 failed, all assertions | First one: `catalog.entries().map(\.id)` was `[]` |
| 4, first run | 40 cases: 5 failed, 27 passed, 8 not run | `identity_matchesTheGoldenValue`, `identity_doesNotDependOnRecordOrder`, `identity_isAssignedOnlyWhereNoneIsStored` |
| 4, second run by test name | 11 cases, 6 failed | `read_keepsStoredUUIDs_ofAStoreWrittenTheProductionWay`: the `["1.0.0"]` check passed, then both stored uuids were replaced |
| 5 | 51 cases, 32 failed, all assertions | `RecoveredCopyLoaderTests.swift:51` `reads.ids` was `["copy"]`; `:91` nothing on disk; `RecoveredCopyCatalogTests.swift:112` `[nil]` |

- The Task 4 stub used the plan's identifier rule on purpose, so its red run shows that this rule loses stored uuids.
- Tests that passed in a red run: in Task 3 four that an empty result satisfies; in Task 4 five that also hold under the wrong rule, and
  `identity_changesWithEachField`, which a random uuid satisfies; in Task 5 `load_readsRealCopies` and the tests from Task 3.
- `records_keepTheNewest_ofEqualUUIDs` and `read_returnsNil_whenTheScratchFolderCannotBeMade` were added with the implementation and were
  not seen red. They cover existing behavior.

## Verification Results

| Check | Result |
|-------|--------|
| Task 3 verify line, also the tracer re-run on `007348dc` | Exit 0: 21 tests in 2 suites |
| Task 4 verify line | Exit 0: 30 tests in 2 suites |
| Task 5 verify line 1 | Exit 0: 43 tests in 3 suites |
| **Task 5 verify line 2** | **Exit 1.** `BUILD SUCCEEDED`, but "appintentsmetadataprocessor ... warning: Metadata extraction skipped" matches `warning:`. It is the known toolchain line and the only match. Swift files over 300 lines: 0 |
| Final MCP run, 9 test classes | 134 of 134 passed, 0 not run; build log without warnings |

The three test lines print `error:`, which the plan's `fails_when` text names. Every such line is a `CoreData: error:` log of a test that
opens a damaged store on purpose. No test failed.

**Coverage** (final MCP run, xcresult): 100 % for all seven new files: `RecoveredRecords` 44/44, `RecoveredRecords+Identity` 48/48,
`RecoveredCopyCatalog` 58/58, `RecoveredCopyReader` 68/68, `RecoveredCopyLoader` 26/26, `RecoveredReadMarker` 31/31, `RecoveredScratch`
21/21. No uncoverable line. Changed files: `CurrentSchemaDigest`, `RecoveryManifest`, `ExportRecord` and `ProfileRecord` 100 %. In this scoped
run `StoreCopyExport` shows 74.4 % and `TemplateRecord` 30.8 %; here only a constant and a `nonisolated` keyword changed, and other test
classes were not run.

**Acceptance criteria**

| Criterion | Result |
|-----------|--------|
| `MigrationPlan.self` in the reader >= 1 | 1 |
| `try? context.fetch` in `Recovery/` | Nothing |
| `DataBackupExportTests`, `DataImporterRoundTripTests` | Pass |
| `SHA256` in the identity file >= 1 | 2 |
| `MigrationPlan.swift` and `Schemas` unchanged since `376ad2a7` | Exit 0 |
| `prune_keepsFolderWithoutManifest_andWritesNoManifest` unchanged | Passes; the file has no diff |
| "Only plan 14-04 calls it" == 0 | 0 |
| "Proposed" in ADR 0018 >= 1 | 1 |
| Every test of the three behavior lists | Exists and passes |

## Deviations from Plan

### Changed with the owner or by the orchestrator

**1. Rehearsal without a recovered copy (Tasks 1 and 2, D-21, D-23).** Approved by the owner ("ok", 2026-12-22); facts above. Consequences:
- In 15-05 the full restore is rehearsed on the simulator with the pre-migration backup placed as a recovered copy.
- On the iPhone there is nothing to restore. The owner checks there only that the app works normally and shows no recovery card.
- The container copy stays with the owner until the acceptance in 15-05 and is then deleted (D-22).

**2. [Rule 1 - Bug in the plan] Stored identity by digest, not by version identifiers.**
- **Issue:** Task 4 step 3 reads the version identifiers. Production stores always carry `1.0.0`, so every real copy would have lost its uuids.
- **Same assumption elsewhere:** Task 3 step 5 ("read the version identifiers from the scratch copy") and the last flagged assumption ("a
  store without version identifiers ..."). Neither applies any more.
- **Fix:** as described above. **Commit:** `59f3285c`

### Auto-fixed Issues

**3. [Rule 3 - Blocking] `CurrentSchemaDigest` is `nonisolated`.** The reader runs off the main actor. Behavior is unchanged. A test for its
nil result was added, because nil now decides a read. The file is not in the plan's list. **Commits:** `59f3285c`, `071e9a3b`

**4. [Rule 1 - Bug] Dead branches in the reader.** A profile read from a store always has a clock, so two `??` fallbacks could not run.
The newest profile is now chosen on the model. **Commit:** `071e9a3b`

### Other differences

- `StoreCopyExport.folderPrefix` is new, so the sweep and the export share one constant. The file is not in the plan's list.
- The collapse of equal uuids moved from the reader into `RecoveredRecords`, after the identity step. A JSON source gets the same rule.
- `RecoveredRecordsTests.swift` was created in Task 3, not Task 4. The identity tests of the reader are in an extension file for size.
- Extra tests: evidence cannot be marked as handled, failed delete, sweep continues after a failure, marker that cannot be cleared, missing
  `-shm`, both unreadable digests, a real good and a real bad copy behind the loader.
- One MCP test run was started on a second Xcode entry of the same project whose destination was "Any iOS Device". It ended without running
  a test and no physical iPhone was used. All later runs used the entry with the iPhone 18 Pro simulator.

## Threat Mitigations

T-15-03 to T-15-06 are implemented and, except the log texts, tested. The logs hold fixed texts and case names only (checked by reading).
T-15-01 and T-15-02 belong to the rehearsal. No new surface outside the threat model.

## Apple Sources

Xcode MCP DocumentationSearch, 2026-12-22, for iOS 27: `ModelContainer.init(for:migrationPlan:configurations:)`;
`ModelConfiguration.init(_:schema:url:allowsSave:cloudKitDatabase:)` with `.none`; "Syncing model data across a person's devices"
(`autoreleasepool`); `autoreleasepool(invoking:)`; CryptoKit `SHA256`; Synchronization `Mutex`; `NSData.WritingOptions.atomic`;
`URL.temporaryDirectory`; "Using the file system effectively"; `FileProtectionType`; "Encrypting Your App's Files"; `ISO8601DateFormatter`;
`Regex.wholeMatch(in:)`.

## Issues Encountered

- Xcode did not run 8 tests of a newly added extension file in the first build that contained it. They ran by full name and in every later
  run. The final run has 0 "not run".

## Known Stubs

None. The types have no caller in the app yet; 15-03 adds it, including the one sweep per launch.

## Not Verified

- A migration of real data from an older schema (see the rehearsal).
- A real process end during a read. The tests write the marker file that such an end would leave.
- A physical device.
- Full test suite: not run. **Proposed to the owner and recommended**, because more than three test classes and Domain code changed.

## Left for the Owner

1. Choose the full suite, unit tests only, or none.
2. Keep the container copy until the acceptance in 15-05, then delete it.

## Next Phase Readiness

15-03 can build the merge and the screen on `RecoveredRecords`, the catalog and the loader. It must call the loader off the main actor, one
read at a time, and call `RecoveredScratch.sweep` once per launch before the first read. REC-08, REC-09 and REC-10 stay open: 15-03 carries
them too. The independent review is arranged by the orchestrator.

## Self-Check: PASSED

All 14 created files exist, all 8 commits are ancestors of HEAD, and every test name of the three behavior lists exists in the test target.
