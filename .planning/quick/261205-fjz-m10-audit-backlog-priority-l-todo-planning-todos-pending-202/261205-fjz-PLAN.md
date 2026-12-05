---
phase: quick-261205-fjz
plan: 01
type: execute
wave: 2
depends_on: ["261205-fjy"]
files_modified:
  - drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme
  - docs/DEVLOG.md
  - .planning/todos/completed/2026-11-19-enable-parallel-testing-for-ui-tests.md
  - .planning/STATE.md
  - .planning/AUDIT-BACKLOG-2026-11-30.md
  - .claude/context/current-focus.md
  - .claude/context/open-questions.md
files_deleted:
  - .planning/todos/pending/2026-11-19-enable-parallel-testing-for-ui-tests.md
autonomous: true

must_haves:
  truths:
    - "In the shared scheme, the drinkpulseUITests TestableReference has parallelizable = YES and the drinkpulseTests TestableReference keeps parallelizable = NO (unit tests stay serial). The scheme diff against HEAD is exactly one added line."
    - "No test plan was created, no Swift file and no project.pbxproj entry changed. shouldAutocreateTestPlan stays YES."
    - "The exact settings were checked against Apple documentation (Xcode MCP DocumentationSearch) and the local man xcodebuild (Xcode 27.2, 27B52), and the sources are recorded in the DEVLOG entry with what Apple documents and what it does not."
    - "The worker cap (owner wish: 2-3 workers) is NOT expressible in the scheme or in a test plan. This is reported plainly as a deviation, with the owner options (CLI flag per measured run, undocumented Xcode user default, or Xcode's own default). The agent does not write any Xcode user default."
    - "BuildProject reports zero warnings. ONE UI class (TodayLimitToleranceUITests, 2 tests) passes on the iPhone 18 Pro simulator, verified from the xcresult device name (a name starting with Clone is recorded as evidence that RunSomeTests honours the scheme setting; a plain name is recorded as inconclusive, not as a failure). RunAllTests was never started and no baseline or full-suite measurement was made."
    - "The owner measurement proposal (baseline plus 2-3 full runs, exact commands, can coincide with audit item M4) and the revert rule (revert if flaky or not faster) are in the DEVLOG entry, the todo resolution and `.claude/context/open-questions.md`."
    - "The config is committed locally (never pushed, no AI attribution). Only after that the todo moves to .planning/todos/completed/, its STATE.md Pending Todos bullet is removed, and the M10 row in AUDIT-BACKLOG-2026-11-30.md reads config done, measurement pending."
  artifacts:
    - path: "drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme"
      provides: "parallelizable = YES on the drinkpulseUITests TestableReference only"
    - path: "docs/DEVLOG.md"
      provides: "appended entry: sources, cap finding, verification, owner measurement proposal, revert rule"
    - path: ".planning/todos/completed/2026-11-19-enable-parallel-testing-for-ui-tests.md"
      provides: "closed todo with a Resolution section noting the pending owner measurement"
  key_links:
    - from: "drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme"
      to: "drinkpulse.xcodeproj/project.pbxproj"
      via: "TestableReference BuildableReference BlueprintIdentifier DEADBEEF000000000000A001 (drinkpulseUITests); a flag attached to the wrong testable would parallelize the unit target or nothing"
    - from: "docs/DEVLOG.md"
      to: ".claude/context/open-questions.md"
      via: "owner measurement and revert rule are stated once in the DEVLOG entry; the open question points at it"
---

<objective>
Owner decision 2026-12-05 (item text is the contract; there is no CONTEXT.md for a quick item), D-FJZ-01: "config only, owner measures". Enable XCTest parallel testing (simulator clones) for `drinkpulseUITests` ONLY (D-FJZ-02: `drinkpulseTests` stays `parallelizable = "NO"`), put the setting in the project so Xcode MCP `RunAllTests` / `RunSomeTests` can pick it up, and prove with one UI class that the wiring still works. The agent measures nothing: no baseline, no full suite (AGENTS.md: agents never start the full suite; they propose it).

