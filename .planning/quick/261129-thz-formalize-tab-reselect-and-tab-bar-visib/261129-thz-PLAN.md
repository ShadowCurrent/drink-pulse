---
phase: quick-261129-thz
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - drinkpulseTests/Features/Shell/TabBarVisibilityTests.swift
  - drinkpulseTests/Features/Shell/TabReselectTests.swift
  - drinkpulseTests/Features/Shell/TabReselectScrollerTests.swift
  - drinkpulseTests/Features/Shell/FakeTransitionCoordinator.swift
  - README.md
  - docs/architecture.md
  - docs/DEVLOG.md
  - .claude/context/current-focus.md
  - .claude/context/open-questions.md
autonomous: true
requirements:
  - QUICK-261129-thz

must_haves:
  truths:
    - "No production Swift file under drinkpulse/ differs from commit dc48a955: behavior is unchanged."
    - "Every Swift file touched by d940ba83^..a7fc341f is at most 300 lines, and its added production lines have no force-unwrap, no try-bang, no print call, no empty catch, and no user data in a log."
    - "Every Apple API the diff relies on was checked against official Apple documentation through Xcode MCP DocumentationSearch, and the SUMMARY records source, availability and rationale."
    - "The changed logic (TabBarVisibility, TabReselect, TabReselectScroller) has unit tests for each reachable branch; any added test sits in one of the three owner-listed unit suites."
    - "BuildProject on the iPhone 18 Pro simulator reports zero warnings; the three unit classes pass in one RunSomeTests call; UIKitTabShellUITests and EditDrinkPushUITests each pass in their own RunSomeTests call."
    - "README.md, docs/architecture.md, .claude/context/current-focus.md and .claude/context/open-questions.md match the code, and docs/DEVLOG.md has one new appended English entry."
    - "Every review finding that would change behavior is listed in the SUMMARY and in .claude/context/open-questions.md, and none is fixed."
  artifacts:
    - path: "drinkpulseTests/Features/Shell/TabBarVisibilityTests.swift"
      provides: "Unit tests for TabBarVisibility.hidesTabBar and update, including the reveal path"
    - path: ".planning/quick/261129-thz-formalize-tab-reselect-and-tab-bar-visib/261129-thz-SUMMARY.md"
      provides: "Review result, findings for the owner, test evidence, Apple documentation sources"
    - path: "docs/DEVLOG.md"
      provides: "Appended 261129-thz entry"
  key_links:
    - from: "drinkpulse/Features/Shell/UIKitTabShell.swift"
      to: "drinkpulse/Features/Shell/TabReselect.swift"
      via: "Coordinator tabBarController(_:shouldSelectTab:) calls TabReselect.handle"
    - from: "drinkpulse/Features/Shell/RootShellView.swift"
      to: "drinkpulse/Features/Shell/TabBarVisibility.swift"
      via: "syncsTabBarVisibility() behind each SwiftUI tab root adds TabBarVisibilitySync"
    - from: "drinkpulse/Features/History/Header/HistoryHostingController.swift"
      to: "drinkpulse/Features/Shell/TabBarVisibility.swift"
      via: "viewWillAppear and viewWillDisappear call TabBarVisibility.update"
---

<objective>
Formalize the tab reselect and tab bar visibility work already committed on main (d940ba83..a7fc341f, 8 commits, 14 files). The code is done and owner-approved on device: DO NOT change behavior. This plan is a review, a test-gap fill, a scoped verification and a living-docs pass. It adds no new layer, so no tracer task applies.

Purpose: leave a formal record (review, evidence, findings) and make the living docs and tests match the shipped behavior, per the AGENTS.md end-of-task checklist.
Output: possibly extended unit tests, updated living docs, one DEVLOG entry, and the SUMMARY.

