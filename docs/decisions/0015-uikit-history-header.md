# ADR-0015 — UIKit-owned History header (segmented control, search, push and pop)

**Status**: Accepted
**Date**: 2026-11-29
**Builds on**: quick task 261129-ggr (branch `feature/history-uikit-header`); the owner-approved prototype (commit df7f932, branch `proto/history-uikit-segment`), tested on a device by the owner on 2026-11-29

## Context

A segmented `Picker` in the SwiftUI toolbar's principal slot lost its thumb animation when the content swap changed the bar in the same transaction (iOS 27.2, device and simulator). The workaround was a 350 ms delayed swap with picker-owned mirror state (`HistoryView.applyPickerSegment`, open question "Remove the History segment-swap delay").

The prototype showed that the SwiftUI toolbar bridge is the cause. A representable control inside a `.toolbar(.principal)` slot still flickered; a `UISegmentedControl` in `navigationItem.titleView` of a UIKit-owned navigation bar does not, and the content can swap in the same pass. Two other prototype findings: a parent container that finds the scroll views by hand (`setContentScrollView`) gave a wrong gap under the scope bar and no edge in Calendar, while a `UIHostingController` subclass as the navigation root gives correct insets; and a forced hard scroll edge style leaves a stuck band under the bar on iOS 27.2 (owner rejected).

This ADR is an explicit owner request for this task. The owner memory note "no ADRs for the native port" is about the port steps; an exception to the SwiftUI-only stack gets an ADR, as ADR-0014 did.

## Decision

1. **UIKit-owned header.** The History tab is a `UINavigationController` (`HistoryHeader`, a `UIViewControllerRepresentable`) whose root is `HistoryHostingController`, a `UIHostingController<HistoryRootView>` subclass. The SwiftUI page is the hosting controller's own root view. A `UISegmentedControl` (identifier `history.segment`, accessibility label `history.segment.picker`) sits in `navigationItem.titleView`; the controller's title is the localized `tab.history`, so the bar is still found as `History`.
2. **Soft edge effect, no forced style.** No `scrollEdgeEffectStyle` is set anywhere in History; the system default (soft) applies.
3. **State, no mirror.** `HistoryHeaderState` (`@Observable`, MainActor, unit-tested) is written by the bar items and read by the pages. The segmented control calls `state.select`; the page switches on `state.segment` in the same pass. There is no delay and no picker-owned state. List paging, the visible month and the selected day live in `HistoryView` as `@State`, so they survive swaps.
4. **Native search.** A `UISearchController` with the All / Named / Unnamed scope bar (`scopeBarActivation = .onSearchActivation`, `UISearchBar.scopeButtonTitles`) and a results controller (`HistorySearchResultsPage`). It is attached to `navigationItem` only on List with at least one event (`state.showsSearch`), with `preferredSearchBarPlacement = .stacked` and `hidesSearchBarWhenScrolling = false`, both set at attach time (see Consequences). `automaticallyShowsSearchResultsController` is false; `showsSearchResultsController` follows `state.showsSearchResults`, so the results controller covers the page only while a filter (text or a non-All scope) is active. While it covers the page, the page view is hidden from accessibility.
5. **One navigation path.** Under the UIKit header there is no `NavigationStack`. Rows are `Button`s that call the `historyNavigation` environment value (`HistoryNavigation`: `push`, `pop`), which the root controller implements with `pushViewController` and `popViewController`. Edit Drink pops on Save, Log Again and Delete (pop first, then delete), and pushes its type list through the same navigator. The documented SwiftUI `dismiss` action pops a `NavigationStack` or dismisses a presentation, and `navigationDestination` / `NavigationLink` are `NavigationStack` features, so none of them can drive this stack. `push` is ignored while a transition is running.
6. **Environment.** `ShellEnvironment` is passed to `HistoryHeader` directly (no type-erased wrapper) and applied by hand to the root page, the results page and every pushed page, as a `UIHostingController` root does not inherit the environment (ADR-0014).
7. **Scope.** The exception is limited to History. It is an exception to the AGENTS.md "SwiftUI only" rule. AGENTS.md is owner-owned and was not edited.

## Apple API record

Availability is read from the iOS 27.2 simulator SDK headers where noted; "not retrieved" means it was not read. The project targets iOS 27.0.

