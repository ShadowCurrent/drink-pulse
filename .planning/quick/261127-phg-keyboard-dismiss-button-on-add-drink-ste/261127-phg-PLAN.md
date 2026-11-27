---
phase: quick-261127-phg
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - drinkpulse/DesignSystem/KeyboardDismissButton.swift
  - drinkpulse/Features/AddDrink/DrinkDetailInputView.swift
  - drinkpulse/Features/History/EditEventView.swift
  - drinkpulse/Features/History/Components/CustomNameSuggestionSection.swift
  - drinkpulse/Features/History/Components/EditNotesSection.swift
  - drinkpulse/Features/History/Components/PriceCurrencySection.swift
  - drinkpulse/Localizable.xcstrings
  - drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift
  - drinkpulseUITests/Features/History/EditKeyboardDismissUITests.swift
  - docs/DEVLOG.md
  - docs/architecture.md
  - .claude/context/current-focus.md
autonomous: true
requirements:
  - REQ-quick-log-drink
  - REQ-edit-entry-name-notes-category
user_setup: []

estimate:
  tokens: 70000
  raw_tokens: 70000
  tasks: 3
  confidence: low

must_haves:
  truths:
    - "On Add Drink step 2, focusing the Custom Name field, the Notes field, or the Price field shows the software keyboard with an icon-only Hide Keyboard button in the keyboard toolbar; tapping it hides the keyboard and the button leaves with it."
    - "On Edit Drink, focusing the Custom Name field shows the same Hide Keyboard button; tapping it hides the keyboard, keeps the typed text, and does not pop the screen."
    - "Both the Add Drink step 2 form and the Edit Drink form dismiss the keyboard on an interactive scroll drag (scrollDismissesKeyboard(.interactively))."
    - "The button's accessibility label reads 'Hide Keyboard' (English String Catalog value for key keyboard.hide), not the raw key."
    - "Build is clean with zero warnings, the scoped UI test run is green on the iPhone 18 Pro simulator, no Swift file exceeds 300 lines, nothing was pushed."
  artifacts:
    - path: drinkpulse/DesignSystem/KeyboardDismissButton.swift
      provides: "View.keyboardDismissButton(_:) modifier: keyboard-placement toolbar item shown only while the field's FocusState is true (owner-approved prototype, unchanged)"
    - path: drinkpulse/Localizable.xcstrings
      provides: "keyboard.hide with English value 'Hide Keyboard'"
    - path: drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift
      provides: "XCUITest: name, notes and price fields each show the keyboard and the keyboard.hide button hides it (Add Drink step 2)"
    - path: drinkpulseUITests/Features/History/EditKeyboardDismissUITests.swift
      provides: "XCUITest: the same check on Edit Drink's name field"
    - path: docs/DEVLOG.md
      provides: "Appended entry with Apple sources, rationale, rejected alternatives, test results"
  key_links:
    - from: drinkpulse/Features/History/Components/CustomNameSuggestionSection.swift
      to: drinkpulse/DesignSystem/KeyboardDismissButton.swift
      via: ".keyboardDismissButton($isFieldFocused) with a per-field @FocusState (EditNotesSection and PriceCurrencySection do the same)"
    - from: drinkpulse/DesignSystem/KeyboardDismissButton.swift
      to: drinkpulse/Localizable.xcstrings
      via: "String(localized: \"keyboard.hide\") for the button title and accessibility label"
    - from: drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift
      to: drinkpulse/DesignSystem/KeyboardDismissButton.swift
      via: "accessibilityIdentifier keyboard.hide located with app.buttons[\"keyboard.hide\"]"
---

<objective>
Finish and ship the owner-approved keyboard-dismiss prototype: a Hide Keyboard button above the keyboard on Add Drink step 2 (name, notes, price) and on Edit Drink, plus interactive scroll-to-dismiss on both forms.

Purpose: bug fix. Once a text field was focused there was no way to hide the keyboard on Add Drink step 2: no keyboard toolbar, the vertical-axis fields (notes, and name/price at accessibility sizes) turn Return into a newline, and the price field uses a decimal pad with no Return key.

Output: English String Catalog value, Edit Drink parity (`scrollDismissesKeyboard`), two XCUITest classes (mandatory per AGENTS.md for a user-facing change), DEVLOG entry, living-docs audit, current-focus update.

