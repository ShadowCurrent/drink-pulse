# 0057 — Execution Log

Append-only. Never edit or delete previous entries.

---

## 2026-12-30 — Start: plan frozen, rulings before the first task

### Done
- The owner approved the plan. Branch `plan-0057-drink-templates` from `152ef2b7`.
- **Tests (owner's choice):** unit tests as always, UI tests one class at a time, no full suite.
- **Agents (owner's choice):** Opus, effort high, at most two implementers at once, each in its own worktree; a fresh reviewer after each task, two independent
  ones for `SchemaV7` and for the final review.

### Rulings of the main session, from checking the plan against the code
1. **Task 1** also fixes compile errors caused by the optional `DrinkTemplate.events`, not only by the two removed fields. Until Task 2 the backup format stays as it is.
2. **Hidden types are normalized on reading too.** An imported value `cognac` reads as `brandy`, and showing Brandy again removes both. Otherwise a type could stay hidden with no switch to bring it back.
   An imported value that contains a comma is split.
3. **Task 3** may touch every `switch` over `DrinkFormSource` and `AddDrinkRoute` as far as needed to compile (`AddDrinkDraft`). The behaviour of a template there comes with Task 6.
4. **Wave 2:** the UI tests of Task 5 that open Add Drink need the code of Task 4. The agent of Task 5 writes them; they run after Task 4 is merged into its branch and before Task 5 is merged.
5. **Icon names:** the spoken names of the template icons are missing in the table of strings. The main session adds them to the catalog before wave 2.

## 2026-12-30 — Task 1: SchemaV7

### Done
- `SchemaV6` is a frozen snapshot, `SchemaV7` points at the live classes, the stage `v6ToV7` is lightweight. Commit `4c38b247`.
- `DrinkTemplate`: price, currency and notes added, `isFavorite` and `colorHex` removed, `events` optional. `UserProfile`: hidden types, layout, Recent.
- On real store files every value, link and default survives: V1 to V6 stores, 40 linked drinks, a process killed before or after the step. The golden row of V6
  is unchanged and matches.

### Sources
- Xcode documentation, 2026-12-30: SwiftData `MigrationStage.lightweight(fromVersion:toVersion:)`; "Syncing model data across a person's devices", "Define a
  CloudKit compatible schema" (all relationships must be optional). Apple does not document that defaults fill existing rows or that links survive, so tests
  pin both. ADR 0021: the last stage stays lightweight.

### Deviations from plan
- `DrinkTypeGroup.pickerCategory` moved unchanged from `Features/AddDrink/` to `Domain/DrinkTypeGroup.swift`, its test too: Domain must not depend on a feature,
  and the backup records need it outside the main actor.

### Verification
- Red: 27 of 33 new tests failed. Green: 1012 of 1012 in the last five runs of `drinkpulseTests/Domain/`, `Features/Recovery/` and two more classes.
- Not explained yet: `RecoveredDataModelTests/add_survivesADeleteDuringTheWrite()` failed once in 7 such runs, never in 8 runs of the base. Probably a race in the
  test itself. Goes to Task 2.

### Review
- Two independent reviewers, both approved, nothing critical or important. The data safety reviewer also wrote a V6 store with the code of `efbc9ca3` and opened it with
  `4c38b247`: 30 drinks and 20 links intact.
- Passed on to Task 2: a test that migrates a V6 store with the version identifier that production writes (`1.0.0`); one shared parser of the hidden
  types; a test type that has the name of the new `TemplateValues`.
- Passed on to Task 5: Settings writes the layout and Recent only through `touchingBinding`.
- Two older, rare cases in which a rollback uses an outdated backup are recorded in `.planning/codebase/CONCERNS.md`. Not changed here.

## 2026-12-30 — Task 2: backup, import and restore

### Done
- Review notes of Task 1 (`ebc0c34e`): a V6 store as production writes it migrates with all values and links; two test types renamed; the failing
  `add_survivesADeleteDuringTheWrite` was a race in the test, proven by forcing the order, and is deterministic now.
- Templates (price, currency, notes, hidden) and the drink list settings go through backup, import and restore (`fe6882a9`). Files without the new fields import and leave
  the current settings; `colorHex` and `isFavorite` are ignored. Unusable templates are counted apart from drinks and shown.

### Sources
- Xcode documentation, 2026-12-30: `JSONEncoder.encode(_:)` throws `EncodingError.invalidValue` for infinity and NaN by default, so such values are left out.

### Deviations from plan
- The three template texts of the import result have plural forms instead of one `%d` text, and "0 imported" is left out when a file has only templates.
- The restore summary says why a template can't be restored. One new text.
- `BackupExport` also drops a price of a drink that is not finite. Before, one such price made the whole backup fail.
- More files than planned: `UITestSeed+Recovery`, `UITestSeed+CSVImport` (`-dp_uitest_sample_json`), `RecoveredDataUITests`, `CSVImportUITests`, for UI tests of the new texts.

### Verification
- Red: 56 issues in 153 tests, and the UI test of the new line. Green: 1222 of 1222 unit tests (`Domain`, `Services`, `Features/Recovery`, `Features/Settings`), after the fixes 40 of 40 in
  three classes. UI: `RecoveredDataUITests` (10, plus 2 expected audit failures), `ExportUITests` 7, `CSVImportUITests` 3. The Release build succeeds.
- `xcodebuild` was used for whole folders, repetitions and coverage, which Xcode MCP lacks.

### Review
- One important finding (grammar at a count of 1) and three small ones, all fixed in `24dde27a` and re-reviewed. No path found that loses or resets data.
- Older than this plan and not changed: a body weight that is not finite would make the normal backup fail (`CONCERNS.md`).

## 2026-12-30 — Task 3: the shared contract

### Done
- `DrinkIdentity`, `TemplateValues`, `TemplateContent`, `TemplateActions`, `DrinkListSettings`, `TemplateText`, all strings of the feature, the dataset `templates` and three launch arguments (`39667cd3`).
  No screen shows a template yet.
- The 24 spoken icon names are in the catalog for Task 5.

### Sources
- Xcode documentation, 2026-12-30: SwiftData `ModelContext.rollback()` ("Discards pending inserts and deletes, restores changed models to their most recent committed
  state"), the reason why earlier edits are saved first and `addOrShow` never rolls back. Foundation `localizedStandardCompare(_:)` for the order of the names. No availability is
  shown for either; both compile for iOS 27.0 without a warning. There is no page for `isDeleted`; tests pin it.

### Deviations from plan
- **Contract:** `TemplateValues.all(_:)` is new and the only way to read templates from a query. The review showed that `TemplateValues.init` crashes on a deleted template, which a list can still hold for one render.
- `TemplateContent` has its own file, with `init(_ values:)`, `identity` and `normalized`. `trimmedName` moved from `RecentDrinks` to `DrinkIdentity`.
- Values that are not a number equal themselves in `DrinkIdentity`, as in the old text id.

### Verification
- Red: 67 of 88 tests failed on values. Green: 234 unit tests, `AddDrinkTypeListUITests` 10 of 10; after the fixes 37 of 37 in the three classes concerned. Debug and Release build without warnings; the
  Release binary has none of the test hooks. `xcodebuild` was used for whole folders and the Release build, which Xcode MCP lacks.

### Review
- One important finding (the crash above) and two small ones (a log text, a missing test case), fixed in `742e1e39`.

## 2026-12-30 — Task 4: Add Drink, step 1

### Done
- The list leaves out hidden types, hidden templates and, if chosen, Recent. Templates stand in My Templates or directly after their type. The search finds everything, templates first. A hint
  appears when no type and no template is visible (`efa882cd`, follow-up `64f01157`).
- Without a template and with default settings the list has the same rows, order and spoken text as before.

### Sources
- Xcode documentation, 2026-12-30: SwiftUI `ForEach` (a constant number of views per element in a `List`, stable ids). Each row is one `NavigationLink`, the id of a template is its
  uuid. No API is new in the app.

### Deviations from plan
- `DrinkListContent.templates(_:matching:)` and `pastDrinks(from:query:besides:)` hold the rules of the search, so that unit tests reach them. The section header and the type row of `DrinkTypeSections` are shared.

### Decisions of the main session
- A template row is read like a Recent row, name and serving, without its type. Hidden rows are not marked in the search results.
- Recent still looks at the 50 newest drinks only. Who logs mostly from templates can see fewer than three rows there, or none.

### Verification
- Red: 37 issues in unit tests and 7 of 7 UI tests. Green: 202 unit tests, `DrinkListStep1UITests` 9, `AddDrinkTypeListUITests` 10, `AddDrinkSearchedNameUITests` 8 (before the follow-up). After the merge
  230 unit tests on the plan branch. Looked at both layouts, search and hint in light, dark and AX5.

### Review
- Approved, nothing important. Four small points settled in `64f01157` and re-reviewed.

## 2026-12-30 — Task 5: the template form and Settings > Drink List

### Done
- One form for new and saved templates, and a form for a drink that Task 7 will open. Settings > Drink List: layout, Recent, My Templates with switches, the types with switches (`6b76cce5`, fixes `86cc766c`, merged `dc6f1ede`).
- The sections shared with Add Drink and Edit Drink (serving, name, price, notes) take parameters now. Their look and spoken text there did not change: element dumps before and after are equal.

### Sources
- Xcode documentation, 2026-12-30 (no availability shown; all compile for iOS 27.0): SwiftUI `interactiveDismissDisabled(_:)` stops the swipe, not a dismissal by code;
  `navigationDestination(item:destination:)` belongs outside lazy containers, so it is on the form; `GridItem.adaptive` for the icons at AX5. HIG, Sheets: one sheet at a time, so type and icon are pushed pages.

### Deviations from plan
- More files: `TemplateFormViewModel` (tests of Save and Delete), `TemplateFormRow`, `UserProfile+ShownBinding`, the UI test helper `DrinkListQueries`.
- A saved template with a damaged serving or a blank icon opens with the default of its type; Save repairs it. The footer about hidden drinks stands under My Templates, so that it is there without a profile too.

### Verification
- Red: 43 tests with 145 issues. Green: 456 unit tests, after the fixes 107 in the classes concerned. UI with Task 4 merged in: `DrinkListUITests` 5, `TemplateFormUITests` 6; before that `SettingsUITests` 8,
  `DrinkServingRowsUITests` 2, `CustomNameAutocompleteUITests` 1. After the merge into the plan branch: 1423 Swift Testing and 3 XCTest unit tests (`Domain`, `Settings`, `History`, `Templates`, `AddDrink`), no compiler warnings.
- `xcodebuild` was used after the merge because Xcode MCP cannot select whole folders. Looked at the form, the icon picker and Drink List in light, dark and AX5.

### Review
- One important finding: after a type change a "Low or No Alcohol" capsule brought back the default strength of the old type. Two small ones: a corrected price was ignored when it equalled the rounded text, and a UI test checked too late. All fixed and re-reviewed.
- Left for the final review: a strength that the user picks and that equals the default of the type follows a type change, because the form cannot tell the two apart. Left for Task 8: wheel options shared with `EditDrinkServing`, and the
  placeholder "Price (optional)", cut at AX5 in all three forms (older than this plan).

## 2026-12-31 — Task 6: Add Drink, step 2

### Done
- A template opens step 2 with all its values; the logged drink gets its name, icon and link. Drinks from Recent and the search keep their icon. The switch Save as Template saves the drink and a template
  together (`ec8cdf43`, fixes `145ec442`, merged `8095bcba`).

### Sources
- Xcode documentation, 2026-12-31: SwiftData `ModelContext.rollback()` and `insert(_:)` (a rolled back insert is discarded, so a failed save rolls back nothing here), `autosaveEnabled` (on for the main
  context). SwiftUI `Section` with its own footer. No API is new in the app; no availability is shown, it compiles for iOS 27.0.

### Deviations from plan
- **Price and currency are one pick in the draft.** With two, 8 EUR typed on a template became 8 USD on Beer.
- An untouched template price is logged exactly, because the field shows six digits at most. A damaged drink saved with the switch becomes a usable template, by the rule of the template form.
- `DrinkFormSave.swift` is a new file, so that tests reach the save without a view.

### Known limits
- The switch alone is no change, so closing does not ask. When the save with the switch fails, the user is not told, as for every drink logged today.
- Notes of a template with more than 500 characters are kept away from other drinks, but no test covers it.

### Verification
- Red: 102 issues in 48 tests, for the fixes 38 in 33. Green: 326 unit tests, `AddDrinkTemplateUITests` 8 (again after the fixes), `AddDrinkFlowUITests` 9, `UnsavedChangesUITests` 8, `AddDrinkAccessibilityAuditUITests` 6,
  `AddDrinkDynamicTypeUITests` 2. After the merge 1481 Swift Testing and 3 XCTest unit tests. Looked at both forms in light, dark and AX5.
- The implementer and both reviewers compared the draft with the one before this task over 100,000 or more random sequences without a template: no difference.

### Review
- One important finding: the currency of a template stayed on other drinks after its price was deleted. Three small ones. All fixed and re-reviewed. One new small point, a currency picked on a template that is forgotten in a
  rare sequence, goes to Task 8.

## 2026-12-31 — Task 7: History and Edit Drink

### Done
- A past drink can be saved as a template from a History row (swipe, context menu, accessibility action; in the list, the search results and the calendar day) and from Edit Drink. Edit Drink shows the stored icon
  (`32c6f984`, `a1c602c9`, `96faaac4`, merged `a085c1cd`).
- Symbol `bookmark` in both places, a neutral slate behind it in the swipe. SwiftUI toolbar items and `ToolbarSpacer` reach the UIKit-hosted bar; no UIKit change.

### Sources
- Xcode documentation, 2026-12-31 (no availability shown; all compile for iOS 27.0): SwiftUI `ToolbarSpacer` (new in the app, splits the bar into groups), `swipeActions(edge:allowsFullSwipe:content:)`,
  `sheet(item:onDismiss:content:)`. HIG, SF Symbols: outline in toolbars, fill in swipe actions.

### Deviations from plan
- **Bug found by the review and fixed here:** a change of the time zone gave every History section, and so every row, a new identity. A form opened from the list or the search results closed and lost what was typed.
  Sections are identified by `calendarDay` (year, month, day) now. This changed `HistoryViewModel`, `HistoryListQueryView` and `HistorySearchResultsQueryView`, which were outside the task.
- The House Lager drink of the UI test dataset has a price and notes, so that a test proves that they stay out of a template.

### Known limits
- A drink without a stored zone can move to another day when the zone changes. A form opened from its row still closes then, and typed text is lost (`CONCERNS.md`).
- At AX5 Delete in the context menu is reached by scrolling the menu. Whether VoiceOver lists both "Template" and "Save as Template" needs a device; the check planned in 0045 covers it.

### Verification
- Red: 32 issues in 8 unit tests, 8 of 8 UI tests; for the zone fix one unit test and two UI tests. Green: 228 unit tests, `SaveAsTemplateUITests` 11, `HistorySwipeActionsUITests` 6, `EditDrinkPushUITests` 6, `UnsavedEditUITests` 4,
  `EditDrinkAccessibilityAuditUITests` 3, `HistorySearchUITests` 11. After the merge all of `drinkpulseTests`: 2358 Swift Testing and 8 XCTest tests. Looked at swipe, menu, toolbar and form in light, dark and AX5.

### Review
- Approved, nothing important, four small points. All settled and re-reviewed.

## 2026-12-31 — Task 8: accessibility audits, documentation, coverage

### Done
- `TemplatesAccessibilityAuditUITests` audits step 1 (both layouts and the hint), Drink List, the template form, the icon picker and step 2 with the switch, in light, dark and AX5 (`b746a62b`, `b2f9c734`, merged `1e076e72`).
  "Add Template" drops its plus at the accessibility sizes, where it was clipped.
- A currency picked on a template no longer gets lost when a price typed there later is removed (`09434820`, `55a92ba7`). A test covers template notes of more than 500 characters. `LogAsTypeSection` uses the shared header.
- The price placeholder shows in full at the accessibility sizes (`d63d055c`). The price field at these sizes and the notes field at every size keep their accessibility label after typing (`4502648e`); both faults are older than
  this plan.
- ADR 0023, the domain and architecture docs, README, the planning documents, the codebase map, the focus and open-questions files and a DEVLOG entry (merged `565ba807`).

### Owner decisions, 2026-12-31
- **D57-A:** narrow, counted exemptions for the template screens: the swap of the picker "Show Templates", texts pushed off the screen by the enlarged text of the audit, and the Icon row under the glass bar.
- **D57-B:** the same for Settings in light and dark: contrast without an element (D13-01 extended) and `dynamicType` on four pickers. Correction to what the owner was told: the swap is not the cause of the four; the labels do scale.
- **D57-C:** the empty price field has two lines at the accessibility sizes, a typed price only the lines it needs.

### Sources
- Xcode documentation, 2026-12-31: XCUIAutomation `performAccessibilityAudit(for:_:)`, SwiftUI `TextField.init(_:text:axis:)` and `lineLimit(_:reservesSpace:)` ("expands to occupy the minimum number of lines"). No availability is
  shown; it compiles for iOS 27.0.

### Deviations from plan
- The wheel options stay in two places: the common part is two lines, a helper would be longer.

### Known limits
- No AX5 audit stop shows the whole Volume and Strength rows of the template form. With Strength in view the audit reports `dynamicType` and `textClipped` without an element, which D57-A does not cover. Pictures show both rows complete.
- "Switch without a name" in dark failed once in the first round and passed in every later run; an exemption would hide any clipped text there.
- At the smallest accessibility size the price placeholder fits on one line, so an empty line stands under it.
- `AddDrinkSearchedNameAuditUITests/test_longPhrase_ax5_wraps_andTheFirstTypeIsReachable` is red, also on the first commit of this branch: the swipe of the test moves "Beer" away.

### Verification
- After the merge all of `drinkpulseTests`: 2363 Swift Testing and 8 XCTest tests pass, no compiler warnings, no Swift file over 300 lines. UI, one class at a time: template audits 24, Settings audits 3, Add Drink audits 6, Edit Drink
  audits 3, History audits 7, `AddDrinkDynamicTypeUITests` 5, `KeyboardDismissUITests` 3, `EditKeyboardDismissUITests` 1, `AddDrinkTemplateUITests` 8, `SaveAsTemplateUITests` 11, `HistoryInteractionUITests` 18, `DrinkListUITests` 5.
- Coverage by the unit tests: every `Domain/` file of this plan 100 %, except `transferRepresentation` in `BackupExport` (framework glue); view models 99 %; `Services/`, not changed here, 86 % without its two UI test doubles.
  Views are covered by UI tests, whose coverage was not measured.

### Review
- Code: one important finding, the AX5 audits skipped the middle of two screens; three small ones; the first exemptions were too wide. All fixed and re-reviewed. Documents: six wrong statements, corrected.

## 2026-12-31 — Final review, fixes and verification

### Done
- Two fresh reviewers read the whole branch: one for correctness and data safety, one for the match with the design. Nothing critical, no path that loses stored data, every requirement has code and a test.
  Three important findings: an untrue footer, a swallowed error, a price field without a name for VoiceOver.
- One fix wave (`44e6d8d4` to `e43ee798`, merged `48f09659`) and one re-review: all points solved, nothing new.
  - The footer of Drink List said that hidden drinks do not appear in Add Drink, but Recent can show them. The hint for an empty list had the same fault.
  - When the template of the switch Save as Template could not be saved, only the log knew. An alert says so now; its OK closes the form. The drink stays and is stored once: a guard stops a second save.
  - The price field is named "Price" for VoiceOver at every text size, also when it is filled.
  - A damaged template opens in Add Drink with the defaults of its type, by the rule of the template form.
  - The template form has its own example for notes and asks before closing in the words of Edit Drink. A template row in Drink List has a hint. Comments and counts corrected.

### Owner decisions, 2026-12-31
- **D57-D:** the footer reads "Hidden types and templates can still appear in Recent and in search results." Recent itself does not change.
- **D57-E:** a system alert when the template of the switch could not be saved; after OK the form closes as after a normal save.
- **Tests:** unit tests plus scoped UI tests, one class at a time, no full suite (chosen on 2026-12-30).

### Rulings of the main session
- The icon stays part of what makes a prefilled form its own: without it the drink could be logged with the icon of another form. The same drink opened with another icon therefore starts a fresh form.
- The summary after a restore still says "Added 0" when only templates came back. This is older than the plan, and the design keeps the present rules. For the owner.

### Sources
- Xcode documentation, 2026-12-31 (no availability shown; all compile for iOS 27.0): SwiftUI `alert(_:isPresented:actions:message:)`, `accessibilityLabel(_:)`, `accessibilityHint(_:)`. HIG, Alerts.

### Known limits
- A damaged past drink from Recent or the search still opens, and is logged, with its stored values, as before this plan.
- XCUITest cannot read hints, so no test proves the hint of the template row. The guard against a second save has no test with a double tap.

### Verification
- After the merge all of `drinkpulseTests`: 2368 Swift Testing and 8 XCTest tests pass, no compiler warnings in Debug and Release. No Swift file over 300 lines.
- UI on the code of the fix wave: 98 tests in 13 classes, one class at a time, among them the audits of the templates, Add Drink and Edit Drink.
