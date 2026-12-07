---
phase: 12-test-foundation-and-error-characterization
reviewed: 2026-12-07T00:00:00Z
depth: standard
files_reviewed: 30
files_reviewed_list:
  - drinkpulseTests/Domain/Persistence/GoldenSchemaTable+V4V5.swift
  - drinkpulseTests/Domain/Persistence/GoldenSchemaTable.swift
  - drinkpulseTests/Domain/Persistence/GoldenSchemaVerdict.swift
  - drinkpulseTests/Domain/Persistence/GoldenSchemaVerdictTests.swift
  - drinkpulseTests/Domain/Persistence/MigrationFixtures+LegacyV2V3.swift
  - drinkpulseTests/Domain/Persistence/MigrationFixtures+V4.swift
  - drinkpulseTests/Domain/Persistence/MigrationFixtures+V5.swift
  - drinkpulseTests/Domain/Persistence/MigrationFixtures.swift
  - drinkpulseTests/Domain/Persistence/MigrationPlanTests.swift
  - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V1V2.swift
  - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V3V4.swift
  - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage+V5.swift
  - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverage.swift
  - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageGuardTests.swift
  - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests+Assertions.swift
  - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageLegacyTests.swift
  - drinkpulseTests/Domain/Persistence/MigrationPropertyCoverageTests.swift
  - drinkpulseTests/Domain/Persistence/SchemaFingerprint.swift
  - drinkpulseTests/Domain/Persistence/SchemaGoldenHashTests.swift
  - drinkpulseTests/Domain/Persistence/SchemaV99+TestOnly.swift
  - drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift
  - drinkpulseTests/Domain/Persistence/StoreErrorShape.swift
  - drinkpulseTests/Domain/Persistence/StoreErrorShapeTests+Variants.swift
  - drinkpulseTests/Domain/Persistence/StoreErrorShapeTests.swift
  - drinkpulseTests/Domain/Persistence/StoreFailureFixture+Open.swift
  - drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift
  - drinkpulseTests/Domain/Persistence/StoreFailureFixture.swift
  - drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift
  - drinkpulseTests/Domain/Persistence/StoreMetadataReader.swift
  - drinkpulseTests/Domain/Persistence/StoreProbeCharacterizationTests.swift
findings:
  critical: 0
  warning: 5
  info: 4
  total: 9
  necessity: 0
status: issues_found
---

# Phase 12: Code Review Report

**Reviewed:** 2026-12-07
**Depth:** standard
**Files Reviewed:** 30
**Status:** issues_found

## Summary

Phase 12 is test-only. Checked: no production edit under `drinkpulse/` since `d29a465a` (git log on that path is empty). No force-unwraps, no `print`, no Core Data types, no network, no secrets. All files are under 300 lines. SQLite handles are closed in `defer` (finalize before close, correct order). Temp dirs use per-fixture UUIDs, and permissions are restored before removal.

No blocker found. The guards do fire on the cases they target (negative tests on injected rows prove each verdict). Weaknesses are in diagnostics quality, one inconsistent seeding path that can flake, and path leakage through `#expect` expansion. Notes below.

## Warnings

### WR-01: `seedNewerThanAppStore` skips the release-and-checkpoint protocol that `seedValidStore` documents as required

**File:** `drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift:167-190` (compare `66-71`)
**Issue:** `seedValidStore` has a documented reason (lines 59-65) for wrapping the container release in `autoreleasepool` and then calling `waitForWalCheckpoint`: on the iOS 27.2 simulator a just-released container still had a 94-99 KB `-wal`. `seedNewerThanAppStore` creates a `ModelContainer`, saves, and returns with neither measure. The `storeNewerThanApp` fixture is then opened immediately (`StoreFailureFixture.open`) and read via `StoreMetadataReader.read`, while the old container's connection may still be live and checkpointing on another thread. The same hazard that the doc describes applies, so the pinned `unknownDataStoreSchema` outcome and the digest postcondition (`StoreFailureFixtureTests.swift:132-139`) can flake under parallel runs. It also leaves the two seed paths inconsistent.
**Fix:** Route it through the same protocol.
```swift
private static func seedNewerThanAppStore(at url: URL) throws {
    try autoreleasepool {
        let schema = Schema(SchemaV99.models)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        // ... insert + context.save() ...
        _ = container
    }
    try waitForWalCheckpoint(of: url)
}
```