Source audit (all four artifact types):
- GOAL: formalize the work (review, test gaps, living docs, DEVLOG): Tasks 1 to 3.
- REQ: none (quick task, id QUICK-261129-thz).
- RESEARCH: none (no research phase).
- CONTEXT (owner constraints in the task description, there is no CONTEXT.md): no behavior change (Task 1 guard, all tasks); scoped tests only, no RunAllTests, one UI class per run (Task 2); Xcode MCP on the iPhone 18 Pro simulator with workspaceIdentifier from XcodeListWorkspaces (Task 2); zero warnings (Task 2); findings that change behavior go to the SUMMARY (Task 1, Task 3); no git push (all tasks).

Owner decisions already settled, do not revisit: Edit Drink and the Settings pickers hide the tab bar (owner override of HIG Tab bars); the reveal follows the swipe back; a cancelled swipe shows no flash. Record them as decided, not as findings.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@AGENTS.md
@.claude/context/current-focus.md
@docs/architecture.md
@drinkpulse/Features/Shell/TabBarVisibility.swift
@drinkpulse/Features/Shell/TabReselect.swift
@drinkpulse/Features/Shell/TabReselectScroller.swift
@drinkpulseTests/Features/Shell/TabBarVisibilityTests.swift
@drinkpulseTests/Features/Shell/TabReselectTests.swift
@drinkpulseTests/Features/Shell/TabReselectScrollerTests.swift

The reviewed diff is `git diff d940ba83^..a7fc341f`. Changed production files: `drinkpulse/Features/Shell/TabBarVisibility.swift` (128 lines), `TabReselect.swift` (45), `TabReselectScroller.swift` (61), `UIKitTabShell.swift` (121), `ShellTabBarController.swift` (70), `RootShellView.swift` (263), `drinkpulse/Features/History/Header/HistoryHostingController.swift` (116). Changed tests: the three unit suites above, `drinkpulseUITests/Features/Shell/UIKitTabShellUITests.swift`, `drinkpulseUITests/Features/History/EditDrinkPushUITests.swift`. Docs already touched by the diff: `docs/architecture.md` and `docs/DEVLOG.md` (eight 2026-11-29 entries).

Hard rules for every task:
- Production code under `drinkpulse/` is read-only. A finding that needs a production change is recorded, never fixed.
- Run tests only through Xcode MCP RunSomeTests. No RunAllTests, no xcodebuild test, no full suite, no two UI classes in one run.
- No git push. Commit only your own changes, with messages like the recent history (`test(shell): ...`, `docs: ...`) and with no AI attribution lines (AGENTS.md "Git commits & push" takes precedence).
- Do not edit `.planning/STATE.md` (the quick-task orchestrator owns it), ADRs under `docs/decisions/`, or any frozen plan.
- Write all documentation and code comments in English.
</context>

<tasks>

<task type="auto">
  <name>Task 1: Review the diff, check the rules, fill unit-test gaps</name>
  <files>drinkpulseTests/Features/Shell/TabBarVisibilityTests.swift, drinkpulseTests/Features/Shell/TabReselectTests.swift, drinkpulseTests/Features/Shell/TabReselectScrollerTests.swift, drinkpulseTests/Features/Shell/FakeTransitionCoordinator.swift</files>
  <action>
Step 1, Apple documentation first (AGENTS.md source-of-truth policy). Call XcodeListWorkspaces and take the entry whose workspacePath ends with drinkpulse.xcodeproj; pass that workspaceIdentifier to every Xcode MCP call in this plan. Use Xcode MCP DocumentationSearch (developer.apple.com only if MCP cannot answer) for: UITabBarController setTabBarHidden(_:animated:) and isTabBarHidden; UIViewControllerTransitionCoordinator animateAlongsideTransition(in:animation:completion:) (what the Bool result means, whether the completion always runs, behavior for an interactive and a cancelled transition); UIViewControllerTransitionCoordinatorContext (the full member list, needed for the fake in Step 4); UITabBarControllerDelegate tabBarController(_:shouldSelectTab:); UIScene willEnterForegroundNotification; selector-based NotificationCenter observers and removal on deinit; UIAccessibility isReduceMotionEnabled; and the HIG Tab bars page. Record, for each API, the source, the iOS 27 availability and the rationale. These go into the SUMMARY under "Apple documentation consulted". Skills and third-party sources never replace this.

