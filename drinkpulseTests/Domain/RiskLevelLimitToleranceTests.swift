import Foundation
import Testing
@testable import drinkpulse

/// Owner hand-verification table for the upper-limit tolerance (owner decision 2026-12-05).
/// Each row builds real `ConsumptionEvent`s, sums them the production way (array order) in the
/// row's unit mode, divides by the production guideline limit, and pins the percent and the level.
@MainActor
@Suite struct RiskLevelLimitToleranceTests {

    // MARK: - Table value types

    nonisolated struct Portion: Sendable {
        let ml: Double
        let abv: Double
        var quantity: Int = 1
    }

    nonisolated enum Period: Sendable { case daily, weekly }

    nonisolated struct Case: Sendable, CustomTestStringConvertible {
        let name: String
        let guideline: GuidelineChoice
        let sex: BiologicalSex
        let period: Period
        let unit: AlcoholUnit
        let portions: [Portion]
        let expectedPercent: Double
        let level: RiskLevel

        var testDescription: String { name }
    }

    // MARK: - Portion helpers

    private nonisolated static let flOz = 29.5735295625
    private nonisolated static let beer355 = Portion(ml: 355, abv: 0.05)
    private nonisolated static let wine5oz = Portion(ml: 5 * flOz, abv: 0.12)
    private nonisolated static let spirit1_5oz = Portion(ml: 1.5 * flOz, abv: 0.40)

    private nonisolated static func times(_ n: Int, _ portion: Portion) -> [Portion] {
        Array(repeating: portion, count: n)
    }

    private nonisolated static func row(
        _ name: String, _ guideline: GuidelineChoice, _ sex: BiologicalSex, _ period: Period,
        unit: AlcoholUnit = .standardDrinks, _ portions: [Portion], percent: Double, _ level: RiskLevel
    ) -> Case {
        Case(name: name, guideline: guideline, sex: sex, period: period, unit: unit,
             portions: portions, expectedPercent: percent, level: level)
    }

    // MARK: - The 34 rows

