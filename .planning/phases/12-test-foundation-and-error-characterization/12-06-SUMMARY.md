---
phase: 12-test-foundation-and-error-characterization
plan: 06
subsystem: testing
tags: [phase-gate, living-docs, swiftdata, persistence, devlog, full-suite-decision]

requires:
  - phase: 12-test-foundation-and-error-characterization
    provides: "Plans 12-01 to 12-05: fixture builder, error-shape tripwires, golden schema table, V1-V5 coverage guard"
provides:
  - "Phase 12 gate evidence: scoped Persistence set (15 suites) 100/100 and unit target 1310/1310 on the iPhone 18 Pro iOS 27.2 simulator, 0 warnings"
  - "docs/architecture.md subsection 'Persistence test foundation (Phase 12)' with a link to 12-ERROR-SHAPES.md"
  - "DEVLOG Phase 12 entry with the owner's full-suite decision (unit only) and the measured C4 result"
  - "ROADMAP Phase 12 owner-decisions line rewritten to locked D-01; 12-06 ticked"
  - "current-focus and open-questions updated (C3/C4 resolved, Phase 15 device digest cross-check and sidecar device behaviour open)"
affects: [phase-13 UI-test stabilization, phase-14 store classifier, phase-15 device acceptance, phase-17 SchemaV6]

actuals:
  tokens: 2700
  tasks: 3
  commits: 2
plan_head_before: 153b5e0a7fc8e6afce4939d77160dfabb5862d2f
plan_head_after: 0c72e21943f8120ed872e3d41bc7163b11029f55

tech-stack:
  added: []
  patterns:
    - "Unit-target run through Xcode MCP RunSomeTests: one entry per drinkpulseTests suite (taken from GetTestList), because a target-only identifier is rejected"

key-files:
  created:
    - .planning/phases/12-test-foundation-and-error-characterization/12-06-SUMMARY.md
  modified:
    - docs/architecture.md
    - docs/DEVLOG.md
    - .planning/ROADMAP.md
    - .claude/context/current-focus.md
    - .claude/context/open-questions.md

key-decisions:
  - "Owner chose the unit target only for the Phase 12 full-suite decision (2026-12-07); the full suite and UI tests were not run"
  - "Persistence test foundation placed as a ### subsection at the end of the Persistence bootstrap section of architecture.md, with a link to 12-ERROR-SHAPES.md instead of a copy of the table (D-11)"
  - "C3 and C4 are recorded as resolved in a new open-questions section (no earlier C3 item existed there); the two device-only items stay open"

requirements-completed: [FOUND-01, FOUND-02, FOUND-03, FOUND-04]

coverage:
  - id: D1
    description: "Scoped Persistence gate: all 15 named suites run and pass on the iPhone 18 Pro iOS 27.2 simulator, including 8 openingFixture_producesPinnedOutcome cases plus 6 variants under StoreErrorShapeTests"
    requirement: FOUND-01
    verification:
      - kind: unit
        ref: "Xcode MCP RunSomeTests, 15 suites, 100/100 passed; xcresult Test-drinkpulse-2026.12.07_12-30-29 (86 test functions, iPhone 18 Pro 27.2)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Owner's full-suite choice (unit) executed: whole drinkpulseTests target green"
    requirement: FOUND-03
    verification:
      - kind: unit
        ref: "Xcode MCP RunSomeTests, all 111 drinkpulseTests suites, 1310/1310 passed; xcresult Test-drinkpulse-2026.12.07_12-32-23 (1100 test functions, 0 failed, iPhone 18 Pro 27.2)"
        status: pass
    human_judgment: false
  - id: D3
    description: "AGENTS.md mechanical gates: 0 build warnings, no Swift file over 300 lines, no drinkpulse/ change since d29a465a, no Core Data in drinkpulseTests, no SchemaV99 in drinkpulse, no print call in the Persistence tests"
    requirement: FOUND-02
    verification:
      - kind: other
        ref: "GetBuildLog severity warning (0 entries); XcodeRefreshCodeIssuesInFile on the last-touched Phase 12 files (0 issues); 12-06-PLAN Task 1 acceptance greps"
        status: pass
    human_judgment: false
  - id: D4
    description: "architecture.md subsection and living docs reflect Phase 12 (DEVLOG, ROADMAP D-01 line, current-focus, open-questions), no absolute paths"
    requirement: FOUND-04
    verification:
      - kind: other
        ref: "12-06-PLAN Task 1 and Task 3 acceptance and verify commands (all exit 0)"
        status: pass
    human_judgment: false
  - id: D5
    description: "Wording and accuracy of the living-doc text"
    requirement: FOUND-02
    human_judgment: true
    rationale: "Prose quality and completeness of the docs is a judgment call for the verifier"

