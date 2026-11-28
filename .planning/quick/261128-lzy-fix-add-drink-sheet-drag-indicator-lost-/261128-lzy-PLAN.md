---
phase: quick-261128-lzy
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - drinkpulse/Features/AddDrink/AddDrinkView.swift
  - drinkpulseUITests/Features/AddDrink/AddDrinkDragIndicatorUITests.swift
  - docs/DEVLOG.md
autonomous: true
requirements:
  - REQ-quick-log-drink
user_setup: []

estimate:
  tokens: 40000
  raw_tokens: 40000
  tasks: 3
  confidence: low

must_haves:
  truths:
    - "Opening Add Drink, closing it, and quickly reopening it shows the sheet drag indicator (grabber) on the reopened sheet."
    - "AddDrinkView.swift carries both presentation modifiers on the root view inside the NavigationStack (`.presentationDetents([.large])` and `.presentationDragIndicator(.visible)`) with a final English comment; no prototype marker remains."
    - "A UI test pins the open, close, reopen flow and asserts the grabber on every reopen, or (if the grabber is not queryable) the reopened sheet presenting, with the limitation recorded in SUMMARY.md."
    - "Build is warning-free, the scoped UI test run is green on the iPhone 18 Pro simulator, nothing was pushed."
  artifacts:
    - path: drinkpulse/Features/AddDrink/AddDrinkView.swift
      provides: "Add Drink sheet root with both presentation modifiers inside the NavigationStack"
    - path: drinkpulseUITests/Features/AddDrink/AddDrinkDragIndicatorUITests.swift
      provides: "Open, close, immediate reopen UI test asserting the grabber"
    - path: docs/DEVLOG.md
      provides: "Appended 2026-11-28 entry"
  key_links:
    - from: drinkpulse/Features/Shell/RootShellView.swift
      to: drinkpulse/Features/AddDrink/AddDrinkView.swift
      via: ".sheet(isPresented: $showAddDrink) presents AddDrinkView(); modifiers must live inside its NavigationStack"
---

<objective>
Fix: the Add Drink sheet sometimes loses its drag indicator when closed and quickly reopened.

Purpose: the owner verified on a physical device that moving `.presentationDragIndicator(.visible)` onto `DrinkTypeListView` inside the NavigationStack, plus an explicit `.presentationDetents([.large])`, fixes it. That edit is uncommitted in the working tree. Finalize it (keep both modifiers, do not bisect), pin the flow with a UI test, log it.
Output: committed AddDrinkView.swift, new XCUITest class, DEVLOG entry.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@AGENTS.md
@.planning/STATE.md
@drinkpulse/Features/AddDrink/AddDrinkView.swift
@drinkpulseUITests/Features/AddDrink/AddDrinkFlowUITests.swift
@drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift
@drinkpulseUITests/Features/Shell/UITestTabs.swift
</context>

<tasks>

<task type="auto">
  <name>Task 1: Finalize AddDrinkView.swift comment and commit</name>
  <files>drinkpulse/Features/AddDrink/AddDrinkView.swift</files>
  <read_first>drinkpulse/Features/AddDrink/AddDrinkView.swift</read_first>
  <action>
Working tree already holds the verified prototype edit; read the file first and make only a comment change.

Replace the two-line prototype comment above `.presentationDetents([.large])` with a final English comment. Keep both modifiers exactly as they are: `.presentationDetents([.large])` then `.presentationDragIndicator(.visible)`, both on `DrinkTypeListView(dismissSheet:)` inside the NavigationStack. Keep the existing `.automatic` comment above the drag-indicator modifier unchanged (do not shorten or delete it). Do not touch any other code, the preview, or other files.

The new comment must say, in plain English: the sheet is presented from `RootShellView`; with the modifiers on the NavigationStack, closing and quickly reopening the sheet sometimes left the grabber missing (observed on a physical device); applying them to the root content view inside the stack, with an explicit large detent, keeps the grabber (verified on device); the cause is empirical, because Apple docs do not describe the re-present race. Cite the two Apple symbols, from Xcode MCP DocumentationSearch: SwiftUI `presentationDragIndicator(_:)` ("Sets the visibility of the drag indicator on top of a sheet") and `presentationDetents(_:)` ("By default, sheets support the large detent"). Keep it to about 4 comment lines, no "PROTOTYPE" wording, no emojis.

