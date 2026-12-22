import Foundation

/// Limits for values read from a file. They keep out what the app cannot use (an amount that is
/// not finite or does not fit an `Int`), and are far wider than what the forms offer.
nonisolated enum ImportValidation {
    /// 100 litres: files from before `quantity` existed hold several drinks in one volume.
    static let maxVolumeMl: Double = 100_000
    static let quantities = 1...1000
    static let bodyWeightsKg: ClosedRange<Double> = 0...1000
    static let weeklyGoalsGrams: ClosedRange<Double> = 0...10_000
    /// The two steps in Settings. A step of 0 would trap when the strength wheel is built.
    static let abvPrecisionsPermille: Set<Int> = [1, 5]

    /// NaN fails both comparisons and infinity the second.
    static func isValidVolume(_ ml: Double) -> Bool { ml > 0 && ml <= maxVolumeMl }

    static func isValidStrength(_ abv: Double) -> Bool { (0...1).contains(abv) }
}