duration: 4min
completed: 2026-12-07
status: complete
---

# Phase 12 Plan 06: Phase gate, full-suite decision and living docs Summary

**Phase 12 gate closed: the 15-suite Persistence set passed 100/100 and the whole unit target passed 1310/1310 on the iPhone 18 Pro iOS 27.2 simulator, with 0 warnings. The owner chose a unit-only run. architecture.md now describes the persistence test foundation, and DEVLOG, ROADMAP (with the locked D-01 wording), current-focus and open-questions record the outcome.**

## Performance

- **Duration:** about 4 min
- **Started:** 2026-12-07T11:30:00Z
- **Completed:** 2026-12-07T11:34:06Z
- **Tasks:** 3 (Task 2, the checkpoint, was answered by the owner before dispatch)
- **Files modified:** 5 docs (no code)

## Accomplishments

- **Phase gate (Task 1):**
  - Xcode MCP `RunSomeTests` ran all 15 named Persistence suites: 100/100 passed.
  - The xcresult shows 86 test functions on the iPhone 18 Pro with iOS 27.2. The active destination was confirmed with `XcodeListRunDestinations`.
  - `StoreErrorShapeTests` ran its 8 category cases and 6 variants.
  - `GetBuildLog` at warning severity reported 0 entries. `XcodeRefreshCodeIssuesInFile` reported 0 issues on the files that 12-03 and 12-05 touched last.
  - The file-size check, the `drinkpulse/` diff check, the Core Data check, the SchemaV99 check and the print check all pass (see Deviations for the print check).
- **architecture.md:** new subsection "Persistence test foundation (Phase 12)". It covers:
  - the fixture builder and the reader;
  - the error-shape tripwires, with a link to `12-ERROR-SHAPES.md` and the rule that the tests are the source of truth;
  - the golden table, with its AMENDED and OS-change verdicts, the never-regenerate rule and V5 pinned until Phase 17;
  - the per-property coverage guard;
  - the D-01 rule (no Core Data).
- **Full-suite decision (Task 2):** the owner chose **unit**, recorded as "owner chose unit-only, 2026-12-07".
  - The whole `drinkpulseTests` target ran: one `RunSomeTests` call with all 111 suites. 1310/1310 passed.
  - The xcresult reports `Passed`, with 1100 test functions, 0 failed and 0 skipped, on the iPhone 18 Pro with iOS 27.2.
  - There were no failures, so there was nothing to sort into pre-existing flakes and Phase 12 regressions.
  - `RunAllTests` was not started, and no UI test ran.
- **Living docs (Task 3):**
  - **DEVLOG:** appended a Phase 12 entry covering what was added, the measured C4 result, the decisions and rejected alternatives, the test results with the owner's choice, and the open items.
  - **ROADMAP:** 12-06 is ticked. The owner-decisions line now states D-01.
  - **current-focus:** a new top status says Phase 12 is pending verification and names the Phase 14 and Phase 17 inputs.
  - **open-questions:** a new section marks C3 and C4 as resolved and keeps two items open: the Phase 15 device digest cross-check and the sidecar behaviour on a device.
- README.md and .planning/PROJECT.md were checked and left unchanged. Phase 12 adds no feature, no stack item and no scope change, and nothing they state became false.
- No UI test is required: the phase adds no user-facing behaviour.

## Task Commits

1. **Task 1 (tracer): phase gate and architecture.md subsection**: `f9bd418b` (docs)
2. **Task 2: owner full-suite decision**: no commit. The owner answered "unit" before dispatch; the run result is recorded here and in DEVLOG.
3. **Task 3: DEVLOG, ROADMAP, current-focus, open-questions**: `0c72e219` (docs)