### WR-02: `GoldenSchemaCheck.changedLines` set-based diff can return an empty diff for a real structural change

**File:** `drinkpulseTests/Domain/Persistence/GoldenSchemaVerdict.swift:150-157`
**Issue:** The diff filters golden lines not present in the fresh *set* and vice versa. Property lines carry no entity name, and identical lines occur in several entities (for example `  A uuid type=UUID opt=false orig= hm=- unique=false transf=false codable=false opts=0` is in both `ConsumptionEvent` and `DrinkTemplate`; so are `icon`, `abv`, `category`, `modifiedDate`). Removing `uuid` from `DrinkTemplate` (or moving a property between entities) leaves the line in the fresh set, so `changedLines` is `[]`. The verdict is still `.amended`, so the guard does fire. But the message prints "Changed lines (- golden, + now):" with nothing under it, which is exactly the situation where the developer is told to revert and cannot see what to revert. The entity-reordering and duplicate-count cases are lost the same way.
**Fix:** Diff in order, entity-qualified. Either prefix every property line with its entity when diffing, or use `CollectionDifference`.
```swift
let diff = freshLines.difference(from: goldenLines)
return diff.compactMap { change in
    switch change {
    case .remove(_, let line, _): "- \(line)"
    case .insert(_, let line, _): "+ \(line)"
    }
}
```
Add a verdict test for "remove a line that another entity also has".

### WR-03: Absolute temp paths can leak into failure output through `#expect` sub-expression expansion

**File:** `drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift:36, 61, 79, 86-87, 104, 120-121, 131, 133, 148-149`; `StoreErrorShapeTests+Variants.swift:37-38, 63, 89`
**Issue:** `StoreErrorShape` correctly reduces every operand to `Bool`/`Int` first, because (its own comment, lines 76-78) the macro prints operands and the measured error text held `NSFilePath`. These other tests do not follow that rule. Examples: `#expect(!FileManager.default.fileExists(atPath: removed.path))`, `#expect(size(sidecar(store, "-shm")) == nil)`, `#expect(try StoreMetadataReader.read(at: store).identifiers == ["5.0.0"])`, `#expect(first != second)` (URLs). On failure, Swift Testing records the evaluated sub-expressions, so `removed.path` or the store `URL` (container path with the macOS user name) appears in the issue and in the `.xcresult`. The data is synthetic, but the stated privacy rule (no paths in failure output) is not met here.
**Fix:** Evaluate to a value first, then expect on the scalar.
```swift
let stillExists = FileManager.default.fileExists(atPath: removed.path)
#expect(!stillExists, "fixture directory for \(category) must be removed")

let shmBytes = size(sidecar(store, "-shm"))
#expect(shmBytes != nil, "-shm must stay so the read-only probe reaches rc 11")
```
Do the same for `first != second` (compare `.lastPathComponent`, or a `Bool`).

### WR-04: `StoreMetadataReader.read` reports any non-row step result as `.noRow`

**File:** `drinkpulseTests/Domain/Persistence/StoreMetadataReader.swift:82`
**Issue:** `guard sqlite3_step(statement) == SQLITE_ROW else { throw ReadError.noRow }` collapses `SQLITE_DONE` (genuinely no row) with `SQLITE_BUSY`, `SQLITE_CORRUPT`, `SQLITE_IOERR` etc. The header promises "thrown values carry only SQLite result codes" and `probe` pins exact codes, but `read` loses the code at the one step where a transient lock or corruption can occur. `SchemaFingerprint.store(for:)` reads while a live container holds the file and no busy timeout is set, so a `SQLITE_BUSY` would surface as a misleading "noRow" in the golden guard. Phase 14 plans to move this file into production, which makes the conflation worth fixing now.
**Fix:**
```swift
case step(Int32)   // new ReadError case
let stepRC = sqlite3_step(statement)
guard stepRC != SQLITE_DONE else { throw ReadError.noRow }
guard stepRC == SQLITE_ROW else { throw ReadError.step(stepRC) }
```
Consider `sqlite3_busy_timeout(db, 1000)` right after open.

