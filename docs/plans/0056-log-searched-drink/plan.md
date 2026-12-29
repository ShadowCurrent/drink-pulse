# 0056 — Log a Drink Under a Searched Name Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development to implement this plan task-by-task (decided by the owner: Opus, effort high, one implementer at a time, a fresh reviewer after each task). Steps use checkbox (`- [ ]`) syntax for tracking.

**Status**: in-progress
**Size**: medium
**Created**: 2026-12-29
**Frozen**: 2026-12-29

**Goal:** A search on Add Drink step 1 that does not find the drink lets the user log it under that phrase without typing it again.

**Architecture:** Pure rules first (whole-name match, what the search offers, order of history rows). Then an enum says where a form starts from, and the draft uses it. Then the views: one results view with one query, a type section, a pushed type screen.

**Tech Stack:** Swift 6, SwiftUI, SwiftData, Swift Testing (unit), XCTest (UI). iOS 27.0.

**Spec:** [design.md](design.md), approved 2026-12-29. Read it with this plan.

## Scope

**In:** everything in the design. **Out:** `DrinkTemplate` or saved presets, schema changes, calculation changes, new UIKit, Edit Drink's type list.

## Global Constraints

- `AGENTS.md` wins over this plan and over every skill. Read it first.
- Apple documentation (Xcode MCP `DocumentationSearch`) before using or changing an Apple API. Record source, availability and reason in `execution.md`.
- Xcode MCP for builds and tests. Call `XcodeListWorkspaces`, pass the `workspaceIdentifier` of the entry ending with `drinkpulse.xcodeproj`, never write it into a file. If Xcode is closed, stop and report BLOCKED. CLI only for a named capability MCP lacks.
- Only the **iPhone 18 Pro simulator**, never a physical iPhone. Check the active run destination before every test run.
- Never run `RunAllTests` or an unscoped `xcodebuild test`. Run named classes, at most **one UI test class per run**.
- SwiftUI only. Reuse the existing rows, backgrounds and header style; no new colours, fonts or component styles.
- User-facing strings use `String(localized:)` with keys in `drinkpulse/Localizable.xcstrings` (manual, English only), curly quotes: `Log “%@” as`, `Add “%@”…`, `Drink Type`.
- Never log the phrase or a drink name. No force-unwraps or `try!` in production code. No file header comments. Swift files at most 300 lines, one concept per file. Every view has a preview.
- Zero build warnings. Unit tests use Swift Testing, UI tests XCTest. Never match system UI by its label.
- Docs, comments and commits in English. Commits are local, start with `[plan-0056]`, no AI attribution, no session link. Never push.
- `docs/plans/0056-log-searched-drink/execution.md` is append-only: each task adds a dated entry (done, discoveries, sources, deviations, verification).

## Review Focus

1. **The phrase has characters that mean something elsewhere** (`5% *Vol* %@`). It appears and is saved literally, not as a format or Markdown. Tests in Task 3.
2. **A very long phrase at AX5.** It wraps, nothing is cut off, and the first type can still be reached. Test in Task 4.
3. **Autocorrection changes the phrase while the user taps a result.** The search field does not autocorrect, like the name field. Task 3.
4. **More than 10 rows match and the exact one is the oldest.** It is on top and the Add row is hidden. Tests in Task 1.
5. **A corrected name, then a detour to another phrase, then the first phrase again.** The correction made for the first phrase comes back; it never appears under the other phrase. Test in Task 2.

---

### Task 1: Rules for exact match, offer and row order

**Files:**
- Modify: `drinkpulse/Domain/SearchTextMatcher.swift`, `drinkpulse/Features/AddDrink/HistoryDrinkMatches.swift`
- Create: `drinkpulse/Features/AddDrink/AddDrinkSearchOffer.swift`
- Test: `drinkpulseTests/Domain/SearchTextMatcherTests.swift`, `drinkpulseTests/Features/AddDrink/HistoryDrinkMatchesTests.swift`, create `drinkpulseTests/Features/AddDrink/AddDrinkSearchOfferTests.swift`

**Interfaces — produces:**

```swift
extension SearchTextMatcher {  // in the enum itself
    /// Whether `text` as a whole is `query` by the rules of `range(of:in:)`. Used as given: callers trim both.
    static func isWholeMatch(_ text: String, query: String) -> Bool
}

/// What an Add Drink search offers besides its results.
enum AddDrinkSearchOffer: Equatable {
    case nothing
    case addRow(name: String)
    case typeChoice(name: String)
    /// `matchingNames`: every type name and every past drink's name that matches `query`, not only the listed rows.
    static func make(query: String, matchingNames: [String]) -> AddDrinkSearchOffer
}

enum HistoryDrinkMatches {
    static func make(from events: [ConsumptionEvent], query: String = "", limit: Int = 10) -> [RecentDrink]
}
```

