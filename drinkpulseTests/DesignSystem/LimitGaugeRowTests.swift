import Testing
@testable import drinkpulse

/// Limit gauge fraction (plan 0046, D0046-5; Review focus 2): a profile without a daily limit
/// must not divide by zero.
@Suite struct LimitGaugeRowTests {

    @Test func test_fraction_isZero_whenLimitIsZero() {
        #expect(LimitGaugeRow.fraction(consumed: 20, limit: 0) == 0)
    }

    @Test func test_fraction_exceedsOne_whenOverLimit() {
        #expect(LimitGaugeRow.fraction(consumed: 30, limit: 20) == 1.5)
    }

    @Test func test_fraction_isRatio_underLimit() {
        #expect(LimitGaugeRow.fraction(consumed: 10, limit: 20) == 0.5)
    }

    // MARK: - Over-limit line (RiskLevel.isOverLimit, limit tolerance)

    /// One US drink (355 ml at 5 %, 14.00475 g) at a 14 g limit shows no over-limit line.
    @Test func test_isOverLimit_isFalse_forOneNominalUSDrink() {
        #expect(!LimitGaugeRow.isOverLimit(consumed: 14.00475, limit: 14))
    }

    /// 356 ml (14.0442 g, 100.316 %) is a real overage.
    @Test func test_isOverLimit_isTrue_forOneMillilitreOver() {
        #expect(LimitGaugeRow.isOverLimit(consumed: 14.0442, limit: 14))
    }

    @Test func test_isOverLimit_isFalse_whenThereIsNoLimit() {
        #expect(!LimitGaugeRow.isOverLimit(consumed: 20, limit: 0))
    }

    @Test(arguments: [(10.0, 20.0), (20.0, 20.0), (14.00475, 14.0), (14.0442, 14.0), (30.0, 20.0)])
    func test_isOverLimit_agreesWithRiskLevel(_ pair: (Double, Double)) {
        let fraction = LimitGaugeRow.fraction(consumed: pair.0, limit: pair.1)
        #expect(LimitGaugeRow.isOverLimit(consumed: pair.0, limit: pair.1)
                == (RiskLevel.from(pct: fraction) == .exceeded))
    }

    // MARK: - VoiceOver value (catalog-backed, wording unchanged)

    @Test func test_spokenValue_composesConsumedLimitUnitAndPercent() {
        let value = LimitGaugeRow.spokenValue(consumed: "1.7", limit: "2.0", unitLabel: "std", fraction: 0.5)
        #expect(value == "1.7 of 2.0 std, 50 percent")
    }

    @Test func test_spokenValue_reportsPercentAboveHundred_whenOverLimit() {
        let value = LimitGaugeRow.spokenValue(consumed: "3.0", limit: "2.0", unitLabel: "std", fraction: 1.5)
        #expect(value.hasSuffix("150 percent"))
    }

    @Test func test_spokenValue_reportsZeroPercent_whenThereIsNoLimit() {
        let fraction = LimitGaugeRow.fraction(consumed: 20, limit: 0)
        let value = LimitGaugeRow.spokenValue(consumed: "2.0", limit: "0.0", unitLabel: "std", fraction: fraction)
        #expect(value.hasSuffix("0 percent"))
    }

    @Test func test_spokenValue_roundsPercentUp_whenFractionIsAboveTheHalf() {
        let value = LimitGaugeRow.spokenValue(consumed: "2.3", limit: "2.0", unitLabel: "std", fraction: 1.136)
        #expect(value == "2.3 of 2.0 std, 114 percent")
    }

    @Test func test_spokenValue_staysBelowHundred_justUnderTheLimit() {
        let value = LimitGaugeRow.spokenValue(consumed: "2.0", limit: "2.0", unitLabel: "std", fraction: 0.996)
        #expect(value.hasSuffix("99 percent"))
    }

    @Test func test_spokenValue_readsHundred_atTheLimitWithinTolerance() {
        let value = LimitGaugeRow.spokenValue(consumed: "1.0", limit: "1.0", unitLabel: "std", fraction: 1.00034)
        #expect(value.hasSuffix("100 percent"))
    }

    @Test func test_spokenValue_readsAboveHundred_justOverTheLimit() {
        let value = LimitGaugeRow.spokenValue(consumed: "1.0", limit: "1.0", unitLabel: "std", fraction: 1.0006)
        #expect(value.hasSuffix("101 percent"))
    }
}
