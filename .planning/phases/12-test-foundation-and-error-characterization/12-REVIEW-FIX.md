---
phase: 12
fixed_at: 2026-12-07T12:05:00Z
review_path: .planning/phases/12-test-foundation-and-error-characterization/12-REVIEW.md
iteration: 1
findings_in_scope: 5
fixed: 5
skipped: 0
status: all_fixed
---

# Phase 12: Code Review Fix Report

**Fixed at:** 2026-12-07
**Source review:** .planning/phases/12-test-foundation-and-error-characterization/12-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 5 (fix_scope `critical_warning`: 0 critical, 5 warning)
- Fixed: 5
- Skipped: 0
- Out of scope, left open in REVIEW.md: IN-01, IN-02, IN-03, IN-04

## Fixed Issues

### WR-01: `seedNewerThanAppStore` skips the release-and-checkpoint protocol that `seedValidStore` documents as required

**Files modified:** `drinkpulseTests/Domain/Persistence/StoreFailureFixture+Recipes.swift`
**Commit:** 1be77cb0
**Applied fix:** The seed now creates and saves its container inside `autoreleasepool` and then calls `waitForWalCheckpoint(of:)`, the same protocol as `seedValidStore`. The doc comment names the shared protocol.

### WR-02: `GoldenSchemaCheck.changedLines` set-based diff can return an empty diff for a real structural change

**Files modified:** `drinkpulseTests/Domain/Persistence/GoldenSchemaVerdict.swift`, `drinkpulseTests/Domain/Persistence/GoldenSchemaVerdictTests.swift`
**Commit:** 2c8d1427
**Applied fix:** Adapted from the review. Instead of `CollectionDifference`, every property line is qualified with its entity (`Sample: A amount ...`) before the set diff. Within one schema (entity, property) is unique, so the set diff stays exact and keeps document order. Changed lines now read `- Sample: A amount ...`. Existing expectations were updated and a new test (`removedLineThatAnotherEntityAlsoHas_stillShowsInChangedLines`) pins the "same line in two entities" case.

### WR-03: Absolute temp paths can leak into failure output through `#expect` sub-expression expansion

**Files modified:** `drinkpulseTests/Domain/Persistence/StoreFailureFixtureTests.swift`, `drinkpulseTests/Domain/Persistence/StoreErrorShapeTests+Variants.swift`
**Commit:** 4d4b5ebc
**Applied fix:** Every `#expect`/`#require` that had a URL, a `.path` call or a URL-taking helper call in its expression now receives a precomputed scalar (`Bool`, `Int?`, `[String]`). Added a private `exists(_:)` helper. The rule is stated in a comment above `expectPostcondition`.

### WR-04: `StoreMetadataReader.read` reports any non-row step result as `.noRow`

**Files modified:** `drinkpulseTests/Domain/Persistence/StoreMetadataReader.swift`, `drinkpulseTests/Domain/Persistence/StoreMetadataReaderTests.swift` (new)
**Commit:** fb2beab6
**Applied fix:** New `ReadError.step(Int32)`. `SQLITE_DONE` maps to `.noRow`, any other non-`SQLITE_ROW` code maps to `.step(rc)`. Added `sqlite3_busy_timeout(db, 1000)` in `read` only (`probe` is unchanged, so pinned result codes stay exact). New test file covers `.noRow` (empty `Z_METADATA`) and `.prepare(SQLITE_ERROR)` (table missing). A `.step` case cannot be provoked deterministically, so it has no test.

### WR-05: Structural fingerprint records only the number of attribute options, not which options

**Files modified:** `drinkpulseTests/Domain/Persistence/SchemaFingerprint.swift`, `drinkpulseTests/Domain/Persistence/GoldenSchemaTable.swift`, `drinkpulseTests/Domain/Persistence/GoldenSchemaTable+V4V5.swift`
**Commit:** 05aba3df
**Applied fix:** `opts=N` became `opts=[name,name]` using sorted `String(describing:)` of each `Schema.Attribute.Option`. Verified first on the iOS 27.2 simulator with a code snippet: the description is the case name (`unique`, `externalStorage`, `spotlight`, ...; `codable` appends its coder). Golden rows were re-pasted mechanically: `opts=0` to `opts=[]` (all rows) and the single `opts=1` (SchemaV1 `id`, unique) to `opts=[unique]`. Entity hashes and digests are unchanged; only the structural text format changed.
**Requires human verification:** the golden table was edited deliberately (a one-time format change, not a schema amendment). Owner should confirm that `git diff` on both golden files shows only `opts=` token changes.

## Verification

Gates ran in the main checkout (`workflow.use_worktrees` is `false`), through Xcode MCP on the iPhone 18 Pro simulator (iOS 27.2). Scoped runs only, no full suite.

- `StoreFailureFixtureTests` (13), `StoreErrorShapeTests` (14), `GoldenSchemaVerdictTests` + `SchemaGoldenHashTests` (14 incl. new test), `StoreMetadataReaderTests` (2, new), `StoreProbeCharacterizationTests` (8), `MigrationPropertyCoverageGuardTests` (6): all passed.
- `BuildProject` with `buildForTesting`: succeeded, zero warnings.
- No file under `drinkpulse/` changed; no Swift file over 300 lines.

A full-suite run is not needed for this change (test-only, Persistence test folder). Owner decides if wanted.

---

_Fixed: 2026-12-07_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