The prototype is already in the working tree (uncommitted) and was approved on a physical device. It is LOCKED: do not redesign it, rename the modifier, change the per-field FocusState approach, or swap the icon for a "Done" label. It acts as the tracer for this plan: the thinnest end-to-end path (field focus, keyboard toolbar button, focus cleared) already exists, so the work below finishes it and proves it with UI tests, starting with one test that proves XCUITest can see the keyboard and the button before the other cases are added.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@.planning/STATE.md
@drinkpulse/DesignSystem/KeyboardDismissButton.swift
@drinkpulse/Features/History/Components/CustomNameSuggestionSection.swift
@drinkpulse/Features/History/Components/EditNotesSection.swift
@drinkpulse/Features/History/Components/PriceCurrencySection.swift
@drinkpulseUITests/Features/AddDrink/CurrencyUITests.swift
@drinkpulseUITests/Features/AddDrink/CustomNameAutocompleteUITests.swift
@drinkpulseUITests/Features/History/EditDrinkPushUITests.swift

Project rules that apply (AGENTS.md, follow in full): English-only strings through `String(localized:)`; no schema or model change; no network, no logging of user data; Swift 6 strict concurrency, zero warnings; files under 300 lines; no force unwraps in production code; tests mirror the source tree; never `git push`; commit messages carry NO AI attribution lines (AGENTS.md overrides any default attribution); commit prefix `[quick-261127-phg]`. Build and test on the iPhone 18 Pro iOS 27 simulator only, never the owner's physical iPhone. Do NOT run the full suite.

Tooling: prefer Xcode MCP (`XcodeListWorkspaces` first, pass the `workspaceIdentifier` whose path ends with `drinkpulse.xcodeproj`; `BuildProject`, `RunSomeTests`; confirm the active run destination is the iPhone 18 Pro simulator with `XcodeListRunDestinations` and switch with `XcodeSwitchRunDestination` if not). Use the `xcodebuild` commands in each `<automated>` block when MCP is unavailable, times out on UI tests, or the work runs in a git worktree. The simulator id is derived inline, never hard-coded.
</context>

<tasks>

