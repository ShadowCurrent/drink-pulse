# ADR-0014 — UIKit tab bar: outline icons, filled selected icon

**Status**: Accepted
**Date**: 2026-11-29
**Builds on**: quick task 261129-0u3 (branch `try/uikit-tab-lens`); owner device check of the experiment, 2026-11-29

## Context

The owner wants the shell tab bar to show outline icons, with the icon under the dragged Liquid Glass pill turning filled live while it is dragged. The owner rejected the SwiftUI `symbolVariants` approach on 2026-11-29; no further reason is recorded here.

The tab bar substitutes its fill variant for SF Symbol images only. Official sources found through Xcode MCP `DocumentationSearch`:

- UIKit, "Configuring and displaying symbol images in your UI", section "Apply a symbol image variant": "tab bars in iOS default to using a fill variant, so choosing a symbol without a fill variant uses the original symbol."
- Human Interface Guidelines, "SF Symbols", section "Design variants": "an iOS tab bar prefers the fill variant, whereas a toolbar takes the outline variant."
- Human Interface Guidelines, "Tab bars", section "Best practices": "Prefer filled symbols or icons for consistency with the platform."
- The SwiftUI article "Enhancing your app's content with tab navigation" (where the system automatically selects the filled variant in a tab bar) did not appear in the `DocumentationSearch` results of this task, so its wording is not re-confirmed here; the UIKit statement above carries the same fact.

So a stock tab bar shows every icon filled, whatever symbol is given. The owner verified on a physical device (2026-11-29) that a plain template bitmap, drawn from the outline symbol, set as `UITab.image`, plus the flattened `.fill` bitmap set as `UITab.selectedImage`, gives outline icons with a filled selected icon, including live under the dragged pill.

The experiment that proved this was uncommitted and had four defects: `\.healthService` was not passed to the tab content (History Log Again and Delete, and the Settings Health section, would silently stop writing to Apple Health); a lazily created host started from stale content; the view-controller provider and the coordinator formed a retain cycle; and the icons never followed Dynamic Type or display scale.

## Decision

1. **UIKit shell tab bar.** The shell tab bar is a `UITabBarController` subclass (`ShellTabBarController`) hosted by a `UIViewControllerRepresentable` (`UIKitTabShell`). This is an exception to the AGENTS.md "SwiftUI only. No UIKit unless wrapping something unavoidable" rule, limited to the shell. AGENTS.md is owner-owned and was not edited (open question recorded).
2. **Flattened template bitmaps.** `TabSymbolImage` draws the symbol into a plain bitmap (`UIGraphicsImageRenderer`, then `.alwaysTemplate`). `UIImage.isSymbolImage` is false for it, so the tab bar cannot auto-apply its fill variant. `UITab.image` is the outline bitmap; `UITab.selectedImage` is the flattened `.fill` variant of the same symbol (the outline bitmap when no fill variant exists). The tab title is the accessibility label.
3. **One render policy.** Icon size is `UIFontMetrics(forTextStyle: .title3).scaledValue(for: 21, compatibleWith:)` capped at 26 pt, weight medium, scale from the trait collection's display scale. Both numbers are named constants in `TabSymbolImage` (`basePointSize`, `maximumPointSize`); setting the cap equal to the base gives fixed-size icons. Images are re-rendered when the content size category or the display scale changes, and not otherwise (`ShellTabBarController.refreshImages(for:)`, driven by `registerForTraitChanges`, `viewIsAppearing` and the initial build).
4. **Environment passthrough.** A `UIHostingController` root does not inherit the environment of `RootShellView`. `ShellEnvironment` (a `ViewModifier`) injects every value tab content reads into each page: `modelContext`, `healthService`, `firstRunRevealed`, `addDrink`, `drinkLogged` and, in Debug builds, `replayOnboarding`. `numbersCountDown` is set inside Insights and needs no passthrough. A new `@Entry` that tab content reads must be added to `ShellEnvironment`. The root view applies the same modifier for the Add Drink sheet and the onboarding cover.
5. **Selection** flows only through `RootShellView.selectedTab`. The delegate writes the binding only when the selected tab differs from the binding; `updateUIViewController` assigns `selectedTab` only when it is a different tab object. Programmatic changes (weekly-summary notification, `replayOnboarding`) reach the bar this way, because `didSelectTab` reports user selection only.
6. **Lazy hosts read the latest content.** A tab's host is created when UIKit asks for it; the provider reads the current page content from the coordinator through a weak reference, so no host starts stale and no retain cycle exists.
7. **Deliberate HIG deviation.** HIG "Tab bars" recommends filled symbols for consistency with the platform. The owner chose outline icons with a filled selected icon.

## Apple API record

Availability lines are read from the iOS 27.2 simulator SDK headers (`UIKit.framework/Headers`), not assumed. The project targets iOS 27.0, so all are available.

