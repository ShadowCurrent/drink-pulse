# 0056 — Execution Log

Append-only. Never edit or delete previous entries.

---

## 2026-12-29 — Task 1: rules for exact match, offer and row order

### Done
- `SearchTextMatcher.isWholeMatch(_:query:)`: the whole name is the query, ignoring case and diacritics, either as written or with both folded to
  ASCII. "Weis" is not "Weiß".
- `AddDrinkSearchOffer.make(query:matchingNames:)`: nothing, the Add row or the type choice, with the trimmed phrase in the user's spelling.
- `HistoryDrinkMatches.make` takes the query and lists exact names first, then the others, each part newest first, before the limit of 10 applies.
- No screen uses the new rules yet: `HistoryMatchesSection` does not pass a query, so the app behaves as before.
- Red on skeletons without behaviour: 20 of 70 results failed, all on values. The "part or nothing" cases passed on a skeleton that returns `false`,
  so they were also run against a plain "contains" version: "Żywiec Porter", "Weiß" / "Weis" and "Löwenbräu" / "loewenbra" failed there.

### Sources
- Foundation `compare(_:options:range:locale:)` (Xcode documentation: pass the current locale for text shown to the user; `.orderedSame` means
  equivalent in lexical value; the locale affects equality) with `caseInsensitive` and `diacriticInsensitive` ("ö" is equal to "o"). These are the
  options and the locale that the folded pass of `range(of:in:)` already uses. `localizedStandardCompare(_:)` was rejected: it sorts like the
  Finder and takes no options.
- `trimmingCharacters(in:)` with `whitespacesAndNewlines`, as in the other name rules.
- Availability: the documentation search shows no version for them; they build for the app's minimum, iOS 27.0, without an availability or
  deprecation warning.

### Deviations from plan
- One test added beyond the plan: whitespace around the query and the name is ignored in the row order.

### Verification
- iPhone 18 Pro simulator, iOS 27.3: 100 passed, 0 failed (`SearchTextMatcherTests`, `AddDrinkSearchOfferTests`, `HistoryDrinkMatchesTests`,
  `CustomNameSuggestionFilterTests`, `AttributedStringSearchMatchTests`); 0 build warnings.
- Line coverage: `SearchTextMatcher` and `AddDrinkSearchOffer` 100 %, `HistoryDrinkMatches` 98.1 % (the missing line is an older fallback that
  cannot be reached).

---

## 2026-12-29 — Task 2: where a form starts from, and the draft

### Done
- `DrinkFormSource`: a type, a type for a searched name, or a past drink. It replaces the optional `prefill` of `DrinkDetailInputView` and of
  `AddDrinkDraft.open`. `DrinkFormValues.start` builds the starting values that `openForm()` built before.
- `AddDrinkDraft` keeps its name picks in a list, newest last: at most one per searched phrase and one for all forms without a phrase. A type shows
  the newest, a searched name only the one typed for its phrase, a past drink none.
- No screen opens a form for a searched name yet: `DrinkTypeListView` passes `.type` and `.pastDrink`, so the app behaves as before.

### Decisions
- A list instead of two fields (newest pick, corrections per phrase). When a correction is put back or cleared on the phrase's form, the name typed
  before the search is still there for a type. With one field for the newest pick it would be lost without a question.
- A correction cleared on a plain type stays away from the next types, but its phrase keeps it, so closing still asks.
- A name cleared on a phrase's form is no pick at all. The same type with the same phrase still shows the empty name, because that form comes back
  from the visit and not from the picks.

### Sources
- No Apple API change: only the standard library, and `State(initialValue:)` as before.

### Deviations from plan
- Tests added beyond the plan: a correction put back, or a name cleared, leaves the name typed before; a correction cleared or replaced on a plain
  type; a cleared correction is forgotten; the remembered strength follows to a searched name; a past drink's name put back on the next visit; a type
  and an unnamed past drink start without a name.

### Verification
- Red on skeletons: with a searched name treated as a plain type and empty starting values, 24 of 42 results failed; with it treated as a past drink,
  9 of 27 failed, among them the tests for following fields that had passed on the first skeleton. All failures were on values.
- Five draft tests passed on both skeletons. Each of them failed when its rule was broken in the finished code: an untouched or restored phrase
  counted as a pick, the same form not recognised, or a type ignoring corrections. The two tests for a start without a name and the one for a past
  drink's name put back describe behaviour that did not change; they were only seen passing.
- iPhone 18 Pro simulator, iOS 27.3: 139 passed, 0 failed (`AddDrinkDraftSearchedNameTests`, `DrinkFormStartTests`, `AddDrinkDraftTests`,
  `AddDrinkDraftLowAlcoholTests`, `DrinkFormValuesTests`, `DrinkServingOptionsTests`); `UnsavedChangesUITests` alone: 5 passed; 0 build warnings.
