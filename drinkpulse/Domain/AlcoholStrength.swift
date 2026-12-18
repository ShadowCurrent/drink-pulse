import Foundation

/// How a stored ABV fraction is shown and compared. The stored value is never rounded; the limit
/// of six decimals of a percent only drops floating-point noise (0.1 + 0.2 is "30.0").
nonisolated enum AlcoholStrength {
    /// The full value in percent with at least one decimal: "5.0", "5.1", "5.25".
    static func percentNumber(_ abv: Double) -> String {
        var text = String(format: "%.6f", abv * 100)
        while text.hasSuffix("0"), !text.hasSuffix(".0") { text.removeLast() }
        return text
    }

    /// `percentNumber` with the percent sign: "5.25%".
    static func label(_ abv: Double) -> String { "\(percentNumber(abv))%" }

    /// Equal for two strengths that differ only by floating-point noise.
    static func comparisonKey(_ abv: Double) -> Double { (abv * 100_000_000).rounded() }
}
