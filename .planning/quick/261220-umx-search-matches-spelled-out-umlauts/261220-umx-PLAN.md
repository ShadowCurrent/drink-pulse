---
phase: quick-261220-umx
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - drinkpulse/Domain/SearchTextMatcher.swift
  - drinkpulse/Domain/CustomNameSuggestionFilter.swift
  - drinkpulse/DesignSystem/AttributedString+SearchMatch.swift
  - drinkpulse/Features/AddDrink/DrinkTypeGroup+Presets.swift
  - drinkpulse/Features/AddDrink/Components/HistoryMatchesSection.swift
  - drinkpulse/Features/History/HistorySearchFilter.swift
  - drinkpulse/Features/History/HistorySearchResultsQueryView.swift
  - drinkpulse/UITestSeed+Fixtures.swift
  - drinkpulseTests/Domain/SearchTextMatcherTests.swift
  - drinkpulseTests/Domain/CustomNameSuggestionFilterTests.swift
  - drinkpulseTests/DesignSystem/AttributedStringSearchMatchTests.swift
  - drinkpulseTests/Features/History/HistorySearchFilterTests.swift
  - drinkpulseUITests/Features/History/HistorySearchUITests.swift
  - docs/architecture.md
  - README.md
autonomous: true
requirements: [QUICK-261220-umx]
must_haves:
  truths:
    - "A search for a spelled-out umlaut finds the name with the umlaut and the reverse: 'koest' finds 'Köstritzer', 'köst' finds 'Koestritzer'"
    - "Letters with no decomposition match their base letter: 'lomza' finds 'Łomża', 'smor' finds 'Smørrebrød'"
    - "The bold part of a row covers the matched characters in the name's own spelling"
    - "A search keeps matching while the user types halfway through a spelled-out umlaut ('loewenbra')"
    - "A letter alone does not match inside a spelled-out umlaut ('e' does not find 'Köln')"
    - "Add Drink types, 'From your history', History List search and the Edit Drink name suggestions use the same match"
---

# Search matches spelled-out umlauts

<objective>
One shared search match for every name search and its bold part. German umlauts typed as "oe", "ae", "ue" and "ss"
find the names that have them, and the reverse works too. Letters like ł, ø and æ match too. Requested by the owner on
2026-12-20; the custom-name suggestions are brought into line (owner decision the same day).
</objective>

<approach>
- `SearchTextMatcher` (`Domain/`): first `localizedStandardRange(of:)` (case- and diacritic-insensitive, locale-aware;
  Apple docs, NSString). Then text and query are folded by the ICU `de-ASCII` transform through
  `applyingTransform(_:reverse:)` (Apple docs: any valid ICU transform ID). The text is folded one character at a time,
  with a map from each UTF-16 unit back to its character, so the range returns in the original spelling.
- `HistorySearchFilter`: a SwiftData predicate cannot call the matcher, so the predicate narrows by scope (a text query
  fetches named events) and `apply(to:)` matches in memory, each distinct name once.
- Test-first (superpowers TDD), inline. At the end: one reviewer, then a scoped UI run and all unit tests.
</approach>