<task type="auto">
  <name>Task 1: Finish the code (English string, Edit Drink parity), build, commit</name>
  <files>drinkpulse/Localizable.xcstrings, drinkpulse/Features/History/EditEventView.swift</files>
  <read_first>
    - drinkpulse/DesignSystem/KeyboardDismissButton.swift (locked prototype; read only)
    - drinkpulse/Localizable.xcstrings (the empty `keyboard.hide` entry near the `List` key, and the sibling `editDrink.customName` entry as the shape to copy)
    - drinkpulse/Features/History/EditEventView.swift (the `Form` body, around lines 92-150)
    - drinkpulse/Features/AddDrink/DrinkDetailInputView.swift (existing `.scrollDismissesKeyboard(.interactively)` placement after `.brandListBackground()`)
  </read_first>
  <action>
    1. Confirm the working tree still holds the approved prototype: `git status --short` must list exactly these six paths and nothing else (KeyboardDismissButton.swift untracked): drinkpulse/DesignSystem/KeyboardDismissButton.swift, drinkpulse/Features/AddDrink/DrinkDetailInputView.swift, drinkpulse/Features/History/Components/CustomNameSuggestionSection.swift, drinkpulse/Features/History/Components/EditNotesSection.swift, drinkpulse/Features/History/Components/PriceCurrencySection.swift, drinkpulse/Localizable.xcstrings. If anything else is modified, stop and report it; do not sweep unrelated changes into the commit. Do not edit any of the prototype Swift files other than as listed below (owner-approved, locked).
    2. In drinkpulse/Localizable.xcstrings replace the empty auto-extracted `keyboard.hide` entry with an entry shaped exactly like the sibling `editDrink.customName` entry: `extractionState` manual, `localizations` with only `en`, `stringUnit` with `state` translated and `value` "Hide Keyboard". English only: add no other language. Keep the entry at the same position (between the preceding key and `List`) and keep the file valid JSON. Without this value the button would be announced and labelled with the raw key.
    3. In drinkpulse/Features/History/EditEventView.swift add `.scrollDismissesKeyboard(.interactively)` on the `Form`, directly after `.brandListBackground()` and before the comment block that introduces `.navigationDestination`, mirroring DrinkDetailInputView. This gives Edit Drink parity with Add Drink (owner-approved task scope). Edit Drink already gets the Hide Keyboard button through the shared Section components.
    4. No new SwiftUI preview and no new unit test, by judgement under AGENTS.md: KeyboardDismissButton.swift is a view modifier, not a view (sibling modifier files WithMotion.swift and FirstRunReveal.swift carry no preview either); a `.keyboard` toolbar item cannot render in the canvas without a focused field and a software keyboard; and every host view (CustomNameSuggestionSection, EditNotesSection, PriceCurrencySection) already has previews. It is a pure presentation modifier without logic, so it is outside the unit-coverage denominator; the XCUITest classes in Task 2 are the required gate. Record this rationale in the DEVLOG entry in Task 3.
    5. Build with zero warnings (command in verify). If the build reports a warning, fix it at the source; never suppress.
    6. Commit atomically with explicit paths (never `git add -A`): the six prototype paths plus drinkpulse/Features/History/EditEventView.swift. Message: `[quick-261127-phg] add keyboard dismiss button to Add Drink and Edit Drink forms`. No AI attribution lines. Never push.
  </action>
  <verify>
    <automated>python3 -I -c "import json;json.load(open('drinkpulse/Localizable.xcstrings'))" && test "$(grep -A8 '"keyboard.hide"' drinkpulse/Localizable.xcstrings | grep -c '"value" : "Hide Keyboard"')" = 1 && test "$(grep -c 'scrollDismissesKeyboard(.interactively)' drinkpulse/Features/History/EditEventView.swift)" = 1 && export LOCAL_IOS_27_UDID=$(xcrun simctl list devices available | grep -m1 "iPhone 18 Pro (" | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}') && xcrun simctl bootstatus "$LOCAL_IOS_27_UDID" -b >/dev/null && set -o pipefail && xcodebuild -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" build 2>&1 | tee "$TMPDIR/phg-build.log" | tail -5 && test "$(grep -c 'warning:' "$TMPDIR/phg-build.log")" = 0 && S=$(git log -1 --format=%s) && [[ "$S" == "[quick-261127-phg]"* ]] && test -z "$(git status --short drinkpulse)"</automated>
    Baselines recorded against the pre-task tree. String-value gate (count of the "Hide Keyboard" value lines) [HEAD=0 EXPECT==1]. EditEventView scroll-dismiss gate (count) [HEAD=0 EXPECT==1]. The zero-warnings check is a regression guard, not a deliverable criterion: the project baseline is already 0 warnings (DEVLOG 2026-11-27), so it carries no HEAD measurement; it exists so a new warning fails the task. Dirty-path count under drinkpulse/ is zero only after the commit; before it, the six prototype paths show [HEAD=6 EXPECT==0]. The commit-subject gate is boolean: it fails at HEAD because the last commit is the unrelated 2cbb880.
  </verify>
  <done>`keyboard.hide` has the English value "Hide Keyboard"; Edit Drink's Form has `.scrollDismissesKeyboard(.interactively)`; Debug build succeeds with 0 warnings; one local commit prefixed `[quick-261127-phg]` contains the seven code paths with no attribution lines; the working tree under drinkpulse/ is clean; nothing was pushed.</done>
</task>

