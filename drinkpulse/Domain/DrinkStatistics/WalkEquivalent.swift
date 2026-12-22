import Foundation

/// Calories from alcohol as walking time (plan 0053, rule 12).
nonisolated struct WalkEquivalent: Equatable, Sendable {
    nonisolated enum Duration: Equatable, Sendable {
        case minutes(Int)
        case hours(Double)
    }

    let kcal: Double
    let hours: Double
    let duration: Duration
    let minutesPerDay: Int

    /// Walking 2.8 to 3.4 mph on level ground, 2024 Adult Compendium of Physical Activities, code
    /// 17190. One MET is about 1 kcal per kg of body weight per hour.
    static let walkingMET = 3.8
    static let referenceWeightKg: Double = 70
    private static let kcalPerGram: Double = 7

    /// `days` are the days the time is spread over.
    init?(pureMl: Double, weightKg: Double = referenceWeightKg, days: Int) {
        guard pureMl > 0, pureMl.isFinite, weightKg > 0, days > 0 else { return nil }
        kcal = pureMl * AlcoholUnit.physicalDensityGramsPerMl * Self.kcalPerGram
        hours = kcal / (Self.walkingMET * weightKg)
        duration = Self.rounded(hours)
        minutesPerDay = max(Int(saturating: (hours * 60 / Double(days)).rounded()), 1)
    }

    /// Nearest 5 minutes (at least 5) below an hour, nearest half hour below 10 hours, then whole
    /// hours.
    private static func rounded(_ hours: Double) -> Duration {
        let minutes = max((hours * 60 / 5).rounded() * 5, 5)
        if minutes < 60 { return .minutes(Int(minutes)) }
        let halfHours = (hours * 2).rounded() / 2
        return .hours(halfHours < 10 ? halfHours : hours.rounded())
    }
}
