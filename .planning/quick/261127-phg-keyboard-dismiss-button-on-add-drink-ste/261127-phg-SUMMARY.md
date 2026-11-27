---
phase: quick-261127-phg
plan: 01
subsystem: ui
tags: [swiftui, keyboard, accessibility, xcuitest]
requires: []
provides:
  - keyboardDismissButton(_:) modifier (Hide Keyboard button above the keyboard)
  - scrollDismissesKeyboard(.interactively) on Add Drink step 2 and Edit Drink forms
affects: [AddDrink, History/EditDrink]
tech-stack:
  added: []
  patterns: [per-field FocusState plus keyboard toolbar item]
key-files:
  created:
    - drinkpulse/DesignSystem/KeyboardDismissButton.swift
    - drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift
    - drinkpulseUITests/Features/History/EditKeyboardDismissUITests.swift
  modified:
    - drinkpulse/Features/AddDrink/DrinkDetailInputView.swift
    - drinkpulse/Features/History/EditEventView.swift
    - drinkpulse/Features/History/Components/CustomNameSuggestionSection.swift
    - drinkpulse/Features/History/Components/EditNotesSection.swift
    - drinkpulse/Features/History/Components/PriceCurrencySection.swift
    - drinkpulse/Localizable.xcstrings
    - docs/DEVLOG.md
    - docs/architecture.md
    - .planning/codebase/STRUCTURE.md
    - .claude/context/current-focus.md
decisions:
  - "Icon-only Hide Keyboard button, not a Done label (avoids confusion with the confirm button)"
  - "Per-field FocusState; form-level focus did not reach fields inside Sections"
  - "No preview or unit test for the modifier file; UI tests are the gate"
metrics:
  duration: ~20 min
  completed: 2026-11-27
status: complete
commits: 3
plan_head_before: 2cbb880e20d6e16c743e3c64de5f174c287b7ce6
plan_head_after: faa77b7d8e70db063a5295e60c6d5ea98995cfb2
actuals:
  tokens: 20000
  tasks: 3
  commits: 3
---

# Phase quick-261127-phg Plan 01: Keyboard dismiss button Summary

Hide Keyboard icon button above the keyboard for the name, notes and price fields on Add Drink step 2 and the name field on Edit Drink, plus interactive scroll-to-dismiss on both forms.

## Commits

- 825c8f3: code (prototype committed, English `keyboard.hide` = "Hide Keyboard", `scrollDismissesKeyboard` on Edit Drink)
- e14183d: UI tests
- faa77b7: docs (DEVLOG, architecture, STRUCTURE, current-focus)

## Verification

- Build via Xcode MCP on iPhone 18 Pro: succeeded, 0 warnings.
- Scoped `xcodebuild test -only-testing:` on iPhone 18 Pro simulator: 12 of 12 passed, `** TEST SUCCEEDED **`. Executed tests:
  - KeyboardDismissUITests: test_nameField_hideButtonHidesKeyboard, test_notesField_hideButtonHidesKeyboard, test_priceField_hideButtonHidesKeyboard
  - EditKeyboardDismissUITests: test_editDrinkNameField_hideButtonHidesKeyboard
  - CustomNameAutocompleteUITests: test_typingPrefix_showsSuggestion_tapFillsField
  - CurrencyUITests: test_currencyControl_defaultsToProfile_andFollowsSelection, test_settingsCurrency_becomesAddDefault
  - EditDrinkPushUITests: test_changeType_showsCheckmarkOnCurrent, test_deleteDrink_confirms_thenPops, test_logAgain_logsStoredDrink_discardsEdits, test_save_popsToHistory_andShowsChange, test_tapRow_pushesEditDrink_withBackButton
- No file over 300 lines under drinkpulse/. No full suite, no coverage re-measurement. Nothing pushed.
- Run destination was switched to iPhone 18 Pro for the work and restored to "iPhone Dawid" afterwards; nothing ran on the physical device.

## Deviations from Plan

- Xcode MCP `RunSomeTests` reported the new test class "not found" (target not re-indexed), so tests ran through `xcodebuild test -only-testing:` as the plan allows.
- Plan's helper typed the same string in every field; the price field uses a decimal pad, so the helper takes a `typing:` parameter ("12" for price). No behavioural deviation.
- Commits landed on `main` (protected-branch guard not applied: the orchestrator dispatched this task sequentially on the main working tree, as the repo's workflow does).
- The Task 1 `xcodebuild` build command was replaced by the Xcode MCP `BuildProject` plus `GetBuildLog` (warnings: 0).
- Task 3 also edited `.planning/codebase/STRUCTURE.md` (added `KeyboardDismissButton.swift`), as the plan's step 3 conditional required.

## Documentation notes

DocumentationSearch returned `ToolbarItemPlacement.keyboard`, `scrollDismissesKeyboard(_:)`, `ScrollDismissesKeyboardMode.interactively`, `focused(_:)` and `FocusState` pages. It returned no `submitLabel(_:)` page and only Related/tvOS/visionOS excerpts of the HIG Virtual keyboards page, so no claim is cited from those; recorded in the DEVLOG entry. No introduction versions were shown.

## Known Stubs

None.

## Threat Flags

None. No network, logging, model or schema change.

## Self-Check: PASSED

- FOUND: drinkpulse/DesignSystem/KeyboardDismissButton.swift
- FOUND: drinkpulseUITests/Features/AddDrink/KeyboardDismissUITests.swift
- FOUND: drinkpulseUITests/Features/History/EditKeyboardDismissUITests.swift
- FOUND commits: 825c8f3, e14183d, faa77b7