<task type="auto">
  <name>Task 2: XCUITest coverage for Add Drink step 2 and Edit Drink, scoped run, commit</name>
  <files>drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift, drinkpulseUITests/Features/History/EditKeyboardDismissUITests.swift</files>
  <read_first>
    - drinkpulseUITests/Features/AddDrink/CurrencyUITests.swift (launch arguments, `openBeerDetail()`, the `swipeUp` fallback for the lower price row)
    - drinkpulseUITests/Features/AddDrink/CustomNameAutocompleteUITests.swift (Custom Name field lookup, typing, `drinkForm.confirm`)
    - drinkpulseUITests/Features/History/EditDrinkPushUITests.swift (`openEdit()`, `editBar`, `row(containing:)`, `tapInForm`/`isOnScreen` drag from low on screen so the swipe does not turn the serving wheels)
    - drinkpulseUITests/Features/History/HistoryInteractionUITests.swift (lines ~175-195: notes field is a text view, with a text-field fallback by placeholder)
    - drinkpulse/DesignSystem/KeyboardDismissButton.swift (identifier `keyboard.hide`)
  </read_first>
  <action>
    Create two XCUITest classes. Both are `@MainActor final class ... : XCTestCase`, `continueAfterFailure = false`, and launch with the same three arguments the neighbouring tests use: `-dp_onboarding_done YES`, `-dp_uitest YES`, `-dp_uitest_unit metric`. These are the existing gated hooks; add no new hook and type only fixed synthetic strings, never real personal data. The simulator system locale may not be English, but this feature has no system-process UI: assert only on app-rendered text and on stable identifiers.

    File 1, drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift, class `KeyboardDismissUITests`. Private helper `openBeerDetail()` copied from CurrencyUITests (Today tab, Add Drink button, Beer row, wait for the "Beer" navigation bar). Private `hideButton` is `app.buttons["keyboard.hide"]`. Private helper `assertHideButtonHidesKeyboard(tapping field)`: tap the field; assert `app.keyboards.firstMatch.waitForExistence(timeout: 5)` (precondition: the keyboard is really up, so the test cannot pass vacuously); assert `hideButton.waitForExistence(timeout: 5)`; tap `hideButton`; assert `app.keyboards.firstMatch.waitForNonExistence(timeout: 5)` and `hideButton.waitForNonExistence(timeout: 5)`. Every assertion carries a message that names the field. Private helper that scrolls a lazy form row into view: the rows below the fold do not exist in the hierarchy until laid out, so it takes a closure returning the element (re-evaluated every pass), and while the element does not exist or sits outside the window minus the same 120/100 margins used by `isOnScreen` in EditDrinkPushUITests it drags from normalized (0.5, 0.85) to (0.5, 0.25) with `press(forDuration: 0.05, thenDragTo:)`, sleeps 0.8 s, up to 6 passes; a swipe from the screen centre would spin the serving wheels. Always scroll while the keyboard is hidden, because interactive scroll-dismiss would also close it.
    Tests (three methods, one launch each, so a failure names its field): `test_nameField_hideButtonHidesKeyboard` (Custom Name text field; first type "Hide test" and after the hide assert the field value is still "Hide test", dismissing must not clear text); `test_notesField_hideButtonHidesKeyboard` (the notes field is a vertical-axis text field: use `app.textViews.firstMatch` when it exists, otherwise the text field with the placeholder "e.g. Friday pub night with Anna", re-evaluated on every scroll pass); `test_priceField_hideButtonHidesKeyboard` (text field "Price (optional)").

    File 2, drinkpulseUITests/Features/History/EditKeyboardDismissUITests.swift, class `EditKeyboardDismissUITests`, one test `test_editDrinkNameField_hideButtonHidesKeyboard`. Copy the `launch()` and `openEdit()` shape and the `editBar` / `row(containing:)` helpers from EditDrinkPushUITests (History tab, seeded 500 ml beer row, wait for the "Edit Drink" navigation bar). Tap the Custom Name text field, type "Hide test", run the same keyboard-exists / button-exists / tap / keyboard-gone / button-gone checks, then assert the field value is still "Hide test" and `editBar` still exists (hiding the keyboard must not pop the screen). Duplicate the small keyboard-cycle helper locally rather than creating a shared support file for two call sites.

    Do not assert the interactive scroll-dismiss gesture in a UI test (drag-driven keyboard dismissal is timing-sensitive and would be flaky); its presence is covered by the Task 1 grep gate and the owner's on-device approval. Say so in the DEVLOG entry.

    Order of work (tracer first): write only `test_nameField_hideButtonHidesKeyboard`, run that one test, and confirm XCUITest finds the software keyboard and `app.buttons["keyboard.hide"]`. If the button is not found as a button but the identifier exists under another element type, make the lookup a single helper over `app.descendants(matching: .any)` filtered by identifier, and use it everywhere. If the keyboard never appears, the simulator is most likely on a connected hardware keyboard: turn off Simulator I/O > Keyboard > Connect Hardware Keyboard (or `defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool NO` then relaunch Simulator), and note it in the DEVLOG; do not weaken the keyboard-exists precondition. Only then add the notes, price and Edit Drink tests.

    Run the scoped set on the iPhone 18 Pro simulator only (never the physical iPhone): the two new classes plus regression classes CustomNameAutocompleteUITests and CurrencyUITests, plus EditDrinkPushUITests because the Edit Drink form changed in Task 1. Use Xcode MCP `RunSomeTests` with those `drinkpulseUITests` identifiers when it works, otherwise the xcodebuild command below. Confirm from the log that the four new test names actually executed. Fix any failure at its cause; do not skip or loosen a test.

    Keep both files under 300 lines (expected ~100-130 each) and in the folders above (tests mirror the source tree; the target is a synchronized folder, no project.pbxproj edit). Commit atomically, explicit paths only: `[quick-261127-phg] add keyboard dismiss UI tests for Add Drink and Edit Drink`. No AI attribution lines. Never push.
  </action>
  <verify>
    <automated>export LOCAL_IOS_27_UDID=$(xcrun simctl list devices available | grep -m1 "iPhone 18 Pro (" | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}') && xcrun simctl bootstatus "$LOCAL_IOS_27_UDID" -b >/dev/null && set -o pipefail && xcodebuild test -project drinkpulse.xcodeproj -scheme drinkpulse -configuration Debug -destination "platform=iOS Simulator,id=$LOCAL_IOS_27_UDID" -only-testing:drinkpulseUITests/KeyboardDismissUITests -only-testing:drinkpulseUITests/EditKeyboardDismissUITests -only-testing:drinkpulseUITests/CustomNameAutocompleteUITests -only-testing:drinkpulseUITests/CurrencyUITests -only-testing:drinkpulseUITests/EditDrinkPushUITests 2>&1 | tee "$TMPDIR/phg-test.log" | tail -25 && grep -c "TEST SUCCEEDED" "$TMPDIR/phg-test.log" && test "$(grep -E "Test [Cc]ase .*(KeyboardDismissUITests|EditKeyboardDismissUITests).* passed" "$TMPDIR/phg-test.log" | wc -l | tr -d ' ')" -ge 4 && test "$(wc -l drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift | awk '{print $1}')" -lt 300 && test "$(wc -l drinkpulseUITests/Features/History/EditKeyboardDismissUITests.swift | awk '{print $1}')" -lt 300 && S=$(git log -1 --format=%s) && [[ "$S" == "[quick-261127-phg]"* ]]</automated>
    Baselines: new-test pass-line count (the two classes do not exist at HEAD; expect the 4 distinct new tests) [HEAD=0 EXPECT>=4]; TEST SUCCEEDED line count [HEAD=0 EXPECT==1]. Scoped run only: do not run the full suite.
  </verify>
  <done>Four new UI tests (three Add Drink step 2: name, notes, price; one Edit Drink: name) pass and each asserts keyboard shown, Hide Keyboard button shown, tap hides both; name tests also keep the typed text; regression classes CustomNameAutocompleteUITests, CurrencyUITests and EditDrinkPushUITests stay green; run was on the iPhone 18 Pro simulator; tests committed locally with the `[quick-261127-phg]` prefix and no attribution; nothing pushed.</done>
