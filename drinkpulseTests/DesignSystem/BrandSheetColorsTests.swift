import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// In Dark Mode iOS draws sheets at the "elevated" level, one step brighter (HIG Dark Mode). The
/// palette follows it, so rows stay lighter than the page and text stays readable.
@MainActor
@Suite struct BrandSheetColorsTests {
    private let screen = Look(.dark)
    private let sheet = Look(.dark, level: .elevated)

    @Test func test_dark_sheetIsOneStepBrighterThanScreen() {
        #expect(rgb(Brand.page, sheet) == rgb(Brand.surface, screen))
        #expect(rgb(Brand.surface, sheet) == [0x2B, 0x30, 0x3B])
    }

    @Test func test_light_sheetEqualsScreen() {
        for color in [Brand.page, Brand.surface] {
            #expect(rgb(color, Look(.light, level: .elevated)) == rgb(color, Look(.light)))
        }
    }

    /// The step between page and rows must not fall below the one iOS uses in its own dark sheets.
    @Test func test_dark_rowsStandOutInSheet_asMuchAsSystemRows() {
        let brand = contrastRatio(drawn(Brand.page, sheet), drawn(Brand.surface, sheet))
        let system = contrastRatio(
            drawn(Color(uiColor: .systemGroupedBackground), sheet),
            drawn(Color(uiColor: .secondarySystemGroupedBackground), sheet))
        #expect(brand >= system - 0.01, "\(brand), system \(system)")
    }

    @Test func test_dark_textInSheet_meetsSmallTextContrast() {
        for text in [Color.primary, .dpSecondaryText, .dpDeniedText, Brand.accent, RiskLevel.exceeded.tone] {
            for background in [Brand.page, Brand.surface] {
                let ratio = contrastRatio(drawn(text, sheet), drawn(background, sheet))
                #expect(ratio >= 4.5, "\(text): \(ratio)")
            }
        }
    }
}