- `isWholeMatch`: true when the strings compare as `.orderedSame` with `[.caseInsensitive, .diacriticInsensitive]` and `locale: .current`, or when both, folded by the existing `fold(_: String)`, do. False for an empty text or query. Do not test "range covers the text": `range` may end inside a folded character, so “Weis” would cover “Weiß”.
- `AddDrinkSearchOffer.make`: trims the query and the names (`.whitespacesAndNewlines`). Blank query → `.nothing`; no names → `.typeChoice`; any whole match → `.nothing`; otherwise `.addRow`. The name in the case is the trimmed query, in the user's spelling.
- `HistoryDrinkMatches`: with a non-blank query, groups whose trimmed name is a whole match come first; inside both parts the order stays newest first; then the limit applies. Match each distinct name once.

- [ ] **Step 1: Write the failing tests**

```swift
// SearchTextMatcherTests
@Test(arguments: [
    ("Żywiec", "zywiec"), ("Zywiec", "ŻYWIEC"), ("Köstritzer", "koestritzer"), ("Köstritzer", "kostritzer"),
    ("Koestritzer", "köstritzer"), ("Weißbier", "weissbier"), ("Łomża", "lomza"), ("Ko\u{308}stritzer", "koestritzer"),
])
func isWholeMatch_isTrue_forTheSameName(text: String, query: String)      // also expect matches(text, query:) == true

@Test(arguments: [
    ("Żywiec Porter", "Żywiec"), ("Żywiec", "Żywiec Porter"), ("Weiß", "Weis"), ("Löwenbräu", "loewenbra"),
    ("Tyskie", ""), ("", "tys"), ("", ""),
])
func isWholeMatch_isFalse_forAPartOrNothing(text: String, query: String)

// AddDrinkSearchOfferTests
test_blankQuery_offersNothing            // "", "  \n" with [] and with ["Beer"] → .nothing
test_noMatch_offersTheTypeChoice         // " Żywiec " , [] → .typeChoice(name: "Żywiec")
test_partialMatch_offersTheAddRow        // "Żywiec", ["Żywiec Porter"] → .addRow(name: "Żywiec")
test_exactPastDrink_offersNothing        // "zywiec", ["Żywiec Porter", " Żywiec "] → .nothing
test_exactTypeName_offersNothing         // "beer", ["Beer"] → .nothing
test_partOfATypeName_offersTheAddRow     // "cognac", ["Brandy & Cognac"] → .addRow(name: "cognac")

// HistoryDrinkMatchesTests
test_make_exactNames_comeFirst_eachPartNewestFirst
    // "Tyskie Klasyczne" day 1, "Tyskie" 0.051 day 2, "Tyskie Gronie" day 3, "tyskie" 0.05 day 4; query "tyskie"
    // → names ["Tyskie", "tyskie", "Tyskie Klasyczne", "Tyskie Gronie"]
test_make_anExactNamePastTheLimit_isListedFirst
    // "Tyskie 1"… "Tyskie 12" on days 1…12, "Tyskie" on day 13; query "tyskie" → 10 rows, first "Tyskie", then "Tyskie 1"… "Tyskie 9"
test_make_withoutAnExactName_staysNewestFirst   // query "tys"
```

- [ ] **Step 2: Run** `SearchTextMatcherTests`, `AddDrinkSearchOfferTests`, `HistoryDrinkMatchesTests`. Expected: the new tests fail (build error or, with a stub, wrong values).
- [ ] **Step 3: Implement** the three signatures.
- [ ] **Step 4: Run** the same classes plus `CustomNameSuggestionFilterTests`, `AttributedStringSearchMatchTests`. Expected: all pass, `Domain/SearchTextMatcher.swift` 100 % covered.
- [ ] **Step 5: Create `execution.md`** (header as in plan 0055) with the entry for Task 1, and commit `[plan-0056] add the rules for a searched drink name`.

---

### Task 2: Where a form starts from, and the draft

**Files:**
- Create: `drinkpulse/Features/AddDrink/DrinkFormSource.swift`, `drinkpulse/Features/AddDrink/DrinkFormValues+Start.swift`
- Modify: `AddDrinkDraft.swift`, `DrinkDetailInputView.swift`, `DrinkTypeListView.swift` (call sites only), all in `drinkpulse/Features/AddDrink/`
- Test: `AddDrinkDraftTests.swift`, `AddDrinkDraftLowAlcoholTests.swift`, create `AddDrinkDraftSearchedNameTests.swift` and `DrinkFormStartTests.swift`, all in `drinkpulseTests/Features/AddDrink/`

