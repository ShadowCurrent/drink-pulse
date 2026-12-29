# Log a drink under a searched name — design

**Status**: waiting for the owner's approval. The approaches (1A, 2A) and rules 1 to 4 were approved in chat on 2026-12-29.

## Why

A search on Add Drink step 1 that does not find the drink is a dead end today: the user has to clear it, pick a type and type the name again.
The phrase should become the name of the new drink. It is a normal `ConsumptionEvent` with `customName` = phrase, so the next search finds it.

## What the user sees

No type and no past drink matches:

    LOG “ŻYWIEC” AS
    🍺 Beer                >
    🍏 Cider               >
    … all 16 types, one section, in the order of the normal list

Something matches, but nothing is exactly the phrase:

    FROM YOUR HISTORY
    🍺 Żywiec Porter       >
       500 ml · 9.5%
    (matching types, if any)
    ＋ Add “Żywiec”…       >     opens a screen titled “Drink Type” with the section above

- An exact match shows neither. A blank search leaves the screen as it is today.
- Tapping a type opens step 2 with the name filled in and the type's normal volume and strength.
- New copy: `Log “%@” as`, `Add “%@”…`, `Drink Type`. Curly quotes, as in the History search.

## Rules

1. **Exact match.** The trimmed name equals the trimmed phrase as a whole by the `SearchTextMatcher` rules (case, diacritics, spelled-out umlauts).
   “zywiec” = “Żywiec”, “koestritzer” = “Köstritzer”, but “Weis” ≠ “Weiß”. All named events and all listed type names are checked.
   Accepted: “Bock” and “Böck” count as one name; the second one is typed by hand on step 2.
2. **Going back.**
   - The same type with the same phrase shows the form as it was left.
   - A new phrase wins over every older name.
   - With the same phrase, a corrected name follows to another type. A cleared name does not: the phrase comes back.
   - Changed volume, strength, count, date, notes and price follow as today.
   - An untouched phrase belongs to its search. It does not follow to a type picked from the normal list.
   - A name typed before the search is not shown on the phrase's form, but the draft keeps it, as it does for a past drink.
3. **Closing.** A form with only the searched name has no changes: the sheet closes without a question and a swipe down works. Any change asks,
   and so does a name from an earlier form that the current form does not show.
4. **Limit of 10 history rows.** Exact matches come first, newest first, then the others, newest first. Otherwise an exact match in place 11
   would hide the Add row without being visible itself.

## Approaches

**Opening the type choice.** Chosen: a pushed screen, with a new value of `AddDrinkRoute` and the existing `navigationDestination(for:)`. Back works
by itself and the section is shared with the no-match case. Cost: two steps back from the form to the search. Rejected: expanding in place
(the results jump, no clear way back) and a menu (16 items, poor at AX5).

**Passing only a name to the form.** Chosen: an enum for the source of the form (type, type with searched name, past drink), used by the form and
the draft. Rejected: a `searchedName` next to `prefill` (allows both at once) and optional fields in `DrinkPrefill` (a name alone would still
count as a past drink).

## Fit with the UI and SwiftUI

- SwiftUI only: `List`, `Section`, `NavigationLink(value:)`, `Label`. No new UIKit, colours or components with their own style.
- The rows reuse `DrinkTypeLabel`, `brandRowBackground()`, `brandListBackground()` and headers in `dpSecondaryText`. The Add row follows the same
  rules: primary ink, icon (`plus`) hidden at accessibility sizes. The type screen has an inline title and only Back, like step 2.
- `navigationDestination` stays outside the `List`, and one `ForEach` fills one `Section` (a `ForEach` over sections crashed the List, plan 0047).
- Long phrases wrap in the header and the row; nothing is cut off, also at AX5. VoiceOver reads the full phrase.
- Sources (Xcode documentation, iOS 27): `navigationDestination(for:destination:)`, “Understanding the navigation stack”, `Section`,
  `NSString.compare(_:options:range:locale:)`.

## Structure

- `SearchTextMatcher` (`Domain/`) gets a whole-name comparison. It is a text rule; the calculation module is not touched.
- A pure type in `Features/AddDrink/` decides between nothing, the Add row and the type section, from the phrase, the types and all named events.
- One results view with one `@Query` replaces `HistoryMatchesSection` and `HistoryNoMatchOverlay`, so rows and decision use the same events.
- `HistoryDrinkMatches` puts exact matches first. `AddDrinkDraft` remembers which phrase a name was typed for.
- `DrinkTypeSections` and Edit Drink's type list stay as they are.

## Tests

- Unit: exact match (trim, case, diacritics, umlauts, “Weiß”), the decision, order and limit, draft rules 2 and 3, step 2 defaults per unit system
  and strength step.
- UI (XCTest): no match → type → name filled in → save → in History → found by the next search; partial match → Add row → type → form; exact match
  hides the row; blank search unchanged; new phrase after going back; closing without a question. AX5 and contrast audits with a long phrase.
- The tests that expect `addDrink.searchEmpty` change to the new section.

## Not in this plan

`DrinkTemplate` or saved presets, schema changes, calculations, UIKit, Edit Drink's type list.