Tracer gate: end-of-phase mode with automated verify. The scoped run passed before the architecture edit. The edit changed only docs, and the file-size check was re-run after the commit and passed.

## Files Created/Modified

- `docs/architecture.md`: "Persistence test foundation (Phase 12)" subsection
- `docs/DEVLOG.md`: appended Phase 12 entry (0 lines deleted)
- `.planning/ROADMAP.md`: D-01 owner-decisions line, 12-06 ticked
- `.claude/context/current-focus.md`: new Phase 12 status on top; the previous status is now marked Historical
- `.claude/context/open-questions.md`: new v1.5 Phase 12 section

## Decisions Made

See `key-decisions` in the frontmatter.

## Deviations from Plan

**1. [Rule 1 - Check defect] The `print(` acceptance grep matches identifiers, not calls**
- **Found during:** Task 1
- **Issue:** `grep -rnF "print(" drinkpulseTests/Domain/Persistence` matched `FreshSchemaFingerprint(` and `freshFingerprint(`, which are substrings in `GoldenSchemaVerdictTests.swift` and `SchemaGoldenHashTests.swift`. As written, the gate exits 1.
- **Resolution:** the intended check was re-run with a word boundary: `grep -rnE '(^|[^A-Za-z0-9_])print\(' ...` returns no match. `debugPrint(`, `dump(` and `NSLog(` also have no match. No print call exists. The test code was not renamed, because the plan makes no code changes.
- **Files modified:** none

**2. [Rule 3 - Tooling] A unit-target run needs per-suite identifiers**
- **Found during:** Task 2
- **Issue:** `RunSomeTests` with `{targetName: "drinkpulseTests", testIdentifier: "drinkpulseTests"}` failed with "Test 'drinkpulseTests' not found in target 'drinkpulseTests'".
- **Resolution:** the 111 drinkpulseTests suite names were taken from the `GetTestList` full list and passed in one call. Every suite of the target ran (1310 results, 0 not run).

**Total deviations:** 2 (1 check defect, 1 tooling). **Impact:** none. Every gate holds.

## TDD Gate Compliance

Not applicable. This is a docs and verification plan: no behaviour-adding task, no `tdd="true"` task, and no source file changed.

## Issues Encountered

None.

## Known Stubs

None.

## Threat Flags

None.
- T-12-16: the added doc lines contain no absolute path, no error description and no user data (checked by the acceptance grep).
- T-12-17: the owner's choice and its result are recorded in DEVLOG and in this summary.

## User Setup Required

None.

## Next Phase Readiness

- Phase 12 is ready for the GSD verify/complete step. The ROADMAP phase checkbox is left for that step.
- Phase 14 inputs: `StoreFailureFixture`, `StoreMetadataReader`, `PinnedOutcome` / `StoreErrorShape.expect`, `12-ERROR-SHAPES.md`, and the golden digests as the known-schemas list.
- Open for later phases: the golden V5 digest versus the device store (Phase 15), and the sidecar and permission rows, which are UNVERIFIED on a device.

## Self-Check: PASSED

- `docs/architecture.md`, `docs/DEVLOG.md`, `.planning/ROADMAP.md`, `.claude/context/current-focus.md` and `.claude/context/open-questions.md` exist and differ from d29a465a (4 of 4 Task 3 files).
- Commits `f9bd418b` and `0c72e219` are ancestors of HEAD.
- Task 1 acceptance:
  - "Persistence test foundation" appears once in architecture.md, and "12-ERROR-SHAPES.md" appears once.
  - Nothing under `drinkpulse/` changed, and no untracked file exists there.
  - No Core Data in drinkpulseTests and no SchemaV99 in drinkpulse.
  - Word-boundary print check: no match.
  - No file is over 300 lines.
  - 0 warnings.
- Task 3 verify and acceptance:
  - The DEVLOG diff adds lines and deletes none.
  - The Phase 12 line cites D-01 and SQLite3, and no longer allows Core Data metadata reads.
  - The diff adds "Phase 12" and "full suite" lines to DEVLOG and a "Phase 15" line to open-questions.
  - No absolute path was added, and the old D1 wording is gone.
