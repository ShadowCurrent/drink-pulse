import SwiftUI

/// Brand colours: Frost, "Ice" palette (owner choice 2026-12-24).
/// HIG Branding: brand colour in the content layer (hero card, faint background tint);
/// controls stay system-styled; the accent is used only for the primary action, selection
/// and amount charts. HIG Color: the brand blue never reuses the risk scale (`RiskLevel.tone`).
nonisolated enum Brand {
    /// `AccentColor` asset for text, symbols and chart marks: Light #1F5FC4, Dark #76ACFF. The same
    /// asset is the app's global accent (`ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME`), so system
    /// controls tint with it. Loaded by name, not `Color.accentColor`, so the value does not
    /// depend on a view's `tint` environment. An asset colour resolves per appearance without a
    /// closure, so it is safe to resolve off the main actor.
    static let accent = Color("AccentColor")

    /// The accent under a white label or symbol. Set it as the `tint` of every prominent button,
    /// confirm button and swipe action: white on the Dark `accent` is only about 2.3:1.
    static let accentFill = Color(light: 0x1F5FC4, dark: 0x2E6BD0, lightHigh: 0x123F8C, darkHigh: 0x2559B8)

    /// Tint of the system calendars, which use one colour both under white (today) and as text on the
    /// card (another selected day, the arrows). In Dark it lies between `accent` and `accentFill`, so
    /// both reach 3:1 for large text.
    static let selection = Color(light: 0x1F5FC4, dark: 0x4C87EA, lightHigh: 0x123F8C, darkHigh: 0x4C87EA)

    /// The page colour, drawn by `BrandBackdrop`. In Dark a sheet is one step brighter than the
    /// screen below it (HIG Dark Mode, "elevated"). Increase Contrast uses the system backgrounds,
    /// without the blue tint.
    static let page = background(light: 0xEEF1F6, dark: 0x070A10, elevated: 0x1B1F28, high: .systemGroupedBackground)

    /// The card / row colour, drawn by `BrandSurface`; one step brighter than `page` at each level.
    static let surface = background(
        light: 0xFFFFFF, dark: 0x1B1F28, elevated: 0x2B303B, high: .secondarySystemGroupedBackground)

    /// Text and gauge colour on the hero mesh: navy on the Light pastel, white in Dark.
    static func ink(for scheme: ColorScheme) -> Color {
        scheme == .light ? hex(0x0C1B3A) : .white
    }

    /// 3×3 hero mesh, calm in both appearances: light enough for the navy ink and dark enough for
    /// white text (>= 7:1 on every stop).
    static func heroMesh(for scheme: ColorScheme) -> [Color] {
        let values: [UInt32] = scheme == .light
            ? [0xE6EFFD, 0xDDE9FC, 0xE4EEFD, 0xDAE7FC, 0xD3E2FB, 0xDCE8FC, 0xE3EDFD, 0xD8E6FC, 0xE8F0FE]
            : [0x101F3D, 0x132446, 0x172A50, 0x132446, 0x1A3059, 0x182D54, 0x101F3D, 0x172A50, 0x132446]
        return values.map(hex)
    }

    private static func background(light: UInt32, dark: UInt32, elevated: UInt32, high: UIColor) -> Color {
        Color(uiColor: UIColor { @Sendable traits in
            guard traits.accessibilityContrast != .high else { return high.resolvedColor(with: traits) }
            guard traits.userInterfaceStyle == .dark else { return UIColor(hex: light) }
            return UIColor(hex: traits.userInterfaceLevel == .elevated ? elevated : dark)
        })
    }

    private static func hex(_ value: UInt32) -> Color { Color(uiColor: UIColor(hex: value)) }
}