**Interfaces — produces:**

```swift
/// What step 2 starts from.
enum DrinkFormSource: Equatable {
    case type
    case searchedName(String)       // the trimmed phrase; volume and strength are the type's defaults
    case pastDrink(DrinkPrefill)
    var prefill: DrinkPrefill?      // only for .pastDrink
    var startingName: String        // "", the phrase, or the past drink's name
}

extension DrinkFormValues {
    static func start(preset: DrinkTypePreset, source: DrinkFormSource, unitSystem: UnitSystem,
                      abvStepPermille: Int, profileCurrency: String, now: Date) -> DrinkFormValues
}

// AddDrinkDraft
func open(_ start: DrinkFormValues, source: DrinkFormSource) -> DrinkFormValues   // replaces open(_:prefill:)

// DrinkDetailInputView
init(preset: DrinkTypePreset, source: DrinkFormSource = .type, dismissSheet: DismissAction)   // replaces prefill:
```

- `start` takes over the values `openForm()` builds today. The view passes its settings and `.now`. The first render also shows the name (`source.startingName`).
- Two sources are the same visit when category and source are equal.
- The draft remembers for a name pick the phrase of the form it was typed on (`nil` for a type or past-drink form):
  - `.type`: shows any name pick, as today.
  - `.searchedName(phrase)`: shows a name pick only if it was typed for this phrase and is not blank; otherwise the phrase. Volume, strength and the remembered strength follow as on a type.
  - `.pastDrink`: as today.
- To make Review Focus 5 work, keep the newest name pick for `.type` and one correction per phrase. A correction put back to the phrase is no pick.
- `hasChanges` keeps its rule: the phrase is part of the baseline, so an untouched form has no changes, and any non-blank name pick the form does not show still counts. The doc comment of the class describes the new source.
- `DrinkTypeListView` maps `.preset` to `.type` and `.recent` to `.pastDrink`. No visible change in this task.

- [ ] **Step 1: Write the failing tests.** Extend the test helper `visit` with `phrase: String? = nil`; existing tests keep their meaning.

```swift
// AddDrinkDraftSearchedNameTests (beer/wine defaults from DrinkTypePreset)
test_untouchedForm_showsThePhraseAndTypeDefaults_andHasNoChanges
test_sameTypeAndPhrase_bringsBackTheForm                    // name "Żywiec 0.0", 330 ml, notes
test_anotherPhrase_winsOverTheOldPhraseAndTheOldCorrection   // also on the same type
test_aPhrase_winsOverANameTypedBefore_whichStillAsks         // "Hazy" on Beer, then phrase: shows phrase, hasChanges true, Beer shows "Hazy"
test_aCorrectedName_followsToAnotherType_withTheSamePhrase
test_aCorrectedName_followsToAPlainType                      // from the normal list
test_aClearedName_comesBackAsThePhrase_onAnotherType         // and hasChanges is false there
test_aCorrectionPutBack_isNoPick                             // hasChanges false, Wine shows the phrase
test_detourToAnotherPhrase_keepsEachCorrectionWithItsPhrase  // Review Focus 5
test_anUntouchedPhrase_doesNotFollowToAPlainTypeOrAPastDrink
test_volumeStrengthAndOtherPicks_followToAPhrase             // 330 ml, 6.5 %, count, date, notes, price, currency
test_aVolumeChangedOnAPhrase_followsToAnotherPhrase_andAsks

// DrinkFormStartTests
test_type_and_searchedName_takeTheTypesDefaults(unitSystem: all cases, step: [5, 1])
    // volume == preset.defaultVolumeMl(for:), abv == DrinkServingOptions.strength(preset.defaultABV, for:, stepPermille:)
test_searchedName_isTheName          // category, count 1, empty notes and price, currency nil
test_pastDrink_keepsItsExactValues   // 345 ml, 0.0537, "House Red", in every unit system and step
```

- [ ] **Step 2: Run** the two new classes. Expected: they fail.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** both plus `AddDrinkDraftTests`, `AddDrinkDraftLowAlcoholTests`, `DrinkFormValuesTests`, `DrinkServingOptionsTests`; then `UnsavedChangesUITests` alone. Expected: all pass.
- [ ] **Step 5:** Entry in `execution.md`; commit `[plan-0056] let step 2 start from a searched name`.