Per AGENTS.md: record Apple source, availability and rationale (done in Task 3 DEVLOG). Then confirm build is warning-free (Xcode MCP `BuildProject` with `workspaceIdentifier` resolved from `XcodeListWorkspaces` -> entry whose `workspacePath` ends with `drinkpulse.xcodeproj`; if executing inside a git worktree use `xcodebuild` instead, per AGENTS.md). Commit only this file: message `[quick-261128-lzy] fix: keep Add Drink grabber on quick reopen`. No AI attribution lines in the message (AGENTS.md).
  </action>
  <verify>
    <automated>! grep -q PROTOTYPE drinkpulse/Features/AddDrink/AddDrinkView.swift [HEAD=1 match, EXPECT=no match] && grep -c 'presentationDetents(\[.large\])\|presentationDragIndicator(.visible)' drinkpulse/Features/AddDrink/AddDrinkView.swift | grep -qx 2 && git diff --quiet -- drinkpulse/Features/AddDrink/AddDrinkView.swift && git log -1 --format=%s | grep -q 'quick-261128-lzy'</automated>
  </verify>
  <done>AddDrinkView.swift committed with final comment and both modifiers inside the NavigationStack; build has zero warnings.</done>
</task>

<task type="auto">
  <name>Task 2: UI test for open, close, immediate reopen shows the grabber</name>
  <files>drinkpulseUITests/Features/AddDrink/AddDrinkDragIndicatorUITests.swift</files>
  <read_first>drinkpulseUITests/Features/AddDrink/AddDrinkFlowUITests.swift, drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift, drinkpulseUITests/Features/Shell/UITestTabs.swift</read_first>
  <action>
