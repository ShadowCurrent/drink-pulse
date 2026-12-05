import Testing
@testable import drinkpulse

struct RiskLevelTests {

    // MARK: - .safe region (pct < 0.5)

    @Test func from_pct_zero_isSafe() {
        #expect(RiskLevel.from(pct: 0.0) == .safe)
    }

    @Test func from_pct_negative_isSafe() {
        #expect(RiskLevel.from(pct: -1.0) == .safe)
    }

    @Test func from_pct_belowBoundary_isSafe() {
        #expect(RiskLevel.from(pct: 0.499) == .safe)
    }

    // MARK: - .caution region (0.5 ≤ pct ≤ 1.0 + tolerance)

    @Test func from_pct_exactlyLowerBoundary_isCaution() {
        #expect(RiskLevel.from(pct: 0.5) == .caution)
    }

    @Test func from_pct_midRange_isCaution() {
        #expect(RiskLevel.from(pct: 0.75) == .caution)
    }

    @Test func from_pct_exactlyUpperBoundary_isCaution() {
        #expect(RiskLevel.from(pct: 1.0) == .caution)
    }

    // MARK: - .exceeded region (pct > 1.0 + tolerance)

    @Test func from_pct_justAboveUpperBoundary_isExceeded() {
        #expect(RiskLevel.from(pct: 1.001) == .exceeded)
    }

    @Test func from_pct_largeValue_isExceeded() {
        #expect(RiskLevel.from(pct: 5.0) == .exceeded)
    }

    // MARK: - Limit tolerance (owner decision 2026-12-05)

    private var edge: Double { 1.0 + RiskLevel.limitTolerance }

    @Test func limitTolerance_isHalfPerMille() {
        #expect(RiskLevel.limitTolerance == 0.0005)
    }

    @Test func from_pct_atToleranceEdge_isCaution() {
        #expect(RiskLevel.from(pct: edge) == .caution)
        #expect(RiskLevel.from(pct: edge.nextDown) == .caution)
    }

    @Test func from_pct_nextValueAboveToleranceEdge_isExceeded() {
        #expect(RiskLevel.from(pct: edge.nextUp) == .exceeded)
    }

    @Test func isOverLimit_exactlyOne_isFalse() {
        #expect(!RiskLevel.isOverLimit(pct: 1.0))
    }

    @Test func from_pct_lowerThreshold_hasNoTolerance() {
        #expect(RiskLevel.from(pct: 0.5.nextDown) == .safe)
        #expect(RiskLevel.from(pct: 0.5 - RiskLevel.limitTolerance) == .safe)
        #expect(RiskLevel.from(pct: 0.5) == .caution)
    }

    @Test(arguments: [0.0, 0.49, 0.5, 1.0, 1.0 + RiskLevel.limitTolerance,
                      (1.0 + RiskLevel.limitTolerance).nextUp, 5.0])
    func isOverLimit_agreesWithFrom(_ pct: Double) {
        #expect(RiskLevel.isOverLimit(pct: pct) == (RiskLevel.from(pct: pct) == .exceeded))
    }
}
