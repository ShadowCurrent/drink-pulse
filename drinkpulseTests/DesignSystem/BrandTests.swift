import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// Frost "Ice" palette: accent, hero and the page / card surfaces outside of sheets.
@MainActor
@Suite struct BrandTests {

    @Test func test_accent_resolvesPalette_inBothSchemes() {
        #expect(rgb(Brand.accent, .light) == [0x1F, 0x5F, 0xC4])
        #expect(rgb(Brand.accent, .dark) == [0x76, 0xAC, 0xFF])
    }

    @Test(arguments: Look.all)
    func test_accent_meetsTextContrast_onPageAndCard(_ look: Look) {
        for background in [Brand.page, Brand.surface] {
            let ratio = contrastRatio(drawn(Brand.accent, look), drawn(background, look))
            #expect(ratio >= 4.5, "\(look): \(ratio)")
        }
    }

    /// White labels of prominent buttons, confirm buttons and swipe actions.
    @Test(arguments: Look.all)
    func test_accentFill_meetsTextContrast_underWhite(_ look: Look) {
        let ratio = contrastRatio(drawn(.white, look), drawn(Brand.accentFill, look))
        #expect(ratio >= 4.5, "\(look): \(ratio)")
    }

    /// Day numbers in system calendars are large text: white on the tint, or the tint on the card.
    @Test(arguments: Look.all)
    func test_selection_meetsLargeTextContrast_bothWays(_ look: Look) {
        for other in [Color.white, Brand.surface] {
            let ratio = contrastRatio(drawn(Brand.selection, look), drawn(other, look))
            #expect(ratio >= 3, "\(look): \(ratio)")
        }
    }

    @Test func test_increaseContrast_makesAccentStronger() {
        for scheme in [ColorScheme.light, .dark] {
            let normal = Look(scheme), high = Look(scheme, contrast: .high)
            #expect(contrastRatio(drawn(Brand.accent, high), drawn(Brand.surface, high))
                > contrastRatio(drawn(Brand.accent, normal), drawn(Brand.surface, normal)))
        }
    }

    @Test func test_pageAndSurface_matchPalette() {
        #expect(rgb(Brand.page, .light) == [0xEE, 0xF1, 0xF6])
        #expect(rgb(Brand.surface, .light) == [0xFF, 0xFF, 0xFF])
        #expect(rgb(Brand.page, .dark) == [0x07, 0x0A, 0x10])
        #expect(rgb(Brand.surface, .dark) == [0x1B, 0x1F, 0x28])
    }

    @Test(arguments: Look.all.filter { $0.contrast == .high })
    func test_increaseContrast_usesSystemBackgrounds(_ look: Look) {
        #expect(rgb(Brand.page, look) == rgb(Color(uiColor: .systemGroupedBackground), look))
        #expect(rgb(Brand.surface, look) == rgb(Color(uiColor: .secondarySystemGroupedBackground), look))
    }

    @Test(arguments: [ColorScheme.light, .dark])
    func test_ink_meetsEnhancedContrast_onEveryMeshStop(_ scheme: ColorScheme) {
        let stops = Brand.heroMesh(for: scheme)
        #expect(stops.count == 9)
        for stop in stops {
            let ratio = contrastRatio(drawn(Brand.ink(for: scheme), Look(scheme)), drawn(stop, Look(scheme)))
            #expect(ratio >= 7, "\(scheme): \(ratio)")
        }
    }
}