| API | Source consulted | Availability | Use |
|-----|------------------|--------------|-----|
| `UIHostingController` (`init(rootView:)`, `rootView`) | `DocumentationSearch` (SwiftUI): wraps a SwiftUI view, `rootView` can change later | SwiftUI swiftinterface (iOS 27.2) declares the class; version not retrieved | Navigation root |
| `UISegmentedControl.init(frame:actions:)`, `selectedSegmentIndex` | `DocumentationSearch` (UIKit); `UISegmentedControl.h` | iOS 14.0 | List / Calendar control |
| `UINavigationItem.titleView` | `DocumentationSearch` (UIKit) | not retrieved | Holds the control |
| `UINavigationItem.searchController`, `hidesSearchBarWhenScrolling` (false: "the search bar remains regardless of the current scroll position") | `DocumentationSearch` (UIKit) | not retrieved | Attach and detach the search |
| `UINavigationItem.preferredSearchBarPlacement`, `SearchBarPlacement.stacked` | `DocumentationSearch` (UIKit); `UINavigationItem.h` (enum; `.stacked` carries no per-case availability there) | not retrieved per case | Search bar under the title bar |
| `UISearchController.init(searchResultsController:)`, `searchResultsUpdater` | `DocumentationSearch` (UIKit); `UISearchController.h` | iOS 8.0 | Native search with a results controller |
| `UISearchController.automaticallyShowsSearchResultsController`, `showsSearchResultsController` ("visible when the search controller is active"; setting it turns the automatic mode off) | `DocumentationSearch`; `UISearchController.h` | iOS 13.0 | Results shown only while filtering |
| `UISearchController.scopeBarActivation`, `ScopeBarActivation.onSearchActivation` | `DocumentationSearch`; `UISearchController.h` | iOS 16.0 | Scope bar shown when search becomes active |
| `UISearchBar.scopeButtonTitles` (no scope bar with fewer than two), `selectedScopeButtonIndex` | `DocumentationSearch`; `UISearchBar.h` | iOS 3.0 | All / Named / Unnamed |
| `UISearchResultsUpdating.updateSearchResults(for:)`, `UISearchBarDelegate.searchBar(_:selectedScopeButtonIndexDidChange:)`, `searchBarCancelButtonClicked(_:)` | `DocumentationSearch` (UIKit) | not retrieved | Text and scope into `HistoryHeaderState` |
| `UINavigationController.pushViewController(_:animated:)`, `popViewController(animated:)` ("does nothing" on the root) | `DocumentationSearch` (UIKit); `UINavigationController.h` | not retrieved | `HistoryNavigation` |
| `UIAccessibility.accessibilityElementsHidden` | `UIAccessibility.h` | iOS 5.0 | Hides the covered page |
| `UIViewControllerRepresentable` | ADR-0014 record | SwiftUI, iOS 13.0 | `HistoryHeader` |
| `UIViewController.setContentScrollView(_:for:)`, `UIScrollEdgeEffect.Style` | prototype findings | not retrieved | Not used: rejected approach and the forced style |

The scope bar has no public view accessor in `UISearchBar.h`, so it carries no accessibility identifier; tests address its buttons by the app-owned labels All, Named and Unnamed.

## Consequences

### Positive
- The List / Calendar content swaps in the same pass as the control; the delay and the mirror state are gone.
- Search, the results controller and the scope bar are system components; rows have a tap highlight and one navigation path.
- `HistoryHeaderState` is unit-tested on every branch (23 tests).

### Negative / trade-offs
- UIKit in a SwiftUI-only stack (decision 7).
- Pushed pages keep the environment from the moment of the push; a later `ShellEnvironment` change reaches the root and the results page but not a page already on the stack.
- Simulator observations (iPhone 18 Pro, iOS 27.2):
  - Re-tapping the History tab while Edit Drink is pushed pops to the History root (checked through the hierarchy: Edit Drink was present before the tap and gone after).
  - At accessibility size XXXL the segmented control keeps its system font (small, not clipped, tappable at 48 pt) like the SwiftUI picker did; search bar and rows scale.
  - A search stays active after Back from a results row.
  - A `preferredSearchBarPlacement` set in `viewDidLoad` read back as automatic once the controller was attached later, and no search bar showed; setting it at attach time fixes it. The cause was not determined.
  - A SwiftUI `accessibilityHidden` on the page did not remove the `List` rows; `accessibilityElementsHidden` on the hosting controller's view does.
- The segmented control thumb animation and the row tap highlight cannot be judged from stills or through the interaction tool: owner device checks.
- The History UI tests need updates (sibling quick task 261129-ggs).

### Alternatives considered
- **SwiftUI toolbar control, including a representable control in `.principal`**: still flickered; the toolbar bridge is the cause.
- **A parent container finding the scroll views by hand with `setContentScrollView`**: wrong gap under the scope bar, no edge in Calendar.
- **Forced hard scroll edge style**: stuck band under the bar after scrolling back (iOS 27.2); owner rejected.
- **Keeping the 350 ms delay**: a timing workaround with mirror state.
- **A single `List` for both segments**: not tried.