Step 2, review the diff. Read `git diff d940ba83^..a7fc341f` for the seven changed production files and the two changed UI test files. Check, and record the result of each check in the SUMMARY: (a) the 300-line ceiling on all 14 touched files; (b) no force-unwrap and no try-bang in the added production lines (the try-bang at `drinkpulse/Features/Shell/RootShellView.swift` line 257 sits in the preview block and predates the diff, so it is excepted); (c) no print calls, only os.Logger with subsystem com.drinkpulse.app and a Shell category, and the only logged value is the Bool hidden state (no PII); (d) no empty catch and no try-question; (e) Swift 6 strict concurrency: isolation of the static members and closures in TabBarVisibility; (f) accessibility: Dynamic Type, Reduce Motion handling in the reveal, and whether the transparent bar is reachable by VoiceOver while it fades in; (g) UI tests are locale independent (no matching of system UI by localized label) and gate any test hook on a launch argument; (h) duplicated overrides between HistoryHostingController and TabBarVisibilitySync.Controller; (i) that `revealing` always empties (the completion path and the not-started path); (j) the "innermost" claim in the TabReselect.pushedNavigationController doc comment against what the breadth-first search returns for sibling controllers. Also audit the unit-test names and placement: tests mirror the source tree, new tests use Swift Testing, test names describe behavior.

Step 3, classify every finding. A finding that changes behavior (any production edit) must NOT be fixed. List it in the SUMMARY under "Findings for the owner" with file, line, evidence, and a suggested fix, and keep it for the open-questions entry in Task 3. Do not flag the settled owner decisions (bar hidden on pushed screens, reveal follows the swipe, no flash on cancel). A comment-only or test-only issue may be fixed in place if it changes no production behavior.

Step 4, fill test gaps without changing production code. Compare every branch of TabBarVisibility, TabReselect and TabReselectScroller with the existing tests and add what is missing. Strong candidates: the reveal path of TabBarVisibility.update driven by a fake UIViewControllerTransitionCoordinator (a test-only type in `drinkpulseTests/Features/Shell/FakeTransitionCoordinator.swift`, conforming to the coordinator and context protocols with the members found in Step 1) covering (1) the coordinator reports the animation was not started: bar ends visible, opaque and tappable; (2) the completion runs with isCancelled false: bar visible, alpha 1, identity transform, interaction enabled; (3) the completion runs with isCancelled true while a screen is still pushed: bar ends hidden; (4) an update call while a reveal is in flight changes nothing, and works again after the completion; plus any uncovered primaryScrollView or isCandidate branch (scrollsToTop false, scrolling disabled, alpha below the cutoff, hidden view). Put new tests into the three existing owner-listed suites (extend the suite file, or an extension of the same suite in a new file) so Task 2 stays inside the owner's class list; do not create a new test suite type. A test that would only pin a defect found in Step 2 is dropped and the defect becomes a finding. Keep every file at most 300 lines. If a branch cannot be unit-tested without a production change (for example setting Reduce Motion), record it as excluded UIKit glue with the reason.

