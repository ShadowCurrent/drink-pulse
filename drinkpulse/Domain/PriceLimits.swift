import Foundation

/// The prices the forms and the import accept. The upper bound leaves room for currencies with
/// large amounts and keeps the spend total finite.
nonisolated enum PriceLimits {
    static let accepted: ClosedRange<Double> = 0...1_000_000_000

    /// Whether there is a price and it is outside the limits.
    static func isUnusable(_ price: Double?) -> Bool {
        price.map { !accepted.contains($0) } ?? false
    }
}