Audit item M10, todo `.planning/todos/pending/2026-11-19-enable-parallel-testing-for-ui-tests.md`. Why: the full suite takes about 25 minutes and UI tests are most of it (158 tests, 59 files, one launch each, run serially). Each launch gets a fresh in-memory store under `-dp_uitest` (`drinkpulse/UITestSeed.swift`), so the tests are already isolated and need no rewrite.

Findings the planner already established on 2026-12-05 (re-verify cheaply in Task 1, do not trust blindly, and cite what you actually looked up):
- Apple documentation (Xcode MCP DocumentationSearch): `Testing/Parallelization` covers Swift Testing in-process parallelism only, not XCTest simulator clones. `Xcode/organizing-tests-to-improve-feedback` lists every test plan configuration option; none is a parallel flag or a worker count. No page documents the scheme `parallelizable` attribute.
- `man xcodebuild` (Xcode 27.2, 27B52): `-parallel-testing-enabled [YES | NO]` "Overrides the per-target setting in the scheme"; `-parallel-testing-worker-count number` spawns exactly that many runners and overrides `-maximum-parallel-testing-workers`; `-maximum-parallel-testing-workers number` is a limit; `-parallelize-tests-among-destinations` is for several destinations. `-maximum-concurrent-test-simulator-destinations` (named in the todo) only limits how many of several simulator destination specifiers run at once. It does not limit clones, so it does not apply here.
- The scheme only knows a per-testable boolean `parallelizable`. The caps are command-line flags (above) and, as a local observation from `strings` on Xcode's own binaries (NOT Apple documentation, effect and value type unverified), two Xcode user defaults named `IDEMaxParallelTestingSimulators` and `IDEMaxParallelTestingWorkersMac` that are unset on this Mac. Xcode 27 test plans also carry an undocumented "Parallelization Mode" option; it is not a worker cap and is not adopted.
- Consequence: neither the scheme nor a test plan can hold the 2-3 worker cap (D-FJZ-03 asks for it). A test plan would only add a file for no gain, so the config goes in the shared scheme. The cap gap is reported to the owner, not papered over.

Purpose: UI test wall time drops once the owner measures and keeps the change.
Output: one added scheme line, one DEVLOG entry, the closed todo, and the tracking rows.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@/Users/fempter/Developer/drinkpulse/AGENTS.md
@/Users/fempter/Developer/drinkpulse/.planning/STATE.md
@/Users/fempter/Developer/drinkpulse/.planning/todos/pending/2026-11-19-enable-parallel-testing-for-ui-tests.md
@/Users/fempter/Developer/drinkpulse/drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme

Facts the executor needs (all checked on 2026-12-05):
- Scheme today: `drinkpulseTests` testable has `skipped = "NO"` and `parallelizable = "NO"` on two lines; `drinkpulseUITests` testable (BlueprintIdentifier `DEADBEEF000000000000A001`) has only `skipped = "NO">`, which defaults to serial. `shouldAutocreateTestPlan = "YES"`, no `.xctestplan` in the repo.
- Xcode MCP workspace: call `XcodeListWorkspaces` and take the entry whose path ends with `drinkpulse.xcodeproj`; pass that identifier to every Xcode MCP tool that accepts it. Never hard-code it.
- Active run destination has been the physical iPhone in earlier sessions. Owner rule: iPhone 18 Pro simulator only. Check and switch before the test run, then confirm from the xcresult.
- Xcode MCP has no clean action. The M2 precedent (DEVLOG 2026-12-05 11:20) treats `BuildProject` plus a zero-warning `GetBuildLog` as the clean build. This item changes no build input (only the scheme TestAction), so that is the gate; do not use the `xcodebuild` CLI for it.
- The xcresult summary JSON has `result`, `passedTests`, `failedTests`, `devicesAndConfigurations[].device.deviceName`. Newest results are under `~/Library/Developer/Xcode/DerivedData/drinkpulse-*/Logs/Test/*.xcresult`. Clones, if Xcode makes any, live in the simulator set `~/Library/Developer/XCTestDevices` (empty at planning time).
- UI class for the wiring run: `TodayLimitToleranceUITests` (`drinkpulseUITests/Features/Dashboard/`, 2 tests, green on 2026-12-05, launch-argument datasets, no timing sensitivity). M1 (261205-fjy) puts its UI class in `Features/Settings/`; this item runs after M1 and never at the same time (one UI class per run, one run at a time).
- Known flaky UI classes (audit item L3): `HistoryInteractionUITests`, `ExportUITests`, History calendar and Today dark audits. Do not use them for the wiring run.
- README has no parallelism text (grep count 0), AGENTS.md neither. Neither file changes.
</context>