Step 5, commit only the test changes (if any) locally as `test(shell): ...`. No push.
  </action>
  <verify>
    <automated>git diff --quiet dc48a955 -- drinkpulse && D=$(git diff -U0 d940ba83^..HEAD -- drinkpulse) && test -z "$(printf '%s\n' "$D" | grep -E '^\+' | grep -vE '^\+\+\+|^\+\s*//' | grep -E '(^|[^A-Za-z_.])print\(|try!|[A-Za-z0-9_)\]]!([^=]|$)')" && test -z "$(find drinkpulse drinkpulseTests/Features/Shell drinkpulseUITests/Features/Shell drinkpulseUITests/Features/History -name '*.swift' -print0 | xargs -0 wc -l | awk '$1 > 300 && $2 != "total"')" && N=$(git diff --name-only --diff-filter=A dc48a955 -- drinkpulseTests) && test -z "$(printf '%s\n' "$N" | grep -vE '^drinkpulseTests/Features/Shell/')"</automated>
    These are regression guards for the no-behavior-change rule, so they already pass at HEAD on purpose; each names the edit that turns it red. [HEAD=exit 0 EXPECT==0 GUARD MUTATION: any edit to a file under drinkpulse/] production tree equals dc48a955. [HEAD=0 EXPECT==0 GUARD MUTATION: add a print call or a force-unwrap line to TabBarVisibility.swift] added production lines with print, try-bang or force-unwrap. [HEAD=0 EXPECT==0 GUARD MUTATION: grow a touched Swift file past 300 lines] Swift files over 300 lines in the touched folders (the two oversized test files elsewhere in the repo are out of scope). [HEAD=0 EXPECT==0 GUARD MUTATION: add a new test file outside drinkpulseTests/Features/Shell/] new test files outside that folder. The real evidence for the review is the SUMMARY record of Steps 1 to 3.
  </verify>
  <done>The SUMMARY holds the Apple documentation sources, the result of checks (a) to (j) and the list of findings for the owner. Branch gaps in the changed logic are covered by new tests in the three listed unit suites or recorded as excluded with a reason. No file under `drinkpulse/` changed.</done>
</task>

<task type="auto">
  <name>Task 2: Scoped build and test run through Xcode MCP</name>
  <files>drinkpulseTests/Features/Shell/TabBarVisibilityTests.swift, drinkpulseTests/Features/Shell/TabReselectTests.swift, drinkpulseTests/Features/Shell/TabReselectScrollerTests.swift</files>
  <action>
Use Xcode MCP only, with the workspaceIdentifier from Task 1. If Xcode or the project is not open, stop and ask the owner to open drinkpulse.xcodeproj; do not fall back to the command line. This checkout is the main checkout, so the worktree exception does not apply.

Step 1, destination. Call XcodeListRunDestinations and, if the active destination is not the iPhone 18 Pro iOS 27 simulator, call XcodeSwitchRunDestination with its displayTitle. Never run on the physical iPhone.

Step 2, zero warnings. Call BuildProject, then GetBuildLog with severity warning (no glob filter, so app, unit-test and UI-test targets all show). A clean incremental build may not re-emit old warnings, so also call XcodeRefreshCodeIssuesInFile for each of the seven changed production files and each new or changed test file and read the diagnostics. Any warning in code touched by the diff, or any new warning, is recorded in the SUMMARY with file and line. A warning in a production file is a finding (do not fix it); a warning in a test file is fixed in the test.

Step 3, find identifiers with GetTestList (grep the written list for the class names). Then run, in this order and with exactly these scopes: (1) one RunSomeTests call containing the three unit classes TabBarVisibilityTests, TabReselectTests and TabReselectScrollerTests (target drinkpulseTests); (2) one RunSomeTests call with only UIKitTabShellUITests (target drinkpulseUITests); (3) one RunSomeTests call with only EditDrinkPushUITests (target drinkpulseUITests). Never call RunAllTests, never put two UI classes in one call, never add other classes. Confirm in each result that the named tests actually executed (names appear in the output), not just that the run was green.

Step 4, failures. Do not change production code. A failing unit test that is a test defect is fixed in the test. A UI failure gets one re-run of that same class alone; if it fails again, or the MCP test backend times out (a timeout is not a test result), record the exact output as a finding or blocker in the SUMMARY and ask the owner how to proceed instead of switching to xcodebuild or widening the scope.