</task>

<task type="auto">
  <name>Task 3: DEVLOG entry, living-docs audit, current-focus, file-size gate, commit</name>
  <files>docs/DEVLOG.md, docs/architecture.md, .claude/context/current-focus.md</files>
  <read_first>
    - docs/DEVLOG.md (tail: the 2026-11-27 15:45 entry "Date of birth removed (quick 261127-l7y)" shows the heading style, the Apple-sources block and the Tests / Open sections)
    - docs/architecture.md (section "Accessibility and motion", the bullets that list DesignSystem files)
    - .claude/context/current-focus.md (top "Status" section and how older statuses are kept as "Historical" sections)
    - README.md, .planning/PROJECT.md, docs/domain.md, .planning/ROADMAP.md (audit only)
  </read_first>
  <action>
    1. Look up exact documentation paths and availability with Xcode MCP `DocumentationSearch` (framework SwiftUI): `ToolbarItemPlacement.keyboard`, `scrollDismissesKeyboard(_:)`, `focused(_:)`, `FocusState`, `submitLabel(_:)`; and the HIG pages Virtual keyboards (iOS: place custom controls above the keyboard thoughtfully; the standard toolbar adopts Liquid Glass; Best practices on `submitLabel(_:)`) and Accessibility, Mobility ("offer alternatives to gestures"). Record only what the results actually show; if they do not show an introduction version, say so explicitly, as the 2026-11-27 DEVLOG entry does. All APIs run on the iOS 27 deployment target (Debug build against the iOS 27.2 SDK, 0 warnings).
    2. Append, never edit existing text, a new entry at the end of docs/DEVLOG.md in English with the heading style `## YYYY-MM-DD HH:MM — Keyboard dismiss button on Add Drink and Edit Drink (quick 261127-phg)` (take date and time from `date '+%Y-%m-%d %H:%M'`). Cover: the bug and why Return could not hide the keyboard (vertical-axis fields turn Return into a newline, decimal pad has no Return key, focus was only cleared by tapping a name suggestion); what shipped (per-field `@FocusState` plus `.keyboardDismissButton(_:)` in the three Section components, `.submitLabel(.done)` on the name field, `.scrollDismissesKeyboard(.interactively)` on both Forms, `keyboard.hide` = "Hide Keyboard"); owner approved the prototype on a physical device; Apple sources consulted (paths and availability from step 1, as listed above); rationale for the icon-only button rather than a "Done" label (avoid confusion with the existing confirm/save button); rejected alternative: a form-level `.focused` on the Form did not reach fields inside Sections and failed on device; note that `DoneButton` in Apple's sample is not a SwiftUI API; the no-preview / no-unit-test judgement for KeyboardDismissButton.swift (view modifier, rationale from Task 1); that interactive scroll-dismiss is not UI-tested (timing-sensitive) and is covered by the owner's device check; tests run (the five classes from Task 2, counts from the log), simulator iPhone 18 Pro only, no full suite, no coverage re-measurement; any simulator hardware-keyboard note from Task 2; open items, if any.
    3. Living-docs audit per AGENTS.md; update only where reality now differs. docs/architecture.md: add one short bullet under "Accessibility and motion" describing `DesignSystem/KeyboardDismissButton.swift`: `keyboardDismissButton(_:)` takes a `FocusState<Bool>.Binding`, adds a `.keyboard` toolbar item with an icon-only Hide Keyboard button (identifier `keyboard.hide`) only while that field is focused; each text field owns its own FocusState (a form-level focus did not reach fields inside Sections); used by CustomNameSuggestionSection, EditNotesSection and PriceCurrencySection, so Add Drink and Edit Drink both get it; forms also set `.scrollDismissesKeyboard(.interactively)`. README.md, .planning/PROJECT.md, docs/domain.md and .planning/ROADMAP.md: read, change nothing unless a statement is now false (expected: no change; README's Add Drink section is a feature list and does not enumerate keyboard behaviour). If `.planning/codebase/STRUCTURE.md` or `.planning/codebase/ARCHITECTURE.md` enumerate DesignSystem files (grep for DPAdaptiveStack), add KeyboardDismissButton.swift there in the same style; otherwise leave them. Do not edit .planning/STATE.md (the quick-task orchestrator updates it) or any frozen plan or ADR. Add to .claude/context/open-questions.md only if a genuinely new unresolved question surfaced; none is expected.
    4. Update .claude/context/current-focus.md: replace the top "Status" section with a short 2026-11-27 entry for quick task 261127-phg (what shipped, tests run, that nothing is pushed, and the same open "Next" owner decisions as before: onboarding audit contrast issues; when to run the full suite and coverage on `main`), and demote the previous top section "Status: date of birth removed (2026-11-27)" to a "Historical:" heading in the existing style, keeping its body.
    5. Run the file-size check and fix any production file over 300 lines (none expected; test files are outside this command's scope and two pre-existing oversized test files are tracked elsewhere).
    6. Commit atomically with explicit paths (DEVLOG, architecture.md, current-focus.md, plus any other doc actually changed): `[quick-261127-phg] docs: record keyboard dismiss button`. No AI attribution lines. Never push.
  </action>
  <verify>
    <automated>test "$(grep -c '^## .*quick 261127-phg' docs/DEVLOG.md)" = 1 && test "$(grep -c 'Hide Keyboard' docs/DEVLOG.md)" -ge 1 && test "$(grep -c 'keyboardDismissButton' docs/architecture.md)" -ge 1 && test "$(grep -c 'quick 261127-phg\|261127-phg' .claude/context/current-focus.md)" -ge 1 && H=$(git rev-parse HEAD) && N=$(git diff --numstat $H^..$H -- docs/DEVLOG.md) && [[ "$N" == *$'\t'0$'\t'docs/DEVLOG.md ]] && test -z "$(find drinkpulse -name '*.swift' -not -path '*/Preview Content/*' | xargs wc -l | awk '$1 > 300 && $2 != "total" {print}')" && S=$(git log -1 --format=%s) && [[ "$S" == "[quick-261127-phg] docs"* ]] && test -z "$(git status --short docs .claude drinkpulse drinkpulseUITests)"</automated>
    Baselines: DEVLOG heading count [HEAD=0 EXPECT==1]; Hide Keyboard mentions in DEVLOG [HEAD=0 EXPECT>=1]; keyboardDismissButton mentions in docs/architecture.md [HEAD=0 EXPECT>=1]; current-focus mentions of 261127-phg [HEAD=0 EXPECT>=1]. Regression guards without a HEAD measurement because they hold at HEAD by design: zero lines deleted from DEVLOG by the docs commit (append-only rule) and no production Swift file over 300 lines. The commit-subject and clean-tree gates are boolean and fail until the docs commit exists.
  </verify>
  <done>docs/DEVLOG.md has one new appended entry (existing entries untouched) with date and time, Apple sources and availability as returned by documentation search, rationale, rejected alternatives and test results; docs/architecture.md describes the keyboard-dismiss modifier and pattern; other living docs checked and unchanged unless contradicted; .claude/context/current-focus.md reflects this task with the previous status demoted to Historical; no production Swift file over 300 lines; docs committed locally with the `[quick-261127-phg]` prefix and no attribution; nothing pushed.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| User input to focused field | Text typed into the name, notes and price fields reaches only that field's binding; the new button only clears focus and handles no data |
| UI-test process to app | Launch arguments `-dp_uitest` and friends are existing Debug-gated hooks; no new hook is added |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-phg-01 | Information disclosure | KeyboardDismissButton / field sections | low | mitigate | No logging, telemetry or network added; the button closure only sets a `FocusState` to false and never reads the field text. Verified in review: no `print`, no `Logger`, no URL use in the changed files |
| T-phg-02 | Information disclosure | UI tests and DEVLOG | low | mitigate | Tests type only the fixed synthetic string "Hide test" into the `-dp_uitest` store; no real personal data enters tests, logs or docs |
| T-phg-03 | Denial of service | Keyboard toolbar item | low | accept | Worst case is a missing or unlabelled button, a usability defect caught by the UI tests and by the English String Catalog gate; no data is at risk |
| T-phg-SC | Tampering | npm/pip/cargo installs | low | accept | No package-manager installs and no new third-party dependency in this plan; legitimacy gate not triggered |
</threat_model>

<verification>
- `git log --oneline -3` shows three local commits prefixed `[quick-261127-phg]` (code, UI tests, docs), none carrying an attribution line; `git status` is clean for drinkpulse/, drinkpulseUITests/, docs/ and .claude/.
- Zero-warning Debug build on the iPhone 18 Pro simulator; scoped UI run (KeyboardDismissUITests, EditKeyboardDismissUITests, CustomNameAutocompleteUITests, CurrencyUITests, EditDrinkPushUITests) green. No full suite.
- No schema or model change, no network, no push.
</verification>

<success_criteria>
On Add Drink step 2 (name, notes, price) and on Edit Drink, a focused text field shows a labelled Hide Keyboard button above the keyboard that hides it, both forms also dismiss the keyboard on an interactive scroll, UI tests prove it on the simulator, and the DEVLOG, architecture doc and current-focus reflect reality.
</success_criteria>

<output>
Create `.planning/quick/261127-phg-keyboard-dismiss-button-on-add-drink-ste/261127-phg-SUMMARY.md` when done
</output>