    nonisolated static let cases: [Case] = [
        row("01 US F daily 1 beer", .us, .female, .daily, times(1, beer355), percent: 100.033929, .caution),
        row("02 US F daily 12 fl oz beer", .us, .female, .daily,
            [Portion(ml: 12 * flOz, abv: 0.05)], percent: 100.000778, .caution),
        row("03 US F daily wine 5 fl oz", .us, .female, .daily, [wine5oz], percent: 100.000778, .caution),
        row("04 US F daily spirit 1.5 fl oz", .us, .female, .daily, [spirit1_5oz], percent: 100.000778, .caution),
        row("05 US M daily 2 beers as 2 events", .us, .male, .daily, times(2, beer355), percent: 100.033929, .caution),
        row("06 US M daily 2 beers as quantity 2", .us, .male, .daily,
            [Portion(ml: 355, abv: 0.05, quantity: 2)], percent: 100.033929, .caution),
        row("07 US F weekly 7 beers", .us, .female, .weekly, times(7, beer355), percent: 100.033929, .caution),
        row("08 US M weekly 14 beers", .us, .male, .weekly, times(14, beer355), percent: 100.033929, .caution),
        row("09 US M weekly 14 mixed drinks", .us, .male, .weekly,
            times(5, beer355) + times(5, wine5oz) + times(4, spirit1_5oz), percent: 100.012617, .caution),
        row("10 CA F daily 2 beers", .ca, .female, .daily,
            times(2, Portion(ml: 341, abv: 0.05)), percent: 100.018216, .caution),
        row("11 CA M daily 3 beers", .ca, .male, .daily,
            times(3, Portion(ml: 341, abv: 0.05)), percent: 100.018216, .caution),
        row("12 CA F weekly 10 beers", .ca, .female, .weekly,
            times(10, Portion(ml: 341, abv: 0.05)), percent: 100.018216, .caution),
        row("13 CA M weekly 15 beers", .ca, .male, .weekly,
            times(15, Portion(ml: 341, abv: 0.05)), percent: 100.018216, .caution),
        row("14 CA F daily 2 wines", .ca, .female, .daily,
            times(2, Portion(ml: 142, abv: 0.12)), percent: 99.959554, .caution),
        // KNOWN EXCEPTION: two official 43 ml spirit servings at 40 percent are 100.898 percent of
        // the CA female daily limit and stay exceeded. The owner keeps the official 43 ml serving;
        // documented, not fixed (owner decision 2026-12-05).
        row("15 CA F daily 2 spirits at 43 ml (known exception)", .ca, .female, .daily,
            times(2, Portion(ml: 43, abv: 0.40)), percent: 100.898141, .exceeded),
        row("16 WHO M daily 1 beer", .who, .male, .daily, [Portion(ml: 500, abv: 0.05)], percent: 100, .caution),
        row("17 WHO F daily 2 small beers", .who, .female, .daily,
            times(2, Portion(ml: 125, abv: 0.05)), percent: 100, .caution),
        row("18 WHO M weekly 5 beers", .who, .male, .weekly,
            times(5, Portion(ml: 500, abv: 0.05)), percent: 100, .caution),
        row("19 WHO M weekly 10 half-beers", .who, .male, .weekly,
            times(10, Portion(ml: 250, abv: 0.05)), percent: 100, .caution),
        row("20 WHO M weekly 5 beers in grams mode", .who, .male, .weekly, unit: .grams,
            times(5, Portion(ml: 500, abv: 0.05)), percent: 98.625, .caution),
        row("21 DE M daily 2 beers", .de, .male, .daily,
            times(2, Portion(ml: 300, abv: 0.05)), percent: 100, .caution),
        row("22 AU M daily 4 beers", .au, .male, .daily,
            times(4, Portion(ml: 250, abv: 0.05)), percent: 100, .caution),
        row("23 UK weekly 14 units of spirit", .uk, .male, .weekly,
            times(14, Portion(ml: 25, abv: 0.40)), percent: 100, .caution),
        row("24 UK weekly 8 wines", .uk, .male, .weekly,
            times(8, Portion(ml: 175, abv: 0.08)), percent: 80, .caution),
        row("25 UK weekly 28 small beers", .uk, .male, .weekly,
            times(28, Portion(ml: 125, abv: 0.04)), percent: 100, .caution),
        row("26 OVER US F daily plus 1 ml", .us, .female, .daily,
            [Portion(ml: 356, abv: 0.05)], percent: 100.315714, .exceeded),
        row("27 OVER US F daily stronger beer", .us, .female, .daily,
            [Portion(ml: 355, abv: 0.051)], percent: 102.034607, .exceeded),
        row("28 OVER WHO F daily plus 1 ml", .who, .female, .daily,
            [Portion(ml: 251, abv: 0.05)], percent: 100.4, .exceeded),
        // ACCEPTED COMPROMISE A: one real extra millilitre on a large weekly total (100.04 percent)
        // hides inside the tolerance and reads as at the limit (owner decision 2026-12-05).
        row("29 COMPROMISE WHO M weekly 5 beers plus 1 ml", .who, .male, .weekly,
            times(4, Portion(ml: 500, abv: 0.05)) + [Portion(ml: 501, abv: 0.05)],
            percent: 100.04, .caution),
        row("30 OVER US M weekly 14 beers plus 1 ml", .us, .male, .weekly,
            times(13, beer355) + [Portion(ml: 356, abv: 0.05)], percent: 100.054056, .exceeded),
        // ACCEPTED COMPROMISE B: CA male weekly 15 beers plus 1 ml (100.038 percent) reads as at
        // the limit (owner decision 2026-12-05).
        row("31 COMPROMISE CA M weekly 15 beers plus 1 ml", .ca, .male, .weekly,
            times(14, Portion(ml: 341, abv: 0.05)) + [Portion(ml: 342, abv: 0.05)],
            percent: 100.037770, .caution),
        row("32 OVER UK weekly 14 units plus 1 ml", .uk, .male, .weekly,
            times(13, Portion(ml: 25, abv: 0.40)) + [Portion(ml: 26, abv: 0.40)],
            percent: 100.285714, .exceeded),
        row("33 50 percent side US M daily 1 beer", .us, .male, .daily, times(1, beer355),
            percent: 50.016964, .caution),
        row("34 50 percent WHO M daily 1 half-beer", .who, .male, .daily,
            [Portion(ml: 250, abv: 0.05)], percent: 50, .caution)
    ]

    // MARK: - Production-path percent

    /// Sums the events in array order in the row's unit mode and divides by the production limit.
    static func percent(of testCase: Case) -> Double {
        let density = testCase.unit.density(for: testCase.guideline)
        let grams = testCase.portions
            .map { ConsumptionEvent(volumeMl: $0.ml, abv: $0.abv, quantity: $0.quantity,
                                    category: .beer, icon: "🍺") }
            .reduce(0.0) { $0 + $1.alcoholGrams(density: density) }
        let limits = testCase.guideline.limits(for: testCase.sex)
        let limit = testCase.period == .daily ? limits.dailyGrams : limits.weeklyGrams
        return grams / limit
    }

    // MARK: - Tests

    @Test(arguments: cases)
    func level_matchesOwnerPinnedLevel(_ testCase: Case) {
        #expect(RiskLevel.from(pct: Self.percent(of: testCase)) == testCase.level)
    }

    @Test(arguments: cases)
    func percent_matchesOwnerTable(_ testCase: Case) {
        #expect(abs(Self.percent(of: testCase) * 100 - testCase.expectedPercent) < 0.000001)
    }

    @Test(arguments: cases)
    func isOverLimit_agreesWithExceeded(_ testCase: Case) {
        let pct = Self.percent(of: testCase)
        #expect(RiskLevel.isOverLimit(pct: pct) == (RiskLevel.from(pct: pct) == .exceeded))
    }

    @Test func table_hasThirtyFourDistinctCases() {
        #expect(Self.cases.count == 34)
        #expect(Set(Self.cases.map(\.name)).count == 34)
    }
}
