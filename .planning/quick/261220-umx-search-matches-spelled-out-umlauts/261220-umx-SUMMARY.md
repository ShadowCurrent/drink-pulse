---
phase: quick-261220-umx
plan: 01
subsystem: search (add-drink, history, edit-drink suggestions)
tags: [search, foundation, icu-transform, swiftdata]
status: complete
requires: []
provides:
  - SearchTextMatcher (Domain): one match for every name search and its bold part
affects: [Domain, DesignSystem, Features/AddDrink, Features/History]
tech-stack:
  added: []
  patterns:
    - Text match in memory after a scope-only SwiftData fetch (a predicate cannot call the matcher)
key-files:
  created:
    - drinkpulse/Domain/SearchTextMatcher.swift
    - drinkpulseTests/Domain/SearchTextMatcherTests.swift
  modified:
    - drinkpulse/DesignSystem/AttributedString+SearchMatch.swift
    - drinkpulse/Domain/CustomNameSuggestionFilter.swift
    - drinkpulse/Features/AddDrink/DrinkTypeGroup+Presets.swift
    - drinkpulse/Features/AddDrink/Components/HistoryMatchesSection.swift
    - drinkpulse/Features/History/HistorySearchFilter.swift
    - drinkpulse/Features/History/HistorySearchResultsQueryView.swift
    - drinkpulse/UITestSeed+Fixtures.swift
    - drinkpulse/UITestSeed+HistorySearch.swift
---

# Quick 261220-umx: search matches spelled-out umlauts — Summary

**Done:** every name search (Add Drink types, "From your history", History List search, Edit Drink name suggestions) and the bold
part of a result use `SearchTextMatcher`. "koest" finds and bolds "Köst" in "Köstritzer", "weiss" finds "Weiß", "köst" finds
"Koestritzer", "lomza" finds "Łomża", "smor" finds "Smørrebrød". The name suggestions now also ignore diacritics (owner decision).

**How:** first `localizedStandardRange(of:)`; then text and query folded by the ICU `de-ASCII` transform
(`applyingTransform(_:reverse:)`), the text one character at a time with a UTF-16 map back to the original characters. A folded hit
must start at a character's start ("e" does not find "Köln") and may end inside one ("loewenbra" still finds "Löwenbräu"). ASCII
skips ICU; folded characters are cached (`Mutex`, cleared at 512 entries).

**History:** `HistorySearchFilter.predicate` now narrows by scope only (a text query fetches named events); `apply(to:)` matches the
text in memory, each distinct name once. `HistoryNoMatchOverlay` lost its `fetchLimit = 1` and uses `apply(to:)`.

**Sources (Xcode MCP DocumentationSearch):** NSString `localizedStandardRange(of:)` (case- and diacritic-insensitive, locale-aware);
NSString `applyingTransform(_:reverse:)` and NSMutableString `applyTransform(_:reverse:range:updatedRange:)` (any valid ICU transform
ID); `range(of:options:range:locale:)`; Synchronization `Mutex` / `withLock(_:)`. Availability: all within iOS 27.

**Performance (macOS, -O, per keystroke):** 1000 distinct ASCII names 1.2 ms, 1000 distinct non-ASCII names 11.6 ms (most of it the
first pass, which every name went through before too). Not measured on a device.

**Review:** one fresh superpowers reviewer: no Critical. Fixed: Add Drink UI test for the overlay and "From your history" path; the
overlay scan now dedupes names; the results view matches once per body. Added NFD, CRLF and ZWJ regression cases.

**Known limits:** Danish "aa" = "å" and Cyrillic/Greek transliteration are not covered; "½" folds to " 1/2". "kö" on "Koestritzer"
bolds "Ko" (first pass), "Koes" from the next letter.
