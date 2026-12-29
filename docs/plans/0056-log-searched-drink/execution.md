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