<tasks>

<task type="auto">
  <name>Task 1: Record the official settings, then enable parallelization for drinkpulseUITests in the shared scheme</name>
  <files>drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme</files>
  <read_first>
    - drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme (lines 39-68, the TestAction)
    - .planning/todos/pending/2026-11-19-enable-parallel-testing-for-ui-tests.md
  </read_first>
  <reversibility rating="reversible">Removing one scheme line restores serial UI tests; `git checkout` on the scheme is a full undo.</reversibility>
  <action>
Per D-FJZ-01, D-FJZ-02 and D-FJZ-03.

1. Verify the settings before editing (AGENTS.md source-of-truth policy). Call `XcodeListWorkspaces` once for the identifier. Run at least two Xcode MCP `DocumentationSearch` queries, for example "XCTest run tests in parallel simulator clones" and "Xcode test plan configuration parallel execution worker count", and note the page titles and uris that came back and what they do and do not cover. If a query now returns an XCTest or Xcode page that documents scheme parallelization or a worker cap, prefer it over the planner findings in the objective and use developer.apple.com only if MCP returns nothing relevant. Then read the local manual with `man xcodebuild | col -b` filtered to the parallel and concurrent flags, and confirm the four flag semantics listed in the objective on Xcode 27.2 (`xcodebuild -version` shows the build). Optionally re-run `strings -a` on `/Applications/Xcode.app/Contents/SharedFrameworks/DVTFoundation.framework/Versions/A/DVTFoundation` for the two `IDEMaxParallelTesting` user default names and `defaults read com.apple.dt.Xcode` for them. Label this explicitly as an undocumented local observation. Do NOT write either default: it is outside the repository, undocumented, its value type and effect cannot be proven by one class, and changing the owner's global Xcode preferences is the owner's call. Keep all of this in working notes for the DEVLOG entry in Task 2.
2. Choose the location: the shared scheme, not a test plan. State the reason in the notes: the scheme and a test plan both lack a worker cap, so a plan adds a file and moves the flag with no benefit; `shouldAutocreateTestPlan` stays `YES`.
3. Edit the scheme with the Edit tool (it is plain XML under xcshareddata, not a project navigator file). The `drinkpulseUITests` testable is the only place in the file where the line `skipped = "NO">` ends with a closing angle bracket, because the unit testable has `skipped = "NO"` followed by its own `parallelizable` line. Replace that one line with two lines: `skipped = "NO"` and `parallelizable = "YES">`, keeping the 12-space indentation, so the result mirrors the unit entry's format and Xcode's serializer has nothing to normalize. Do not touch the unit testable's `parallelizable = "NO"`, the BuildAction, the LaunchAction or `shouldAutocreateTestPlan`.
4. Confirm Xcode accepts the edited file: `XcodeListSchemes` with the workspace identifier must still list `drinkpulse` as the active scheme without an error (Xcode reloads shared scheme files that change on disk). If it errors or the scheme disappears, restore with `git checkout -- drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme` and stop with the error text.
5. Do not create a test plan, do not change any Swift file, and do not change the project file.
  </action>
  <verify>
    <automated>S=drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme; xmllint --noout "$S" && [ "$(xmllint --xpath 'string(//TestableReference[BuildableReference/@BlueprintName="drinkpulseUITests"]/@parallelizable)' "$S")" = YES ] && [ "$(xmllint --xpath 'string(//TestableReference[BuildableReference/@BlueprintName="drinkpulseTests"]/@parallelizable)' "$S")" = NO ] && D=$(git diff --numstat -- "$S") && [ "$(printf '%s' "$D" | awk '{print $1":"$2}')" = "1:0" ] # [HEAD: UI attribute empty, unit NO, diff empty. EXPECT: UI YES, unit NO, diff 1:0 @dbec0ecd]</automated>
    <fails_when>xmllint reports an error, or the UI testable attribute is not YES, or the unit testable attribute is not NO (stripped or flipped by an edit or by Xcode), or the diff against HEAD is not exactly one added line and zero removed lines</fails_when>
  </verify>
  <done>The drinkpulseUITests testable has parallelizable = YES, the drinkpulseTests testable still has NO, the scheme file is well-formed XML and differs from HEAD by exactly one added line, Xcode still lists the drinkpulse scheme, and the doc and man findings (including that no worker cap exists in the scheme or a test plan) are in the working notes.</done>
