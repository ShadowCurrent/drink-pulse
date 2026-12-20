import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// In Dark Mode iOS gives sheets a brighter "elevated" set of system backgrounds (HIG Dark Mode).
/// The Frost tint follows it with a smaller share of the accent, so rows stay lighter than the page
/// and text stays readable.
@MainActor
@Suite struct BrandSheetColorsTests {

    @Test func test_dark_sheetIsOneStepBrighterThanPushedScreen() {
        #expect(rgb(page(.dark, isInSheet: false), .dark, .base) == [1, 5, 15])
        #expect(rgb(surface(.dark), .dark, .base) == [31, 35, 42])
        #expect(rgb(page(.dark, isInSheet: true), .dark, .elevated) == [31, 35, 42])
        #expect(rgb(surface(.dark), .dark, .elevated) == [46, 50, 58])
    }

    @Test func test_light_sheetEqualsPushedScreen() {
        #expect(rgb(page(.light, isInSheet: true), .light, .elevated)
            == rgb(page(.light, isInSheet: false), .light, .base))
        #expect(rgb(surface(.light), .light, .elevated) == rgb(surface(.light), .light, .base))
    }

    /// The step between page and rows must not fall below the one iOS uses in its own dark sheets.
    @Test func test_dark_rowsStandOutInSheet_asMuchAsSystemRows() {
        let brand = contrastRatio(
            drawn(page(.dark, isInSheet: true), .dark, .elevated), drawn(surface(.dark), .dark, .elevated))
        let system = contrastRatio(
            drawn(Color(uiColor: .systemGroupedBackground), .dark, .elevated),
            drawn(Color(uiColor: .secondarySystemGroupedBackground), .dark, .elevated))
        #expect(brand >= system - 0.01, "\(brand), system \(system)")
    }

    @Test func test_dark_textInSheet_meetsSmallTextContrast() {
        for text in [Color.primary, .dpSecondaryText, .dpDeniedText] {
            for background in [page(.dark, isInSheet: true), surface(.dark)] {
                let ratio = contrastRatio(drawn(text, .dark, .elevated), drawn(background, .dark, .elevated))
                #expect(ratio >= 4.5, "\(text): \(ratio)")
            }
        }
    }

    // MARK: - Helpers

    private func page(_ scheme: ColorScheme, isInSheet: Bool) -> Color {
        Brand.page(scheme: scheme, contrast: .standard, isInSheet: isInSheet)
    }

    private func surface(_ scheme: ColorScheme) -> Color {
        Brand.surface(scheme: scheme, contrast: .standard)
    }

    /// `color` as it is drawn at `level`.
    private func drawn(_ color: Color, _ scheme: ColorScheme, _ level: UIUserInterfaceLevel) -> Color.Resolved {
        let traits = UITraitCollection {
            $0.userInterfaceStyle = scheme == .dark ? .dark : .light
            $0.accessibilityContrast = .normal
            $0.userInterfaceLevel = level
        }
        return resolved(Color(uiColor: UIColor(color).resolvedColor(with: traits)), scheme)
    }

    private func rgb(_ color: Color, _ scheme: ColorScheme, _ level: UIUserInterfaceLevel) -> [Int] {
        let color = drawn(color, scheme, level)
        return [color.red, color.green, color.blue].map { Int(($0 * 255).rounded()) }
    }
}
