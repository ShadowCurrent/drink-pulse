import Testing
@testable import drinkpulse

/// The one percent rule (owner decision 2026-12-05, audit S11, variant B): nearest whole percent,
/// ties to even, guarded by the shared `RiskLevel.isOverLimit(pct:)` for limit percentages.
@Suite struct DPPercentTests {

    // MARK: - Limit percent (guarded)

    @Test(arguments: [
        (0.29, 29),      // old cut-off gave 28 (0.29 * 100 = 28.999999999999996)
        (0.125, 12),     // tie to even
        (0.135, 14),     // 13.5 ties to even 14
        (0.995, 99),     // nearest-even alone would give 100; not at the limit, so 99
        (0.996, 99),
        (0.9994, 99),    // just outside the at-limit band
        (0.9996, 100),   // inside the band
        (1.0, 100),
        (1.00034, 100),  // US one beer, 100.034 %
        (1.0004, 100),
        (1.0006, 101),   // over the limit
        (1.003, 101),
        (1.136, 114),
        (1.5, 150),      // not capped (plan 0046, D0046-3)
        (2.5, 250),
        (0.5, 50),
    ])
    func test_limitPercent_roundsToNearest_atTheOwnerBoundaries(_ fraction: Double, _ expected: Int) {
        #expect(DPPercent.limitPercent(fraction) == expected)
    }

    @Test(arguments: [0.0, -0.3, -1.0, Double.nan, Double.infinity, -Double.infinity])
    func test_limitPercent_isZero_forNegativeAndNonFiniteInput(_ fraction: Double) {
        #expect(DPPercent.limitPercent(fraction) == 0)
        #expect(DPPercent.limitText(fraction) == "0%")
    }

    @Test func test_limitPercent_doesNotTrap_forAbsurdlyLargeFraction() {
        #expect(DPPercent.limitPercent(1e300) > 100)
    }

    /// Owner invariant: the shown number is above 100 exactly when the Domain rule says over.
    @Test func test_limitPercent_neverReadsHundredOrLess_whenOverTheLimit() {
        for fraction in sweep() where RiskLevel.isOverLimit(pct: fraction) {
            #expect(DPPercent.limitPercent(fraction) >= 101, "fraction \(fraction)")
        }
    }

    @Test func test_limitPercent_neverReadsAboveHundred_whenWithinTheLimit() {
        for fraction in sweep() where !RiskLevel.isOverLimit(pct: fraction) {
            #expect(DPPercent.limitPercent(fraction) <= 100, "fraction \(fraction)")
        }
    }

    @Test func test_limitPercent_readsHundred_withinTheToleranceBand() {
        var fraction = 0.9996
        while fraction <= 1.0004 {
            #expect(DPPercent.limitPercent(fraction) == 100, "fraction \(fraction)")
            fraction += 0.00001
        }
    }

    // MARK: - Text agrees with the Int

    @Test func test_limitText_matchesLimitPercent() {
        #expect(DPPercent.limitText(1.136) == "114%")
        #expect(DPPercent.limitText(0) == "0%")
        for fraction in sweep() {
            #expect(DPPercent.limitText(fraction) == "\(DPPercent.limitPercent(fraction))%",
                    "fraction \(fraction)")
        }
    }

    @Test func test_shareText_matchesSharePercent() {
        for fraction in sweep() {
            #expect(DPPercent.shareText(fraction) == "\(DPPercent.sharePercent(fraction))%",
                    "fraction \(fraction)")
        }
    }

    // MARK: - Share (no guard)

    @Test(arguments: [
        (0.996, 100), (0.29, 29), (0.125, 12), (0.135, 14), (3.0 / 7.0, 43),
        (1.0, 100), (0.0, 0), (-0.2, 0), (Double.nan, 0),
    ])
    func test_sharePercent_hasNoGuard(_ fraction: Double, _ expected: Int) {
        #expect(DPPercent.sharePercent(fraction) == expected)
    }

    @Test func test_limitAndShare_differ_justUnderTheLimit() {
        #expect(DPPercent.limitPercent(0.996) == 99)
        #expect(DPPercent.sharePercent(0.996) == 100)
    }

    // MARK: - Helpers

    /// Fractions from 0 to 3 in steps of 0.0001, plus the exact boundary neighbours.
    private func sweep() -> [Double] {
        var values = (0...30_000).map { Double($0) / 10_000 }
        let edge = 1.0005
        values += [Double(1.0).nextDown, 1.0, Double(1.0).nextUp, edge, edge.nextUp, edge.nextDown, 0.9995]
        return values
    }
}