- Line coverage: `AddDrinkDraft`, `DrinkFormSource` and `DrinkFormValues+Start` 100 %.

---

## 2026-12-29 — Task 3: the search offers the phrase

### Done
- `AddDrinkSearchResults` is the list while searching: history rows, matching types, then the offer. One `@Query` feeds the rows and the offer. It
  replaces `HistoryMatchesSection` and `HistoryNoMatchOverlay`; the "No Results" overlay is gone.
- No match: `LogAsTypeSection` lists all 16 types under `Log “…” as`. Partial match: `AddSearchedNameRow` opens `DrinkTypeChoiceView` ("Drink Type")
  with the same section. New routes: `.searchedName` and `.typeChoice`.
- Autocorrection is off in the search field, because its text can become a drink's name.
- The previews of `DrinkTypeListView` moved to `DrinkTypeListView+Previews.swift`, with new ones for no match, partial match, dark and AX5.

### Decisions
- `.autocorrectionDisabled()` sits after `searchable` and before `navigationDestination`, so that it does not reach step 2. Read with the debugger on
  the simulator: the focused search field has `autocorrectionType` 1 (no), the Notes field on step 2 has 0 (default).
- `DrinkTypeChoiceView` has `blocksSwipeToClose` as planned, but the swipe test also passes without it: the modifier on the list below still counts.
  Step 2 has it in the same way.

### Found
- While the search is active, also after coming back from step 2, the system shows its own close button instead of the sheet's. The first tap ends
  the search, the second closes the sheet. This is `searchable` behaviour and is not new. `test_closingAfterAnUntouchedPhrase_doesNotAsk` taps both.

### Sources
- Xcode documentation. It shows no version numbers for these APIs; they build for iOS 27.0 without availability or deprecation warnings.
- `navigationDestination(for:destination:)`: not inside a lazy container such as `List`, so it stays outside. `NavigationLink(value:label:)` and
  "Understanding the navigation stack": one destination per value type also serves links on a pushed screen, so the type choice needs none of its own.
- `Section(content:header:)` and `Label`, as in the existing rows.
- `Text(_:tableName:bundle:comment:)`: a string variable is shown without localization, so Markdown in the phrase stays literal.
- `autocorrectionDisabled(_:)`: meant for proper names. The page does not mention `searchable`, hence the check on the simulator.
- "Filtering and sorting persistent data", "Update a query dynamically": the query is rebuilt in the view's initializer, as before.

### Deviations from plan
- One UI test added: a swipe down on the type screen is blocked only with changes. Its swipe helper moved to `UnsavedChangesQueries.swift`, and the
  search helper to `AddDrinkSheetQueries.swift`.
- `test_search_spelledOutUmlaut_listsPastDrink_withoutEmptyState` is now `…_withoutTheTypeChoice`, because the empty state is gone.
- The debugger was attached with `lldb` from the command line: Xcode MCP cannot attach to an app started with launch arguments.

### Verification
- Red: `AddDrinkTextTests` failed on empty texts; 5 of 7 tests in `AddDrinkSearchedNameUITests` and `test_search_noMatch_offersAllTypes` failed
  because the offer did not exist. The exact match and blank search tests describe an absence and passed. They failed when the finished code offered
  the row for every search.
- iPhone 18 Pro simulator, iOS 27.3: 239 unit tests of `Features/AddDrink` passed. One run each: `AddDrinkSearchedNameUITests` 8,
  `AddDrinkTypeListUITests` 10, `AddDrinkFlowUITests` 9, `UnsavedChangesUITests` 5, all passed. 0 build warnings.
- Previews in light, dark and AX5: same rows, headers and margins as the normal list; long phrases wrap in the header and the row.
- Not run: the accessibility audits.

---

## 2026-12-29 — Task 4: accessibility audits and living docs

### Done
- `AddDrinkSearchedNameAuditUITests`: the type section, the Add row and the type screen with all audit types, light and dark at the default size and
  light at AX5; a long phrase at AX5 (the header wraps, Beer is reachable, step 2 has the whole phrase); the Add row is a button read as its text.
- The views needed no change and there is no new exemption.
- Docs: `architecture.md`, `current-focus.md`, `README.md`, the codebase maps `CONCERNS.md` and `TESTING.md`, and a DEVLOG entry.

### Found
- The audit is blind during the search. On views broken on purpose (header at 35 % opacity and one line, Add row at 30 % opacity) the audits of the
  pushed type screen failed, but all six audits of step 1 passed, although the screenshots showed the pale text. Closing the keyboard, coming back from a
  pushed screen and returning from the background changed nothing. With the phrase in the field but no active search, all six failed as they should.
  The cause was not looked into further.
