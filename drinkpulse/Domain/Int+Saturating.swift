import Foundation

extension Int {
    /// Drops the fraction like `Int(_:)`, but never traps: 0 for NaN and infinity, and the nearest
    /// bound for a value outside the range of `Int`. For amounts from the store, where an old import
    /// may have left a value that no form allows.
    nonisolated init(saturating value: Double) {
        guard value.isFinite else {
            self = 0
            return
        }
        self = Int(exactly: value.rounded(.towardZero)) ?? (value < 0 ? .min : .max)
    }
}
