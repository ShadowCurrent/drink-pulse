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

    /// 1900-01-01 00:00 UTC. A year like 26 would make Insights walk every day since then.
    private static let earliestDate = Date(timeIntervalSince1970: -2_208_988_800)
    /// The forms allow no future date; one day covers files written in another time zone.
    private static let futureTolerance: TimeInterval = 86_400

    static func isValidDate(_ date: Date, now: Date = .now) -> Bool {
        date >= earliestDate && date <= now.addingTimeInterval(futureTolerance)
    }

    /// NaN fails both comparisons and infinity the second.
    static func isValidVolume(_ ml: Double) -> Bool { ml > 0 && ml <= maxVolumeMl }

    static func isValidStrength(_ abv: Double) -> Bool { (0...1).contains(abv) }
}