Step 5, record in the SUMMARY: simulator name and OS, warning count, and per class the executed test count and result. Commit any test fix locally as `test(shell): ...`. No push.
  </action>
  <verify>
    <automated>git diff --quiet dc48a955 -- drinkpulse && S=$(git status --porcelain -- drinkpulse) && test -z "$S"</automated>
    The build and test evidence is Xcode MCP tool output (BuildProject, GetBuildLog, RunSomeTests); the owner permits no other runner, so the shell guard above only proves the production tree stayed untouched [HEAD=exit 0 EXPECT==0 GUARD MUTATION: any edit to a file under drinkpulse/].
  </verify>
  <done>Zero warnings on the build. The three unit classes pass in one call, and UIKitTabShellUITests and EditDrinkPushUITests each pass in their own call on the iPhone 18 Pro simulator, with executed test counts recorded in the SUMMARY. No full-suite run happened.</done>
</task>

<task type="auto">
  <name>Task 3: Living docs audit and DEVLOG entry</name>
  <files>README.md, docs/architecture.md, docs/DEVLOG.md, .claude/context/current-focus.md, .claude/context/open-questions.md</files>
  <action>
Audit each living document against the code as shipped; change a document only where it is wrong or incomplete.

1. docs/architecture.md: the diff already added the Shell bullets (tab reselect, tab bar visibility) and the Navigation line. Verify every claim against `drinkpulse/Features/Shell/TabBarVisibility.swift`, `TabReselect.swift`, `TabReselectScroller.swift`, `UIKitTabShell.swift`, `ShellTabBarController.swift` and `HistoryHostingController.swift`: the trigger list (root viewWillAppear and viewWillDisappear, tab selection, viewIsAppearing, willEnterForeground), the reveal behavior (shown at once but transparent and not tappable, fades and slides in over the transition, cancelled swipe hides it, Reduce Motion drops the slide), and the statement that pop-to-root is unreachable while the bar is hidden. Also check the Shell folder line in the file tree. Fix wording that does not match the code; keep the rest.
2. README.md: the structure tree line for `Features/Shell/` and the tech stack row. Update the Shell line only if it no longer describes the folder (tab bar, reselect, bar visibility); keep it one line.
3. .planning/PROJECT.md and docs/domain.md: no domain or scope change in this work; confirm and leave untouched.
4. .planning/ROADMAP.md: every milestone is archived and the file lists no quick tasks; confirm and leave untouched unless it names this work. Quick-task rows live in `.planning/STATE.md`, which the orchestrator updates; do not edit it.
5. .claude/context/current-focus.md: rewrite the 2026-11-29 evening status block so it says the work is formalized as quick task 261129-thz (review done, findings recorded in the SUMMARY, scoped test evidence from Task 2, nothing pushed), keep the facts already listed, and state the next step. Keep the Historical sections as they are.
6. .claude/context/open-questions.md: add one English section for this work containing (a) every behavior-changing finding from Task 1, each with evidence and a suggested fix, for the owner to decide; (b) the device-only cause of the bar once found hidden on a root screen after a long background, not reproduced, repaired by the foreground recompute, watched through the Shell log category; (c) the trial branch `trial/swiftui-tabview` (03fc1fb), kept until the owner says to delete it; (d) whether the owner wants an ADR for the Edit Drink and Settings picker tab-bar hiding, since it is a HIG Tab bars deviation and ADR-0014 (frozen) only records the earlier one, and whether the dead-but-kept pop-to-root path in TabReselect stays; (e) any excluded-glue test gap from Task 1. Remove nothing that is still open.
7. docs/DEVLOG.md: append, never edit, one entry at the end. Take the time from the system clock (`date '+%Y-%m-%d %H:%M'`) and use the heading style of the existing entries: `## YYYY-MM-DD HH:MM — quick 261129-thz: formalized tab reselect and tab bar visibility`. Body in English with what changed (review, tests added or none needed, docs updated, no behavior change), key decisions including rejected alternatives (full suite rejected by the owner; behavior-changing findings recorded, not fixed; no new ADR written without the owner), test evidence from Task 2, and open questions pointing to open-questions.md.