---

### Task 3: The search offers the phrase

**Files:**
- Create in `drinkpulse/Features/AddDrink/`: `AddDrinkText.swift`, `DrinkTypeChoiceView.swift`, `Components/LogAsTypeSection.swift`, `Components/AddSearchedNameRow.swift`
- Rename: `Components/HistoryMatchesSection.swift` → `Components/AddDrinkSearchResults.swift` (removes `HistoryNoMatchOverlay` and `HistoryMatchesSection`)
- Modify: `DrinkTypeListView.swift`, `AddDrinkRoute.swift`, `drinkpulse/Localizable.xcstrings`
- Test: create `drinkpulseTests/Features/AddDrink/AddDrinkTextTests.swift`, `drinkpulseUITests/Features/AddDrink/AddDrinkSearchedNameUITests.swift`; modify `AddDrinkTypeListUITests.swift`

**Interfaces:**
- Consumes: Task 1 `AddDrinkSearchOffer.make`, `HistoryDrinkMatches.make(from:query:limit:)`; Task 2 `DrinkFormSource`, `DrinkDetailInputView(preset:source:dismissSheet:)`.
- Produces:

```swift
enum AddDrinkRoute: Hashable {
    case preset(DrinkCategory)
    case recent(RecentDrink)
    case searchedName(DrinkCategory, name: String)   // step 2
    case typeChoice(name: String)                    // the "Drink Type" screen
}
enum AddDrinkText {                                  // keys: addDrink.logAs %@, addDrink.addNamed %@, addDrink.typeChoice.title
    static func logAs(_ name: String) -> String      // Log “<name>” as
    static func addNamed(_ name: String) -> String   // Add “<name>”…
    static var typeChoiceTitle: String               // Drink Type
}
struct LogAsTypeSection: View { let name: String }
struct AddSearchedNameRow: View { let name: String }
struct DrinkTypeChoiceView: View { let name: String }
struct AddDrinkSearchResults: View { init(query: String, unitSystem: UnitSystem) }
```

- `AddDrinkSearchResults` is the content of the list while searching: history rows, `DrinkTypeSections(query:)` with the existing type rows, then what the offer says. One `@Query` (the predicate of `HistorySearchFilter(text:scope: .named)`) feeds rows and offer; the offer gets the names of all filtered events plus the names of the matching presets.
- `LogAsTypeSection`: one `Section` with one `ForEach` over `DrinkTypeGroup.allCases.flatMap(\.presets)`; rows are `NavigationLink(value: .searchedName(...))` with `DrinkTypeLabel`, id `addDrink.type.<category>`; header `AddDrinkText.logAs` in `dpSecondaryText`, id `addDrink.section.logAs`.
- `AddSearchedNameRow`: its own `Section` without a header, `NavigationLink(value: .typeChoice(name:))`, id `addDrink.addNamed`. `Label` with SF Symbol `plus` and primary ink; text only at accessibility sizes, like `DrinkTypeLabel`.
- `DrinkTypeChoiceView`: `List` with `LogAsTypeSection`, `brandRowBackground()`, `brandListBackground()`, inline title, `blocksSwipeToClose` with the draft from the environment. No own toolbar.
- `Text` gets a `String`, never a `LocalizedStringKey` built from the phrase, so Markdown stays literal. No line limit on the header and the row.
- `DrinkTypeListView`: the overlay and `hasNoMatch` go away; `navigationDestination` stays outside the `List`; `.autocorrectionDisabled()` applies to the search field (check in the documentation and on the simulator that it reaches `searchable`; if it does not, report it, no UIKit workaround).
- Previews: no match, partial match, dark, AX5 with a long phrase, type screen.

- [ ] **Step 1: Write the failing tests.** The UI tests use dataset `historysearch` (has "Żywiec", "Tyskie", "Tyskie Klasyczne").

