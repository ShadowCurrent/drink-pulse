import Foundation

/// The one percent formatter for every "percent of limit" text in the app (owner decision
/// 2026-12-05, audit S11, variant B). Display only: the exact fraction still decides the risk
/// tier, the gauge fill and every calculation; nothing here feeds back into them.
///
/// Rounding: nearest whole percent, ties to even (`FloatingPointRoundingRule.toNearestOrEven`,
/// the default of Foundation's percent `FormatStyle`), so 12.5 reads 12 and 13.5 reads 14. There
/// is no cap: 150 % reads 150 % (plan 0046, D0046-3). A negative, NaN or infinite fraction reads 0.
///
/// Limit guard (`limitPercent`): the number never contradicts the risk state, which is decided by
/// the shared `RiskLevel.isOverLimit(pct:)` rule. Over the limit reads at least 101; within the
/// limit it never reads above 100; at the limit (within the tolerance, either side) it reads
/// exactly 100. Examples: 99.6 -> 99, 100 -> 100, 100.034 -> 100 (US one beer), 100.3 -> 101,
/// 113.6 -> 114, 0.29 -> 29. The 50 % safe/caution boundary has no such guard.
///
/// The share (`sharePercent`, `shareText`) rounds the same way without the guard: it is not a
/// percentage of a limit (Alcohol-Free Days).
enum DPPercent {

    /// Percent of a limit as a whole number, guarded against the shared over-limit rule.
    nonisolated static func limitPercent(_ fraction: Double) -> Int {
        guard fraction.isFinite, fraction > 0 else { return 0 }
        let rounded = roundedPercent(fraction)
        if RiskLevel.isOverLimit(pct: fraction) { return max(rounded, 101) }
        if isAtLimit(fraction) { return 100 }
        return min(rounded, 99)
    }

    /// `limitPercent` followed by a percent sign, e.g. "114%".
    nonisolated static func limitText(_ fraction: Double) -> String {
        "\(limitPercent(fraction))%"
    }

    /// A share as a whole percent, rounded without the limit guard.
    nonisolated static func sharePercent(_ fraction: Double) -> Int {
        roundedPercent(fraction)
    }

    /// `sharePercent` followed by a percent sign, e.g. "43%".
    nonisolated static func shareText(_ fraction: Double) -> String {
        "\(sharePercent(fraction))%"
    }

    /// The one rounding step: 0 for a non-finite or non-positive fraction; otherwise the fraction
    /// times 100, rounded to nearest-even. An absurd finite value falls back to `Int.max` instead
    /// of trapping.
    private nonisolated static func roundedPercent(_ fraction: Double) -> Int {
        guard fraction.isFinite, fraction > 0 else { return 0 }
        let rounded = (fraction * 100).rounded(.toNearestOrEven)
        return Int(exactly: rounded) ?? Int.max
    }

    /// True when the fraction is at the limit: not over it, and its mirror image around 1.0
    /// (2 minus the fraction) is not over it either, so exactly the band around 1.0 that the
    /// shared rule tolerates counts, on both sides. Written with the shared predicate only, so
    /// the tolerance lives in one place (`RiskLevel`). A sum that is exactly at the limit but
    /// lands a few ulps below 1.0 through floating-point addition therefore still reads 100.
    private nonisolated static func isAtLimit(_ fraction: Double) -> Bool {
        !RiskLevel.isOverLimit(pct: fraction) && !RiskLevel.isOverLimit(pct: 2 - fraction)
    }
}