### WR-05: Structural fingerprint records only the number of attribute options, not which options

**File:** `drinkpulseTests/Domain/Persistence/SchemaFingerprint.swift:61`
**Issue:** `" opts=\(attribute.options.count)"` pins the count. Swapping one option for another (for example `.externalStorage` to `.spotlight`, or changing a `.transformable(by:)` transformer) on a shipped schema keeps the structural text identical. The only catch is then the store-hash comparison, which yields `.storeHashChanged`, and that message says "OS/SwiftData hash change ... Verify migration tests, then regenerate golden table". The wording `evaluate` documents as the path for an OS change is the wrong guidance for an amendment, and it relies on the developer reading the trailing "If git diff shows any change under drinkpulse/Domain/" line. `isUnique` is already emitted separately, so the count adds no information for `.unique`.
**Fix:** Emit a sorted description of the options (verify first that `Schema.Attribute.Option` has a stable `String(describing:)` on iOS 27; if not, map the known cases by hand) and re-paste the golden rows once, deliberately:
```swift
+ " opts=[\(attribute.options.map { String(describing: $0) }.sorted().joined(separator: ","))]"
```
Golden rows must be regenerated by the owner for this change, so treat it as a deliberate one-time golden update.

## Info

### IN-01: Unremoved temp store in `makeContainer_opensCleanStore`

**File:** `drinkpulseTests/Domain/Persistence/StoreBootstrapTests.swift:24-31`
**Issue:** The test creates `<UUID>.sqlite` (plus `-wal`/`-shm`) in the temp folder and never removes it, unlike every other test in the persistence folder. Pre-existing pattern in this file, but it is in the reviewed scope. `makeTempStoreURL()` here also duplicates `MigrationFixtures.makeTempStoreURL()`.
**Fix:** Add `defer { MigrationFixtures.removeStoreFiles(at: url) }` and use `MigrationFixtures.makeTempStoreURL()`.

### IN-02: `overwriteLastFullPage` leaks file handles on a throwing path

**File:** `drinkpulseTests/Domain/Persistence/StoreProbeCharacterizationTests.swift:125-139`
**Issue:** `reader` is closed only on the success path (a throw from `read` leaves it open), and `writer` is not closed if `seek` or `write` throws. The `#require` calls between open and close are also exits. Short-lived test process, so impact is low.
**Fix:** `defer { try? reader.close() }` / `defer { try? writer.close() }` (with a comment that a close failure is ignorable), or use `FileHandle.read`/`write` inside `withExtendedLifetime`.

### IN-03: `fileSize` swallows attribute errors, so the WAL wait can end early

**File:** `drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift:78, 118-121`
**Issue:** `fileSize` returns `nil` both for "file absent" and for "`attributesOfItem` failed" (`try?`). `waitForWalCheckpoint`'s `while let bytes = fileSize(wal), bytes > 0` treats `nil` as "checkpointed". A transient attribute failure would end the wait with rows still in the `-wal`, which is the false-pass scenario the wait exists to prevent (for `truncated` it silently weakens the fixture). Very unlikely in practice.
**Fix:** Distinguish absent (`fileExists == false`) from unreadable and throw `.walNotCheckpointedAfterRelease` (or a new case) on the latter.

### IN-04: Live-container probe test compares file sizes of files a live container still owns

**File:** `drinkpulseTests/Domain/Persistence/StoreProbeCharacterizationTests.swift:25-33`
**Issue:** `#expect(before == after)` asserts main, `-wal` and `-shm` sizes are unchanged across two probes while the seeding container is alive. If SwiftData does any deferred background work (auto-checkpoint, history cleanup) between the two `sizes(of:)` calls, the test fails for a reason unrelated to the probe's read-only guarantee. The 200 literal at line 31 also duplicates `largeEventCount`. Low risk, but this is the one assertion in the suite whose result depends on another actor's timing.
**Fix:** Use `#expect(count.firstText == String(StoreFailureFixture.largeEventCount))`. Keep the size check, but if it ever flakes compare only the main file size and `-wal` size growth (`after >= before`) instead of equality.

---

_Reviewed: 2026-12-07_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
