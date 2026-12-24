import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

@MainActor
@Suite struct MetricColorTests {
    private static let metrics = [
        MetricColor.calories, MetricColor.drinks, MetricColor.streak,
        MetricColor.alcoholFree, MetricColor.spend, MetricColor.highestDay,
    ]

    @Test(arguments: Look.all)
    func test_icons_meetGraphicContrast_onCard(_ look: Look) {
        for (index, color) in Self.metrics.enumerated() {
            let ratio = contrastRatio(drawn(color, look), drawn(Brand.surface, look))
            #expect(ratio >= 3, "\(index), \(look): \(ratio)")
        }
    }

    /// One colour, one meaning: no metric looks like another, the accent or a risk level.
    @Test(arguments: [ColorScheme.light, .dark])
    func test_icons_areDistinct_fromEachOtherAccentAndRisk(_ scheme: ColorScheme) {
        let all = Self.metrics + [Brand.accent] + RiskToneTests.levels.map(\.tone)
        #expect(Set(all.map { rgb($0, scheme) }).count == all.count)
    }
}
