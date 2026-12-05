import Testing
@testable import drinkpulse

/// The hero trend band and text (audit M7, D-01): icon and number come from one decision.
@Suite struct InsightsTrendTests {

    private func change(_ fraction: Double) -> InsightsTrend {
        .change(fraction: fraction, previousGrams: 10)
    }

    @Test(arguments: [0.01, -0.01, 0.0, 0.004, -0.0099])
    func test_change_insideBand_readsZeroPercentWithEqualSymbol(_ fraction: Double) {
        let trend = change(fraction)
        #expect(trend.symbolName == "equal")
        #expect(trend.percentText == "0%")
    }

    @Test func test_change_justAboveBand_isUpArrowWithOnePercent() {
        let trend = change(0.0101)
        #expect(trend.symbolName == "arrow.up.right")
        #expect(trend.percentText == "1%")
    }

    @Test func test_change_justBelowBand_isDownArrowWithMinusOnePercent() {
        let trend = change(-0.011)
        #expect(trend.symbolName == "arrow.down.right")
        #expect(trend.percentText == "-1%")
    }

    @Test(arguments: [
        (0.12, "12%"),
        (0.125, "13%"),     // ties away from zero (`.rounded()`), unchanged behaviour
        (2.0, "200%"),
        (-0.03, "-3%"),
        (-0.5, "-50%"),
    ])
    func test_change_outsideBand_keepsNearestWholePercentWithSign(_ fraction: Double, _ expected: String) {
        #expect(change(fraction).percentText == expected)
    }

    @Test func test_change_positiveOutsideBand_usesUpArrow() {
        #expect(change(0.12).symbolName == "arrow.up.right")
    }

    @Test func test_change_negativeOutsideBand_usesDownArrow() {
        #expect(change(-0.03).symbolName == "arrow.down.right")
    }

    @Test func test_change_pathologicalRatio_doesNotTrap() {
        let text = change(1e300).percentText
        #expect(text?.hasSuffix("%") == true)
    }

    @Test func test_change_infiniteRatio_doesNotTrap() {
        let text = change(.infinity).percentText
        #expect(text?.hasSuffix("%") == true)
    }

    @Test func test_noPreviousDrinks_hasNoSymbolAndNoPercent() {
        #expect(InsightsTrend.noPreviousDrinks.symbolName == nil)
        #expect(InsightsTrend.noPreviousDrinks.percentText == nil)
    }
}