- At AX5 with three results the list has to be scrolled to the Add row. The audit then reports `contrast` without an element, three times, also on
  the finished views. The recording shows row text under the system's glass navigation bar and search field at that moment. With one result nothing is
  scrolled and the audit passes.
- The Release build fails since `b6bae987` (2026-12-23): `DashboardView+Previews.swift` uses preview samples that exist only in Debug. Not part of this
  plan and not fixed. The compiler reports no other file.

### Sources
- `performAccessibilityAudit(for:_:)` and "Performing accessibility audits for your app" (Xcode documentation): the audit covers the current screen, as in
  Accessibility Inspector. Neither page mentions search. No version is shown; it was in use here before. `searchable(text:placement:prompt:)` and
  "Managing search interface activation": the text is the caller's binding, so it can have a value before a search is active.

### Deviations from plan
- New launch argument `-dp_uitest_add_drink_search` (`UITestSeed+AddDrinkSearch.swift`, Debug only, needs `-dp_uitest`), read in `AddDrinkView`. The six audits
  of step 1 use it, because audits during the real search prove nothing. The other tests type into the real field.
- The AX5 audit of the Add row searches for "Guinnes" (one result) instead of "Tysk" (three), so that nothing is scrolled.

### Verification
- iPhone 18 Pro simulator, iOS 27.3, one run each: `AddDrinkSearchedNameAuditUITests` 11, `AddDrinkAccessibilityAuditUITests` 6,
  `AddDrinkDynamicTypeUITests` 2, `AddDrinkSearchedNameUITests` 8, and 175 unit test results in nine classes, all passed.
- Every new test was seen failing: ten on the broken views above, the label test with another label on the row.
- Line coverage: `SearchTextMatcher`, `AddDrinkSearchOffer`, `AddDrinkDraft`, `DrinkFormSource` and `DrinkFormValues+Start` 100 %, `HistoryDrinkMatches`
  98.1 % (the fallback that cannot be reached); the views of Task 3 96 to 100 %.
- Clean Debug build of the app and the tests with `xcodebuild`, because Xcode MCP has no clean build: no compiler warnings, only the
  `appintentsmetadataprocessor` notice of Xcode. No Swift file has more than 300 lines.

---

## 2026-12-29 — Fixes after the final review

### Done
- `AddDrinkSearchOffer.make` compares each distinct name once and stops at the first exact one. Before, it compared the name of every matching event on
  each keystroke; the review measured 17 to 25 ms for 3000 events in Debug, against 0.2 to 0.6 ms over distinct names. Same results, so no new test. The
  change was not measured again.
- `HistoryDrinkMatches.make` has no default for `query` any more: a caller that forgot it would silently lose "exact names first". The older tests pass
  an empty query.
- Two UI test assertions that could never fail are gone: the absence of `addDrink.searchEmpty`, an identifier that no view sets, and the element type
  of the Add row, which is already looked up among the buttons.
- Docs: `README.md` says that an exact type name also hides the offer, `architecture.md` that the names of types and of past drinks both count, and
  `CONCERNS.md` has the current lines of `AddDrinkSearchResults.swift`.

### Deviations from plan
- None.

### Verification
- iPhone 18 Pro simulator, iOS 27.3: 138 unit test results in seven classes passed. One run each: `AddDrinkSearchedNameUITests` 8,
  `AddDrinkTypeListUITests` 10, `AddDrinkSearchedNameAuditUITests` 11, all passed.
- Incremental build of the app and the tests with Xcode MCP, which compiled the changed files: the build log has no warning entries, only the
  `appintentsmetadataprocessor` notice of Xcode in the raw text.

---

## 2026-12-29 — Plan completed

### Done
- The review of the fixes confirmed all seven and found nothing new. `retrospective.md` is written.

### Verification
- Last run on `216fe59d`, iPhone 18 Pro simulator, iOS 27.3: 289 unit test results in 16 classes and `AddDrinkSearchedNameUITests` (8) passed, no
  warnings in the build log.
- Full suite: not run, proposed to the owner; the choice is not made yet.

---

## 2026-12-29 — Test decision and follow-up fixes

- The owner chose all unit tests plus the UI classes of the changed area instead of the full suite. 2128 unit test results,
  `UnsavedChangesUITests` (8), `LowAlcoholUITests` (3) and `AddDrinkSearchedNameUITests` (8) passed.
- The open points of the retrospective are fixed outside this plan: the Release build, and values picked on a type that were lost after an edit
  on a past drink. Details in `docs/DEVLOG.md`.