</task>

<task type="auto">
  <name>Task 2: Prove the wiring with one UI class, write the DEVLOG entry, commit the config</name>
  <files>docs/DEVLOG.md, drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme</files>
  <precondition>No other test run is in flight (`pgrep -fl 'xcodebuild|xctest'` prints nothing) and M1 (261205-fjy) has finished; the iPhone 18 Pro simulator is not in use by another UI run.</precondition>
  <read_first>
    - docs/DEVLOG.md (the last two entries, for the heading and field style)
    - drinkpulseUITests/Features/Dashboard/TodayLimitToleranceUITests.swift
  </read_first>
  <action>
Per D-FJZ-01 (config only, owner measures), D-FJZ-03 and the AGENTS.md rules "agents never start the full suite" and "one UI class per run".

1. Destination: `XcodeListRunDestinations` with the workspace identifier. If the active destination is not the iPhone 18 Pro simulator (iOS 27.x), call `XcodeSwitchRunDestination` with its `displayTitle` and list again to confirm. Never run on the physical iPhone.
2. Build: `BuildProject`, then `GetBuildLog` with severity warning. Required: build succeeded and zero warnings. Record that Xcode MCP has no clean action and the M2 precedent is used.
3. Find the test identifier with `GetTestList` (grep the saved list for `TodayLimitToleranceUITests`), then call `RunSomeTests` once with targetName `drinkpulseUITests` and the class `TodayLimitToleranceUITests`. Never call `RunAllTests`, never run a second class, never start a baseline or any timing run. If the run fails, rerun once; if it fails again, restore the scheme with `git checkout -- drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme`, append a DEVLOG entry saying the attempt was made and reverted with the failure text, commit only the DEVLOG, skip the scheme commit in step 7, and return the failure. Do not change any Swift file.
4. Verify from the xcresult, not from the tool's success message: take the newest `.xcresult` under `~/Library/Developer/Xcode/DerivedData/drinkpulse-*/Logs/Test/` (or the path `RunSomeTests` names) and run `xcrun xcresulttool get test-results summary --path <result>`. Required: result Passed, passedTests 2, failedTests 0, device name contains "iPhone 18 Pro". Record the exact device name. A name starting with "Clone" is direct evidence that Xcode MCP `RunSomeTests` honours the scheme's `parallelizable`, and that clones are made from the iPhone 18 Pro (D-FJZ-03). A plain "iPhone 18 Pro" is inconclusive (a single class may not be distributed, or MCP may ignore the flag) and is recorded as such, not as a failure. Say in the entry that one class cannot prove a speedup; that is the owner's measurement. Then run `xcrun simctl --set ~/Library/Developer/XCTestDevices list devices` and record whether clone devices exist afterwards (empty at planning time), so the owner knows where clones live.
5. Re-check that Xcode did not rewrite the scheme during build and test: repeat the Task 1 gate. If Xcode stripped the unit testable's explicit `parallelizable = "NO"` (DEVLOG 2026-06 precedent, an incidental strip written by xcodebuild), restore that line so the diff is again exactly the one added line.
6. Append one entry at the end of `docs/DEVLOG.md` (English only, never edit older entries). Heading `## 2026-12-05 HH:MM - audit M10: parallel UI tests config` with the real time from `date '+%H:%M'` and the em dash style of the neighbouring entries. Fields, each a short paragraph:
   - What: one scheme line, `parallelizable = "YES"` for `drinkpulseUITests` only; unit target unchanged; no test plan, no Swift change; quick 261205-fjz, owner decision "config only, owner measures".
   - Apple sources (AGENTS.md rule 5): the DocumentationSearch queries and the pages returned, what they document and what they do not (no XCTest clone page, no scheme `parallelizable` page, no worker cap in the test plan option list), the `man xcodebuild` flags with their exact semantics on Xcode 27.2 (27B52), and the labelled local observation about the two undocumented user defaults. API availability: the flags and the scheme attribute exist in the installed Xcode 27.2; no deployment-target question (tooling, not an app API).
   - Worker cap (deviation from the item text, plain words): the scheme and a test plan cannot cap clones. Owner options: (A) `defaults write com.apple.dt.Xcode IDEMaxParallelTestingSimulators -int 3`, undocumented and unverified, not applied by the agent, revert with `defaults delete`; (B) cap each measured command-line run with `-parallel-testing-worker-count 2` or 3, documented in the man page; (C) accept Xcode's own default clone count. State that Xcode MCP runs have no flag, so they use (A) or (C). Mention that `-maximum-concurrent-test-simulator-destinations` from the todo does not limit clones.
   - Verification: build result and warning count, the class run, passed count, xcresult device name, the clone observation, the clone-set listing, and whether the scheme survived Xcode unchanged.
   - Owner measurement proposal (agent does not run it): one baseline and 2-3 full runs. Baseline serial: `xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" -only-testing:drinkpulseUITests -parallel-testing-enabled NO`. Parallel runs: the same command without `-parallel-testing-enabled` (that flag overrides the per-target setting for all targets, so it would not measure the committed scheme) and with `-parallel-testing-worker-count 2` for two runs and `3` for one, each with its own `-resultBundlePath`. Compare wall time from the xcresult start and finish times and the set of failing tests. Audit item M4 (full suite and coverage) can double as one parallel run if it is run with a worker-count flag; then check that its xcresult still carries coverage.
   - Revert rule (proposal, the owner may change the numbers): revert by removing the one scheme line (git revert of the config commit) if any test that passed in the serial baseline fails in any parallel run, or the median parallel wall time is not at least 1.3x faster than the baseline (the todo expected about 1.8-2.5x), or clones fail to boot or the Mac shows memory pressure. Failures that the baseline itself shows (audit item L3 known flaky classes) are not counted as new. If kept, log the measured numbers in the DEVLOG and close M10.
   - Risks carried from the todo: tight timeouts under load (8 x `timeout: 2`, 5 negative `waitForExistence` asserts, `usleep` loops), the longest class bounds the wall time, hidden simulator-state dependencies (notification and Health permissions, Polish system locale), results split across clones.
   - Rejected alternatives: a test plan (no cap either, extra file); a command-line flag only (invisible to Xcode MCP runs, which the owner uses); parallelizing the unit target (small gain, explicit NO may be intentional); lowering timeouts (adds flakiness, no speedup on green runs).
   - Open: owner picks the cap option, runs the measurement, and decides keep or revert.
