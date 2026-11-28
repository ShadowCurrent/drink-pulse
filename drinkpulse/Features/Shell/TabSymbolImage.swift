import UIKit

/// Renders the shell's tab icons as plain template bitmaps (ADR-0014).
///
/// The tab bar only substitutes its `.fill` variant for SF Symbol images. A bitmap drawn from
/// the symbol is not a symbol image, so the outline image stays the unselected state and the
/// flattened `.fill` image, set as `UITab.selectedImage`, is the selected state, including live
/// under the dragged Liquid Glass pill.
@MainActor
enum TabSymbolImage {
    /// Icon size at the `large` content size category (parity with the owner-verified build).
    static let basePointSize: CGFloat = 21
    /// Upper bound for scaled icons: the tab item clips images larger than its bounds, and
    /// accessibility sizes are covered by the Large Content Viewer. Set equal to
    /// `basePointSize` for fixed-size icons.
    static let maximumPointSize: CGFloat = 26
    static let weight: UIImage.SymbolWeight = .medium
    private static let fallbackScale: CGFloat = 2

    /// `house` -> `house.fill`; a name that already ends in `.fill` is returned unchanged.
    static func fillName(_ name: String) -> String {
        name.hasSuffix(".fill") ? name : name + ".fill"
    }

    /// Dynamic Type scaled point size, capped at `maximumPointSize`.
    static func pointSize(for traits: UITraitCollection) -> CGFloat {
        let scaled = UIFontMetrics(forTextStyle: .title3)
            .scaledValue(for: basePointSize, compatibleWith: traits)
        return min(scaled, maximumPointSize)
    }

    /// The trait collection's display scale; when unspecified, the current one, then 2.
    static func resolvedScale(for traits: UITraitCollection) -> CGFloat {
        if traits.displayScale > 0 { return traits.displayScale }
        let current = UITraitCollection.current.displayScale
        return current > 0 ? current : fallbackScale
    }

    /// Outline icon as a flattened template bitmap; `nil` for an unknown symbol name.
    static func image(symbol name: String, traits: UITraitCollection) -> UIImage? {
        let config = UIImage.SymbolConfiguration(pointSize: pointSize(for: traits), weight: weight)
        guard let symbol = UIImage(systemName: name, withConfiguration: config) else { return nil }
        let format = UIGraphicsImageRendererFormat(for: traits)
        format.scale = resolvedScale(for: traits)
        format.opaque = false
        let image = UIGraphicsImageRenderer(size: symbol.size, format: format).image { _ in
            symbol.withTintColor(.black, renderingMode: .alwaysOriginal).draw(at: .zero)
        }
        return image.withRenderingMode(.alwaysTemplate)
    }

    /// Filled icon as a flattened template bitmap; the outline icon when no fill variant exists.
    static func selectedImage(symbol name: String, traits: UITraitCollection) -> UIImage? {
        image(symbol: fillName(name), traits: traits) ?? image(symbol: name, traits: traits)
    }
}