New file, new XCTest class `AddDrinkDragIndicatorUITests` (`@MainActor final class`, `import XCTest`, follow the neighbours' style: `setUpWithError` with `continueAfterFailure = false`, `launchApp()` with launch arguments `-dp_onboarding_done YES`, `-dp_uitest YES`, `-dp_uitest_unit metric`). Do NOT append to AddDrinkFlowUITests.swift (260 lines, 300 ceiling). Keep file under 300 lines, add a short doc comment naming the regression.

Grabber query: `AddDrinkFlowUITests.test_addDrinkSheet_showsDragIndicator_onBothSteps` already finds the grabber as `app.buttons["Sheet Grabber"]` (in-app SwiftUI element, English app localization; the app is English-only so this is not a system-locale label). Reuse that same query; do not query system process UI by localized label. The executor must still confirm it resolves: if `app.buttons["Sheet Grabber"]` is not found, inspect `app.debugDescription` once, and look for another non-localized stable identifier. If none exists, do not ship a meaningless grabber assertion: keep a test asserting only that the reopened sheet presents (`app.navigationBars["Add Drink"]`) and record the limitation in SUMMARY.md.

Test `test_addDrinkSheet_reopenedImmediately_stillShowsDragIndicator`: launch, tap the Today tab (`UITestTabs.today`), tap `app.buttons["Add Drink"]`, wait for `app.navigationBars["Add Drink"]`, assert the grabber exists. Then repeat 3 times: tap `app.navigationBars["Add Drink"].buttons["Cancel"]`, and WITHOUT waiting for the nav bar to disappear, wait for `app.buttons["Add Drink"]` to exist and tap it right away (this is the quick-reopen race), wait for the nav bar, and assert the grabber exists with a message naming the iteration. If an immediate tap fails because the control is not hittable yet, fall back to `waitForExistence` on the button then tap; do not add sleeps. Note that XCUITest taps may wait for idle and so may not reproduce the race deterministically; that is acceptable, the test pins the flow.

Red check (once, no loops): after the test passes on the fix, temporarily restore the pre-fix source with `git show HEAD~1:drinkpulse/Features/AddDrink/AddDrinkView.swift > drinkpulse/Features/AddDrink/AddDrinkView.swift`, run the same scoped test, record in SUMMARY.md whether it failed (race reproduced) or passed (race not reproducible by XCUITest), then restore with `git checkout HEAD -- drinkpulse/Features/AddDrink/AddDrinkView.swift` and confirm `git diff --quiet` on that file. Do not retry to force flakiness.

Run scoped on the iPhone 18 Pro simulator only, never the physical device. Prefer Xcode MCP `RunSomeTests` (target `drinkpulseUITests`, class `AddDrinkDragIndicatorUITests`); if the new class is not listed (project not re-indexed, seen in quick-261127-phg), use the `xcodebuild test -only-testing:` command in `<verify>`. Confirm the test name appears in the log and the build log shows zero warnings. Commit the test file only: `[quick-261128-lzy] add UI test for Add Drink grabber on quick reopen`. No AI attribution lines.
  </action>
  <verify>
    <automated>UDID=$(xcrun simctl list devices available | grep 'iPhone 18 Pro (' | grep -oE '[0-9A-F]{8}-([0-9A-F]{4}-){3}[0-9A-F]{12}' | head -1) && xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug -destination "platform=iOS Simulator,id=$UDID" -only-testing:drinkpulseUITests/AddDrinkDragIndicatorUITests 2>&1 | tee /tmp/lzy-uitest.log | grep -E "Test Case .*(passed|failed)|TEST (SUCCEEDED|FAILED)"</automated>
  </verify>
  <done>New test class passes on the fixed source on the iPhone 18 Pro simulator, asserting the grabber on each reopen (or the presents-only fallback with the limitation recorded in SUMMARY.md); red-check outcome recorded; file under 300 lines; committed.</done>
</task>

<task type="auto">
  <name>Task 3: Append DEVLOG entry</name>
  <files>docs/DEVLOG.md</files>
  <read_first>docs/DEVLOG.md</read_first>
  <action>
Append-only: add one new entry at the END of docs/DEVLOG.md (read the tail first to match the heading format, e.g. `## 2026-11-28 HH:MM — quick-261128-lzy: ...`; use the real current time). Never edit or delete existing entries. English only.

Entry content: what changed and why (Add Drink sheet lost its grabber on quick close-and-reopen; modifiers moved onto `DrinkTypeListView` inside the NavigationStack plus explicit `.presentationDetents([.large])`; verified on a physical device by the owner; the cause is empirical, not explained by Apple docs). Apple sources via Xcode MCP DocumentationSearch: SwiftUI `presentationDragIndicator(_:)` and `presentationDetents(_:)` with their quoted one-line descriptions; availability iOS 16.0+ for both (state this as taken from the doc page, and confirm it in the doc result before writing; project targets iOS 27, so available). Rejected alternatives: only filing Feedback with Apple, bisecting the two modifiers (owner chose to keep the verified combination). UI test outcome: test class name, pass result, whether the red check against the pre-fix source reproduced the race, and the grabber-query limitation if any (copy from the Task 2 result). Open: none, unless Task 2 surfaced one.

Living-docs audit: this change alters no architecture, domain rule, scope, or feature, so README.md, architecture.md, domain.md, PROJECT.md, ROADMAP.md need no edit; do not touch them. Commit: `[quick-261128-lzy] docs: log Add Drink grabber fix`. No AI attribution lines. Do not push.
  </action>
  <verify>
    <automated>git diff HEAD~1 --numstat -- docs/DEVLOG.md | awk '$2==0 && $1>0 {ok=1} END {exit !ok}' && grep -q 'quick-261128-lzy' docs/DEVLOG.md && git log -1 --format=%s | grep -q 'quick-261128-lzy'</automated>
  </verify>
  <done>DEVLOG has a new appended 2026-11-28 entry (zero deleted lines) covering change, why, Apple sources and availability, rejected alternatives, UI-test outcome; committed, not pushed.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| none | UI presentation modifier change and test only; no data, network, or input crosses a boundary |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-quick-01 | Information Disclosure | UI test launch args | low | accept | Reuses existing `-dp_uitest` gated hooks; no PII seeded, no logging added |
| T-quick-SC | Tampering | package installs | low | accept | No packages installed in this plan |
</threat_model>

<verification>
- `git status --short` clean for the three files; three local commits, none pushed.
- Scoped test run green on the iPhone 18 Pro simulator; build zero warnings.
- `find drinkpulse drinkpulseUITests -name "*.swift" | xargs wc -l | awk '$1 > 300 {print}'` reports no new offender.
</verification>

<success_criteria>
Final comment in AddDrinkView.swift (both modifiers kept), a passing UI test pinning the quick-reopen flow, and an appended DEVLOG entry, each committed with a `[quick-261128-lzy]` message and no AI attribution.
</success_criteria>

<output>
Create `.planning/quick/261128-lzy-fix-add-drink-sheet-drag-indicator-lost-/261128-lzy-SUMMARY.md` when done
</output>
