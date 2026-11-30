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
}