```swift
// AddDrinkTextTests
test_texts_showThePhraseLiterally   // "5% *Vol* %@" → Log “5% *Vol* %@” as / Add “5% *Vol* %@”…

// AddDrinkSearchedNameUITests
test_noMatch_logsTheDrinkUnderThePhrase_andTheNextSearchFindsIt
    // search "Zubr 5% *Vol*": header visible, no addDrink.searchEmpty, tap Beer, Custom Name == phrase,
    // wheels == the ones of a plain Beer (500 ml, 5.0%), save; History shows a row with the phrase;
    // Add Drink, search "zubr": an addDrink.historyRow with the phrase
test_partialMatch_addRow_opensTheTypeChoice_andSaves
    // search "Tysk": history rows and addDrink.addNamed; tap; bar "Drink Type", header; tap Wine; bar "Wine", name "Tysk"; save; History shows it
test_exactMatch_hidesTheAddRow        // "tyskie" and, after clearing, "beer": rows exist, no addDrink.addNamed, no section.logAs
test_blankSearch_leavesTheListAsItIs  // "  ": Recent and section.beerCider visible, neither offer
test_newPhraseAfterGoingBack_wins     // "zubr" → Beer → back → clear, "lech" → Beer: name "lech"
test_correctedName_followsToAnotherType_withTheSamePhrase
test_closingAfterAnUntouchedPhrase_doesNotAsk   // Beer → back → cancel: sheet gone, no Discard Changes
```

  In `AddDrinkTypeListUITests`: `test_search_noMatch_showsSearchEmptyState` becomes `test_search_noMatch_offersAllTypes` (header and `addDrink.type.beer` exist, all 16 rows reachable by scrolling); the two negative assertions check `addDrink.section.logAs` instead of `addDrink.searchEmpty`.

- [ ] **Step 2: Run** `AddDrinkTextTests`, then `AddDrinkSearchedNameUITests`. Expected: they fail because the offer does not exist.
- [ ] **Step 3: Implement.** Remove code and strings that nothing uses any more.
- [ ] **Step 4: Run** the unit classes of `drinkpulseTests/Features/AddDrink/`; then, one run each, `AddDrinkSearchedNameUITests`, `AddDrinkTypeListUITests`, `AddDrinkFlowUITests`, `UnsavedChangesUITests`. Expected: all pass, and the log shows that the new tests ran.
- [ ] **Step 5: Look at it.** Render the previews (light, dark, AX5) and compare them with the normal list: same rows, headers and margins.
- [ ] **Step 6:** Entry in `execution.md`; commit `[plan-0056] offer to log a drink under the searched name`.

---

### Task 4: Accessibility and living docs

**Files:**
- Create: `drinkpulseUITests/Features/AddDrink/AddDrinkSearchedNameAuditUITests.swift`
- Modify: views of Task 3 if an audit finds something; `docs/architecture.md`, `.claude/context/current-focus.md`, `docs/DEVLOG.md` (new entry at the end), `README.md` and `docs/domain.md` only if they contradict the change

**Interfaces — consumes:** ids from Task 3 (`addDrink.section.logAs`, `addDrink.addNamed`, `addDrink.type.<category>`), `AuditLaunch`, `AuditSearchField.exemption`, `assertNoAuditIssues`, `assertNoAuditIssuesWhileScrolling`.

- [ ] **Step 1: Write the audit tests**, in the style of `AddDrinkAccessibilityAuditUITests`, all audit types, light and dark at the default size and light at AX5. Long phrase: `Browar Zamkowy Racibórz Wielozbożowe Niefiltrowane 2026`.

```swift
test_noMatch_standard / _dark / _ax5_hasNoAuditIssues          // type section
test_partialMatch_standard / _dark / _ax5_hasNoAuditIssues     // Add row, search "Tysk", dataset historysearch, scrolled into view
test_typeChoice_standard / _dark / _ax5_hasNoAuditIssues       // pushed screen
test_longPhrase_ax5_wraps_andTheFirstTypeIsReachable           // header label contains the whole phrase, header inside the window, Beer hittable after scrolling, step 2 opens with the whole phrase
test_addRow_isAButtonWithThePhraseAsItsLabel                    // label == Add “Tysk”…
```

  No new audit exemptions. If only an exemption would help, report BLOCKED with the finding.

- [ ] **Step 2: Run** the class; fix real findings in the views until it passes. Then `AddDrinkAccessibilityAuditUITests` and `AddDrinkDynamicTypeUITests`, one run each.
- [ ] **Step 3: Check** coverage of the new and changed files (`GetCodeCoverage`), the 300-line limit (command in `AGENTS.md`) and a clean build without warnings.
- [ ] **Step 4: Docs.** `architecture.md`: the Add Drink and draft paragraphs describe the offer, the exact-match rule, exact rows first, the routes and the form source. `current-focus.md`: what is finished and next. DEVLOG entry with sources, decisions, rejected alternatives, open points.
- [ ] **Step 5:** Entry in `execution.md`; commit `[plan-0056] audit the searched drink name and update the docs`.

---

## After the tasks (controller)

Whole-diff review by a fresh reviewer, one fix wave, verification, `retrospective.md`, plan status `completed` here and in `INDEX.md`, proposal for the full suite to the owner.