7. Commit locally with explicit paths only (never `git add -A`, M1's work is already committed or must not be swept in): add the scheme and `docs/DEVLOG.md`, message `chore(tests): enable parallel UI tests in the drinkpulse scheme, owner measurement pending [quick 261205-fjz]`. No AI or co-author attribution lines. Never push.
  </action>
  <verify>
    <automated>R=$(ls -dt "$HOME"/Library/Developer/Xcode/DerivedData/drinkpulse-*/Logs/Test/*.xcresult | head -1); xcrun xcresulttool get test-results summary --path "$R" | python3 -I -c 'import json,sys; d=json.load(sys.stdin); n=[x["device"]["deviceName"] for x in d["devicesAndConfigurations"]]; assert d["result"]=="Passed" and d["passedTests"]==2 and d["failedTests"]==0, d; assert all("iPhone 18 Pro" in s for s in n), n; print(n)' # [HEAD: newest result is the 970-test run, so the passedTests==2 assertion fails. EXPECT: Passed, 2 passed, device iPhone 18 Pro or a Clone of it @dbec0ecd]</automated>
    <fails_when>the assertion fails: result not Passed, passedTests not 2 (a filter matching nothing or the wrong class), any failed test, or a device name without "iPhone 18 Pro" (a physical iPhone or another simulator)</fails_when>
    <automated>grep -c 'quick 261205-fjz' docs/DEVLOG.md # [HEAD=0 EXPECT>=1 @dbec0ecd]</automated>
    <fails_when>count is 0 (the DEVLOG entry was not appended)</fails_when>
    <automated>L=$(git log -1 --format=%s -- drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme) && printf '%s\n' "$L" | grep -c 'quick 261205-fjz' # [HEAD=0 EXPECT=1 @dbec0ecd]</automated>
    <fails_when>count is 0 (the scheme change is not committed with the quick id in its message)</fails_when>
  </verify>
  <done>BuildProject is clean with zero warnings; TodayLimitToleranceUITests ran once on the iPhone 18 Pro simulator (or a clone of it) with 2 passed and 0 failed per the xcresult; the clone observation and the honours-the-scheme finding are recorded; the scheme still differs from HEAD by one line; the DEVLOG entry holds the sources, the cap deviation with owner options, the measurement proposal with exact commands and the revert rule; the config is committed locally and not pushed. RunAllTests was never started.</done>
</task>

<task type="auto">
  <name>Task 3: Close the todo and update the tracking and living docs</name>
  <files>.planning/todos/completed/2026-11-19-enable-parallel-testing-for-ui-tests.md, .planning/STATE.md, .planning/AUDIT-BACKLOG-2026-11-30.md, .claude/context/current-focus.md, .claude/context/open-questions.md</files>
  <precondition>The scheme change is committed: `git log -1 --format=%s -- drinkpulse.xcodeproj/xcshareddata/xcschemes/drinkpulse.xcscheme` contains `quick 261205-fjz`. If Task 2 reverted the scheme, take the failure branch at the end of this action instead.</precondition>
  <read_first>
    - .planning/STATE.md (Pending Todos section)
    - .planning/AUDIT-BACKLOG-2026-11-30.md (M10 table row and the Group 2 bullet)
    - .claude/context/current-focus.md (the "Next" bullet)
    - .claude/context/open-questions.md (last section, for the format)
    - The M13 closure of 2026-12-05 (commit fe33b1fd) as the pattern for closing a todo
  </read_first>
  <action>
Per D-FJZ-01: the todo moves to completed only because the config is committed; the measurement stays open and is tracked in three places. Re-read each region right before editing it: M1 (261205-fjy) ran before this item and edits some of the same files (DEVLOG, AUDIT-BACKLOG, possibly current-focus), so make scoped edits to the M10 text only and never rewrite M1's lines.

1. Todo: `git mv` `.planning/todos/pending/2026-11-19-enable-parallel-testing-for-ui-tests.md` to `.planning/todos/completed/` (same file name). Leave the Problem and Solution text as written. Append a section `## Resolution (2026-12-05, audit M10, quick 261205-fjz, owner decision "config only, owner measures")` with: what was done (scheme line, unit target stays NO, no test plan); what the official sources say and do not say, in two sentences; the worker cap finding (not expressible in scheme or test plan, owner options A/B/C as in the DEVLOG entry); steps 1, 3 and 4 of the original list are NOT done and belong to the owner (baseline, 2-3 full runs, keep or revert with a DEVLOG note); the revert rule; a pointer to the DEVLOG entry heading. Say plainly: "measurement pending".
2. `.planning/STATE.md`: remove only the one Pending Todos bullet that links this todo (it starts with the date `[2026-11-19] [testing]`). Keep every other bullet and any M1 change. Do not add quick-task log rows; the batch workflow owns those.
3. `.planning/AUDIT-BACKLOG-2026-11-30.md`: rewrite the M10 table row in the style of the M2 and M13 rows: bold `Config done 2026-12-05 (quick 261205-fjz), owner measurement pending.`, then one sentence on what was set (`parallelizable = "YES"` for `drinkpulseUITests` in the shared scheme, unit target serial), one sentence that the 2-3 worker cap is not expressible in the project (owner option in the DEVLOG), one sentence that baseline plus 2-3 full runs and the keep or revert decision are the owner's with the revert-if-flaky rule, then `Was: Parallel UI tests`. Also append a short status to the M10 bullet in the Group 2 list ("config done 2026-12-05, measurement pending"). Do not touch the M1 row or bullet.
4. `.claude/context/current-focus.md`: in the "Next" bullet, change only the M10 mention (currently part of "quick batch M1 + M10") to say M10 config is done 2026-12-05 and the owner measurement is pending; leave the M1 wording to whatever M1 wrote.
5. `.claude/context/open-questions.md`: append a new section (same `##` heading style, English) titled "Parallel UI tests: worker cap and measurement (quick 261205-fjz, 2026-12-05)": the owner must choose the cap option (A/B/C), run the baseline and 2-3 full runs (M4's full run may double as one), and apply the revert rule; point at the DEVLOG entry for the exact commands; end with a "To resolve" line like the neighbouring sections.
6. Living docs audit (AGENTS.md checklist): `grep -c -i parallel README.md` must still be 0 and AGENTS.md has no parallelism text, so README.md and AGENTS.md stay unchanged. Say so in the SUMMARY. `docs/architecture.md`, `docs/domain.md` and `.planning/PROJECT.md` are not affected (tooling only).
7. Commit locally with explicit paths (both todo paths, STATE, AUDIT-BACKLOG, current-focus, open-questions): message `docs: audit M10 config done, parallel UI tests measurement pending, todo closed [quick 261205-fjz]`. No attribution lines. Never push.
8. Failure branch (Task 2 reverted the scheme): do not move the todo and do not remove its STATE.md bullet. Append a short "Attempt 2026-12-05 (quick 261205-fjz)" note to the pending todo with the failure and that the scheme was reverted, set the M10 row to `Attempted 2026-12-05 (quick 261205-fjz), reverted: <reason>. Still open.`, skip steps 4 and 5, and commit those two files with a matching message.

Then write `.planning/quick/261205-fjz-m10-audit-backlog-priority-l-todo-planning-todos-pending-202/261205-fjz-SUMMARY.md` with: the two commits, the sources used, the cap deviation and owner options (first thing the owner must read), the xcresult device name and the clone observation, what Xcode MCP did with the scheme edit (reloaded or not, rewritten or not), and the full-suite proposal: baseline plus 2-3 full runs, recommended because the change affects how every UI test runs (shared test infrastructure, all 59 UI files), owner decides; record "no full suite started by the agent".
  </action>
  <verify>
    <automated>test -f .planning/todos/completed/2026-11-19-enable-parallel-testing-for-ui-tests.md && ! test -e .planning/todos/pending/2026-11-19-enable-parallel-testing-for-ui-tests.md # [HEAD: todo is in pending/. EXPECT: only in completed/ @dbec0ecd]</automated>
    <fails_when>the completed file is missing or the pending file still exists</fails_when>
    <automated>grep -c 'enable-parallel-testing-for-ui-tests' .planning/STATE.md # [HEAD=1 EXPECT==0 @dbec0ecd; region is STATE.md only and this plan never asks to write that literal into it]</automated>
    <fails_when>count above 0 (the Pending Todos bullet for the closed todo is still there)</fails_when>
    <automated>grep -c 'owner measurement pending' .planning/AUDIT-BACKLOG-2026-11-30.md # [HEAD=0 EXPECT>=1 @dbec0ecd]</automated>
    <fails_when>count is 0 (the M10 row was not updated)</fails_when>
    <automated>grep -c 'Parallel UI tests: worker cap and measurement' .claude/context/open-questions.md # [HEAD=0 EXPECT=1 @dbec0ecd]</automated>
    <fails_when>count is not 1 (the open question is missing or duplicated)</fails_when>
    <automated>T=$(git status --short) && printf '%s\n' "$T" | grep -E '\.swift$|project\.pbxproj' | wc -l | tr -d ' ' # [GUARD invariant HEAD=0 EXPECT==0 @dbec0ecd]</automated>
    <fails_when>count above 0 (a Swift file or the project file was touched; this item must not change them)</fails_when>
  </verify>
  <done>The todo is in .planning/todos/completed/ with a Resolution section that says the measurement is pending, its STATE.md bullet is gone, the M10 row says config done and owner measurement pending, current-focus and open-questions reflect it, README.md and AGENTS.md are unchanged because they carry no parallelism text, the docs commit is local and unpushed, and the SUMMARY lists the cap deviation first.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| Repo scheme file to the Xcode test runner | A committed build/test configuration change; no app runtime code, no user data path, no network |
| Test runner to simulator clones | Clones are local simulator devices created from the iPhone 18 Pro under `~/Library/Developer/XCTestDevices` |
| Agent to the owner's Xcode preferences | Global per-user Xcode settings outside the repo; the agent does not cross this boundary |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-fjz-01 | Tampering | Shared scheme edit | low | mitigate | Gate asserts the diff is exactly one added line and the unit testable stays NO; explicit-path commit, never `git add -A`; Xcode rewrites are re-checked before the commit. |
| T-fjz-02 | Denial of service | Too many simulator clones on an 8-core / 16 GB Mac | medium | mitigate | The agent runs one class only. The cap cannot live in the project, so the owner gets options A/B/C in the DEVLOG, the todo, the SUMMARY and open-questions, and the measured runs use `-parallel-testing-worker-count`. The agent does not write the undocumented Xcode user default. |
| T-fjz-03 | Information disclosure | xcresult bundles and clone devices | low | accept | UI tests run on a fresh in-memory store under `-dp_uitest` with synthetic seed data (UITestSeed gated on a launch argument), no real health data; bundles and clones stay on the local Mac and are never uploaded. |
| T-fjz-04 | Repudiation | Flaky parallel results masking a real regression | medium | mitigate | Revert rule in the DEVLOG: any test that passed in the serial baseline and fails in a parallel run, or a speedup below 1.3x, reverts the one scheme line. The owner decides; the agent never judges flakiness from one class. |
| T-fjz-05 | Elevation of privilege | Writing Xcode user defaults or other global config | low | mitigate | Not done. The plan forbids `defaults write` by the agent; the owner applies it if wanted. |
| T-fjz-SC | Tampering | npm/pip/cargo installs | high | mitigate | No package installs in this plan, so the package-legitimacy gate has nothing to check. Any install added later needs the audit table and a blocking human checkpoint first. |
</threat_model>

<verification>
- Scheme gate (Task 1): XML lint, UI testable YES, unit testable NO, diff exactly `1:0`.
- Wiring gate (Task 2): BuildProject zero warnings; one UI class run; xcresult summary shows Passed, 2 passed, 0 failed, device name contains "iPhone 18 Pro".
- Tracking gate (Task 3): todo moved, STATE bullet gone, backlog row and open question present, no Swift or project-file change.
- No full suite, no baseline, no second UI class, no push, no `defaults write`, no AI attribution in commit messages.
- Documentation sources are cited in the DEVLOG entry as consulted (Xcode MCP DocumentationSearch pages, `man xcodebuild` on Xcode 27.2), with undocumented local observations labelled as such.
</verification>

<success_criteria>
`drinkpulseUITests` runs parallelizable from the shared scheme and `drinkpulseTests` stays serial; one UI class still passes on the iPhone 18 Pro simulator; the owner has a ready measurement protocol, a revert rule and a clear statement that the worker cap cannot be set in the project; the todo and audit row show config done, measurement pending; everything is committed locally and nothing is pushed.
</success_criteria>

<output>
Create `.planning/quick/261205-fjz-m10-audit-backlog-priority-l-todo-planning-todos-pending-202/261205-fjz-SUMMARY.md` when done
</output>
