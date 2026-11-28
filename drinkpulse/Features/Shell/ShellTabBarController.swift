import UIKit

/// The shell's tab bar controller. It owns its `UITab`s so it can re-render their flattened
/// icon bitmaps when Dynamic Type or the display scale changes (ADR-0014).
final class ShellTabBarController: UITabBarController {
    struct TabSpec {
        let identifier: String
        let title: String
        /// Outline SF Symbol name; the filled variant is derived from it.
        let symbol: String
        let viewController: (UITab) -> UIViewController
    }

    private struct RenderKey: Equatable {
        let category: UIContentSizeCategory
        let scale: CGFloat
    }

    private var symbols: [String: String] = [:]
    private var renderedKey: RenderKey?

    convenience init(specs: [TabSpec]) {
        let tabs = specs.map { spec in
            UITab(
                title: spec.title, image: nil, identifier: spec.identifier,
                viewControllerProvider: spec.viewController
            )
        }
        self.init(tabs: tabs)
        symbols = Dictionary(specs.map { ($0.identifier, $0.symbol) }) { first, _ in first }
        refreshImages(for: traitCollection)
        registerForTraitChanges(
            [UITraitPreferredContentSizeCategory.self, UITraitDisplayScale.self]
        ) { (self: Self, _: UITraitCollection) in
            self.refreshImages(for: self.traitCollection)
        }
    }

    /// The first real traits arrive only once the controller is in a window.
    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        refreshImages(for: traitCollection)
    }

    /// Re-renders every tab's images unless content size category and display scale are unchanged.
    func refreshImages(for traits: UITraitCollection) {
        let key = RenderKey(
            category: traits.preferredContentSizeCategory,
            scale: TabSymbolImage.resolvedScale(for: traits)
        )
        guard key != renderedKey else { return }
        renderedKey = key
        for tab in tabs {
            guard let symbol = symbols[tab.identifier] else { continue }
            tab.image = TabSymbolImage.image(symbol: symbol, traits: traits)
            tab.selectedImage = TabSymbolImage.selectedImage(symbol: symbol, traits: traits)
        }
    }
}