| API | Source consulted | Availability (SDK header) | Use |
|-----|------------------|---------------------------|-----|
| `UITab` (`init(title:image:identifier:viewControllerProvider:)`, `image`) | `DocumentationSearch` (UIKit); `UITab.h` | iOS 18.0 | One tab per page; the provider returns the host |
| `UITab.selectedImage` | `UITab.h`: "An alternate image to display when the tab is selected" (the documentation search did not return the `UITab` page; the `UITabBarItem.selectedImage` page it returned says the item "clips any image that's larger than its bounds") | iOS 26.1 | The flattened `.fill` bitmap |
| `UITabBarController` `init(tabs:)`, `tabs`, `selectedTab` | `DocumentationSearch`; `UITabBarController.h` (`init(tabs:)` is not a designated initializer, so `ShellTabBarController` uses a convenience initializer) | iOS 18.0 | Subclass owning its tabs; guarded programmatic selection |
| `UITabBarControllerDelegate.tabBarController(_:didSelectTab:previousTab:)` | `DocumentationSearch`: "Tells the delegate that the user selected the specified selectedTab" | iOS 18.0 | User selection to the binding (programmatic changes do not call it) |
| `UIViewControllerRepresentable` (`makeUIViewController`, `updateUIViewController`, `makeCoordinator`) | `DocumentationSearch` (SwiftUI): make is called once, update for later changes | SwiftUI, iOS 13.0 | The bridge |
| `UIViewController.registerForTraitChanges(_:handler:)` with `UITraitPreferredContentSizeCategory`, `UITraitDisplayScale` | `DocumentationSearch`: declare the first closure parameter as `self: Self` to avoid a retain cycle | iOS 17.0 | Re-render on size category or scale change |
| `UIViewController.viewIsAppearing(_:)` | `UIViewController.h` | iOS 13.0 | First real traits arrive once in a window |
| `UIFontMetrics.scaledValue(for:compatibleWith:)` | `DocumentationSearch`; `UIFontMetrics.h`. There is no `scaledValue` overload with a maximum point size (only `scaledFont` has one), so the cap is a `min` in `TabSymbolImage` | iOS 11.0 | Dynamic Type scaled icon size |
| `UIGraphicsImageRenderer`, `UIGraphicsImageRendererFormat(for:)` | `UIGraphicsImageRenderer.h` | iOS 10.0 and iOS 11.0 | Flatten the symbol at the resolved scale |
| `UIImage.isSymbolImage`, `UIImage.withRenderingMode(.alwaysTemplate)`, `UIImage.SymbolConfiguration(pointSize:weight:)` | `UIImage.h`; `DocumentationSearch` ("Configuring and displaying symbol images in your UI") | iOS 13.0 | Symbol to template bitmap |
| `UITraitCollection` mutations closure, `UIWindow(windowScene:)` | SDK deprecation messages (`init(traitsFrom:)` deprecated in iOS 17.0, `UIWindow(frame:)` in iOS 26.0); `DocumentationSearch` for `UIWindow.init(windowScene:)` | iOS 17.0, iOS 13.0 | Unit tests only |
| `UIBarItem.largeContentSizeImage`, `UIView.largeContentImage`, `UILargeContentViewerItem` | `DocumentationSearch` | iOS 11.0 / 13.0 | Not used (see below) |

## Consequences

### Positive
- The outline/filled behavior was owner-verified on a device (experiment build) and the hardened build keeps the mechanism unchanged.
- One tested render policy (`TabSymbolImageTests`, `ShellTabBarControllerTests`), including a trait-override test that re-renders in a window.
- `healthService` and the rest of the environment reach tab content; History swipe and Health settings UI tests pass.
- Selection is two-way and guarded; UI tests cover tap, cold-launch and warm programmatic selection.

### Negative / trade-offs
- HIG deviation (decision 7) and UIKit in a SwiftUI-only stack (decision 1).
- Icons are bitmaps: no vector scaling beyond the re-render, no symbol effects, no variable color on tab icons.
- Manual environment passthrough: a forgotten `@Entry` shows up as a default value in tab content.
- Tuned for the iPhone compact tab bar; iPad is out of scope in AGENTS.md. Revisit with the iPad work (a regular-width bar shows icons beside labels, and the sidebar adaptation was not examined).
- Simulator observations (iPhone 18 Pro, iOS 27.2):
  - Dark appearance: with `dp_color_scheme` set to dark, the pages and the bar render dark, inherited from the app-root `preferredColorScheme`; no explicit passthrough needed.
  - Accessibility size: at AX XXXL the icons grow (cap 26 pt) and are not clipped; the tab labels stay at the stock size.
  - Re-tapping the selected tab: a pushed screen in Settings pops to its root. Scroll-to-top on re-tap was not checked (the list was already at the top).
  - Large Content Viewer: not verified on simulator; the long-press gesture could not be driven through the interaction tool. `UITab` is not a `UIBarItem` and exposes no large-content property, so no API was set and no no-op was shipped. The viewer's use of the 21 to 26 pt bitmap (sharp or soft) is an owner device check.

### Alternatives considered
- **SwiftUI `TabView` with `symbolVariants`** — rejected by the owner (2026-11-29).
- **Stock `TabView` or `UITabBarController` with SF Symbol images** — the tab bar applies its fill variant automatically, so unselected icons are filled too.
- **A custom SwiftUI tab bar** — loses the system Liquid Glass bar and its drag lens, against "system components first".
- **Keeping the experiment without hardening** — healthService dropped, stale lazy hosts, a retain cycle, no trait re-render.