Then run the file-size find command from AGENTS.md ("File size enforcement") one last time and update nothing else. Commit the docs locally as `docs: ...` and no push.

Finally write the SUMMARY at `.planning/quick/261129-thz-formalize-tab-reselect-and-tab-bar-visib/261129-thz-SUMMARY.md` with: Apple documentation consulted, review checks (a) to (j) with results, Findings for the owner, tests added, test evidence (simulator, warning count, per-class counts), docs changed or confirmed unchanged, and the commit hashes.
  </action>
  <verify>
    <automated>test "$(grep -c '261129-thz' docs/DEVLOG.md)" -ge 1 && E=$(git diff dc48a955 -- docs/DEVLOG.md) && test "$(printf '%s\n' "$E" | grep -cE '^-[^-]')" -eq 0 && test "$(grep -c '261129-thz' .claude/context/current-focus.md)" -ge 1 && git diff --quiet dc48a955 -- docs/decisions docs/plans .planning/STATE.md drinkpulse</automated>
    Baselines: [HEAD=0 EXPECT>=1] DEVLOG mentions of 261129-thz; [HEAD=0 EXPECT==0 GUARD MUTATION: delete or edit an existing DEVLOG line] removed DEVLOG lines (append-only); [HEAD=0 EXPECT>=1] current-focus mentions of 261129-thz; [HEAD=exit 0 EXPECT==0 GUARD MUTATION: edit any ADR, plan, STATE.md or file under drinkpulse/] ADRs, plans, STATE.md and production code untouched.
  </verify>
  <done>Each living document was audited and is either corrected or confirmed accurate (recorded in the SUMMARY). DEVLOG has one new append-only English entry. current-focus.md and open-questions.md reflect the finished review and every open finding. The SUMMARY exists with the evidence. Nothing is pushed.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| none new | Review, test and docs work only; no input crosses a trust boundary and no production code changes |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-quick-261129-thz-01 | Information Disclosure | os.Logger call in TabBarVisibility | low | mitigate | Task 1 check (c): the only logged value is the Bool hidden state, no user or health data; guard greps added lines for print calls |
| T-quick-261129-thz-02 | Tampering | Production code changed while formalizing | medium | mitigate | Guard `git diff --quiet dc48a955 -- drinkpulse` in every task verify block |
| T-quick-261129-thz-03 | Repudiation | Push or AI attribution in commits | low | mitigate | Hard rules: no git push, no AI attribution lines in commit messages (AGENTS.md) |
| T-quick-261129-thz-SC | Tampering | npm/pip/cargo installs | high | accept | No package installs in this plan; the package-legitimacy gate does not apply |
</threat_model>

<verification>
- `git diff --quiet dc48a955 -- drinkpulse` exits 0 (behavior unchanged).
- Xcode MCP: BuildProject with zero warnings; RunSomeTests (3 unit classes), RunSomeTests (UIKitTabShellUITests), RunSomeTests (EditDrinkPushUITests), each green with executed test names confirmed; no RunAllTests.
- AGENTS.md file-size find command reports nothing.
- DEVLOG append-only check and the living-docs audit from Task 3 pass.
</verification>

<success_criteria>
- The review is recorded: Apple documentation sources, checks (a) to (j), and findings for the owner, none fixed.
- Branch coverage of TabBarVisibility, TabReselect and TabReselectScroller is complete or each gap is justified as UIKit glue.
- Scoped Xcode MCP build and tests are green on the iPhone 18 Pro simulator with zero warnings.
- Living docs, current-focus, open-questions and DEVLOG match the shipped behavior; nothing pushed; no AI attribution in commits.
</success_criteria>

<output>
Create `.planning/quick/261129-thz-formalize-tab-reselect-and-tab-bar-visib/261129-thz-SUMMARY.md` when done
</output>
