---
phase: 13-ui-test-stabilization
plan: 13
subsystem: ui
status: complete
tags: [swiftui, accessibility-audit, dynamic-type, d-09, uit-02]
requires: ["13-12"]
provides:
  - "ServingOptionRow / ServingOptionList: serving rows at accessibility sizes in DrinkServingSection"
  - "HistoryDayHeader on AnyLayout; EventRow unit label in .caption"
  - "Top-anchored no-results state in History search, compact at accessibility sizes"
  - "Owner decision D13-05 and the V3 remainder as inputs for 13-14"
affects: ["13-14", "13-15"]
key-files:
  created:
    - drinkpulse/Features/AddDrink/Components/ServingOptionRow.swift
    - drinkpulse/Features/AddDrink/Components/ServingOptionList.swift
    - drinkpulseUITests/Features/AddDrink/DrinkServingRowsUITests.swift
  modified:
    - drinkpulse/Features/AddDrink/Components/DrinkServingSection.swift
    - drinkpulse/Features/History/Components/EventRow.swift
    - drinkpulse/Features/History/Components/HistoryDayHeader.swift
    - drinkpulse/Features/History/HistorySearchResultsQueryView.swift
    - drinkpulse/Localizable.xcstrings
metrics:
  completed: 2026-12-10
---

# 13-13 Summary — product fixes for the visual defects

Code commit: 3594504e. One of the three target audits is green. The other two stay red by owner decision.

| V | Shipped | Audit result |
|---|---------|--------------|
| V1 Edit Drink AX5 | App rows with an option list; value ink 7.18:1 (was 3.99:1) | **Red**, same keys (`Volume`: `dynamicType`, `textClipped`); D13-05 in 13-14 |
| V3 History calendar standard | `AnyLayout` day header; `std` in `.caption` | **Red** on 4 row texts (was 6 texts); remainder in 13-14 |
| V4 History search AX5 | Top-anchored state; at accessibility sizes no icon and a short title | 3/3 Passed |

Regression: eight functional UI classes 47/47 and AddDrinkAccessibilityAuditUITests 6/6, one run each (table in
13-TRIAGE.md, "Product-fix regression (13-13)"). Build: zero warnings. No Swift file over 300 lines.

## Deviations

- The plan's "V1 = Price contrast" is V8 in the ledger and is not reproduced. `PriceCurrencySection` did not change,
  so the Edit Drink dark 3/3 gate, CurrencyUITests and SettingsUITests were not run. The tracer was ledger V1.
- V1: the must-have "3 of 3" is not met. The audit reports the swap between rows and wheels; one control at every size
  passes. The owner kept the rows and accepted exemption D13-05. No exemption was added in this plan.
- V1: title and value are one `Text` named by the title. As two texts, Add Drink step 2 AX5 reported the value
  texts, which D11-28 does not cover. D11-28 now covers the value as it did with the system row, and it is still needed.
- V3: 8 experiments instead of 4 (owner extension). The fix is partial; the calendar is not capped.
- V4: the variant rendered in 13-12 still reached behind the keyboard, so the owner chose the compact form.
- Counted V4 run r1 was made with the temporary, attachment-only probe in place; r2 and r3 without it. The search view
  did not change between them. The probe is not in the commit.
- The simulator's global content size was found at the largest accessibility size and set to `large`. Three
  experiment runs from before that are marked `INVALID-simsize` and were repeated.
- New test class DrinkServingRowsUITests (Add and Edit Drink at AX5: open a row, pick an option).
- Xcode removed the unused catalog key `%lld×`; `history.search.noResults.shortTitle` is new.

## Not verified

- The other History audit methods (list, calendar dark and AX5, search standard) after the header and row change.
- Unit tests and coverage: no view model or domain code changed.
- The V3 proposal for 13-14: audit `dynamicType` after scrolling the row to the top.

## Note for later

Comments in `HistoryNavigation.swift` and `HistoryEventRow.swift` say that a `NavigationLink` renders dimmed under
History's UIKit navigation controller. The view-destination link in Edit Drink is not dimmed and pushes correctly.

## Apple sources (Xcode MCP `DocumentationSearch`)

- `NavigationLink.init(destination:label:)`; "Understanding the navigation stack" (view-destination links).
- `accessibilityElement(children:)`, `accessibilityValue(_:)`, `AccessibilityTraits.isSelected`; `PickerStyle`.
- `AnyLayout`: changes the layout container type "without destroying the state of the subviews"; its example switches
  on `dynamicTypeSize`. Looked up after the code was written; it confirms the use.
- HIG Typography, Dynamic Type sizes: at Large, Caption 1 is 12 pt and Caption 2 is 11 pt.
- `defaultScrollAnchor(_:)`; `ContentUnavailableView.init(label:description:actions:)`.

All are available on the deployment target (the app builds for iOS 27.0 without availability checks).

## Full suite

Not started. Proposed to the owner and recommended: more than three test classes are affected and the History row and
header are shared. Decision (owner, 2026-12-10): later, not after this plan.
