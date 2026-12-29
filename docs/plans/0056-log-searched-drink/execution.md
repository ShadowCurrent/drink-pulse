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
