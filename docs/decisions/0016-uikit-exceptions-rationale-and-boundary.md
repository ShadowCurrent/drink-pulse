# ADR-0016 — UIKit exceptions: recorded rationale and boundary

**Status**: Accepted
**Date**: 2026-11-29
**Supplements**: ADR-0014 (UIKit tab bar), ADR-0015 (UIKit History header). Both stay accepted and frozen; this ADR adds what they did not record.

## Context

AGENTS.md said "SwiftUI only. No UIKit unless wrapping something unavoidable", while the app has three UIKit areas. A review on 2026-11-29 found gaps in the recorded reasons:

- ADR-0014 says the owner rejected the SwiftUI `symbolVariants` approach with "no further reason is recorded here". It does not record the technical reason, and it does not mention the swipe-back defect that the SwiftUI `TabView` trial showed.
- ADR-0015 rests on an iOS 27.2 defect of the SwiftUI toolbar bridge, but gives no condition for going back to SwiftUI.
- `DecoratedCalendar` (`UIViewRepresentable` over `UICalendarView`) has no ADR; its reason is in `docs/architecture.md` only.

Open question (a) in `.claude/context/open-questions.md` asked whether AGENTS.md should name the exceptions.

## Decision

1. **The allowed UIKit areas are exactly three:**
   - **Shell tab bar** (ADR-0014): `UIKitTabShell`, `ShellTabBarController`, `TabSymbolImage`, `TabReselect`, `TabReselectScroller`, `TabBarVisibility`, `ShellEnvironment` passthrough.
   - **History header** (ADR-0015): `HistoryHeader`, `HistoryHostingController` (+Search), `HistoryPages`, `HistorySearchResultsPage`, `HistoryNavigation`.
   - **History calendar**: `DecoratedCalendar` over `UICalendarView`.
2. **Tab bar rationale, recorded:**
   - **Icon style is a product decision**, not a technical necessity: outline icons with a filled selected icon, live under the dragged Liquid Glass pill. It is a deliberate HIG Tab bars deviation (ADR-0014, decision 7). SwiftUI cannot deliver it: every `Tab` initializer returned by `DocumentationSearch` (SwiftUI, "Tab selected image") takes one `image` or `systemImage`, with no separate selected image, and the tab bar applies the fill variant to symbol images itself (ADR-0014 sources). UIKit `UITab.selectedImage` (iOS 26.1) provides it.
   - **Swipe-back defect (technical reason):** with the tab bar hidden on pushed screens (owner decision, HIG deviation, see `docs/architecture.md`), a slight swipe back showed the whole bar at once, and it could be tapped mid-gesture. The owner saw the same behavior with the native SwiftUI `TabView` on branch `trial/swiftui-tabview` (commit 03fc1fb, DEVLOG 2026-11-29 21:03). The fix needs the transition coordinator: `TabBarVisibility` reveals the bar through `UIViewControllerTransitionCoordinator.animateAlongsideTransition(in:animation:completion:)`, driven by the swipe progress, and makes it tappable only when the pop completes. SwiftUI `toolbarVisibility(_:for:)` takes only a `Visibility` value (`DocumentationSearch`, SwiftUI) and gives no hook into an interactive transition.
   - This defect exists only because the bar is hidden on pushed screens. If that decision is reversed, this reason goes away; the icon-style reason stays.
3. **History header exit condition.** ADR-0015 works around a defect in the SwiftUI toolbar bridge (segmented control thumb lost its animation in `.toolbar(.principal)` on iOS 27.2). On each new iOS release (27.x minor or 28), recheck a SwiftUI segmented `Picker` in `.principal` with a same-transaction content swap. If it no longer breaks, propose a return to `NavigationStack` (and `.searchable` with `searchScopes`) to the owner, with pros, cons and alternatives. The native search is not a UIKit reason on its own: SwiftUI has `searchScopes(_:activation:)`; it is UIKit here because the header is.
4. **Calendar rationale.** SwiftUI's graphical `DatePicker` cannot decorate individual dates; `UICalendarView` decorations can. This is the "unavoidable wrapper" case of AGENTS.md.
5. **Boundary rule (owner, 2026-11-29).** Do not extend UIKit, write new UIKit components, or rewrite existing SwiftUI code in UIKit unless the owner explicitly asks or it is absolutely necessary. In both cases, ask the owner for approval first, with a list of pros, cons and alternatives (including the SwiftUI options checked in Apple documentation). Fixes and maintenance inside the three areas above are allowed. This rule is recorded in AGENTS.md, Stack.

## Consequences

### Positive
- Each UIKit area has a recorded, checkable reason; the icon style is named as a product decision, not presented as a necessity.
- The History header has a revisit trigger instead of living on indefinitely.
- UIKit cannot spread without an explicit, reasoned owner approval.

### Negative / trade-offs
- The tab bar keeps its cost (ADR-0014): about 500 lines of UIKit glue re-creating `TabView` behavior (reselect, bar visibility, environment passthrough) and bitmap icons without symbol effects.
- The History revisit is a manual check each iOS release.

### Alternatives considered
- **Leave AGENTS.md unchanged** — rejected: the rule contradicted the code (open question (a)).
- **Edit ADR-0014 and ADR-0015 in place** — rejected: accepted ADRs are frozen.
- **Go back to SwiftUI `TabView`** — rejected by the owner: loses the icon style, and the swipe-back defect remains while the bar is hidden on pushed screens.
