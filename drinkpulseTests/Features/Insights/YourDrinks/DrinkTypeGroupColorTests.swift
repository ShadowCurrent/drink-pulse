import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

@MainActor
@Suite struct DrinkTypeGroupColorTests {
    @Test(arguments: Look.all)
    func test_typeColors_meetGraphicContrast_onCard(_ look: Look) {
        for type in DrinkTypeGroup.chartOrder {
            let ratio = contrastRatio(drawn(type.color, look), drawn(Brand.surface, look))
            #expect(ratio >= 3, "\(type), \(look): \(ratio)")
        }
    }

    @Test(arguments: [ColorScheme.light, .dark])
    func test_typeColors_areDistinct_fromEachOtherAccentAndRisk(_ scheme: ColorScheme) {
        let all = DrinkTypeGroup.chartOrder.map(\.color) + [Brand.accent] + RiskToneTests.levels.map(\.tone)
        #expect(Set(all.map { rgb($0, scheme) }).count == all.count)
    }
}
