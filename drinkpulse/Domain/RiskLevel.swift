import Foundation

/// Classifies a consumption-to-limit ratio (`pct`, 1.0 = exactly at the limit).
nonisolated enum RiskLevel: Sendable {
    case safe
    case caution
    case exceeded

    /// Relative tolerance on the UPPER limit threshold only (owner decision 2026-12-05).
    ///
    /// US and CA standard drinks use the physical density 0.789, so one nominal drink is not
    /// exact: 355 ml at 5 % is 100.034 % of the US 14 g drink, 341 ml at 5 % is 100.018 % of the
    /// CA 13.45 g drink. Without a tolerance a user who logs exactly one nominal serving at a
    /// one-drink limit would read "over the limit". The tolerance changes classification only;
    /// displayed grams and percent figures are never adjusted. The 0.5 threshold has none.
    static let limitTolerance = 0.0005

    /// True when `pct` is above the limit by more than the tolerance. The single definition of
    /// the upper threshold; every over-the-limit decision goes through it. NaN is not over.
    static func isOverLimit(pct: Double) -> Bool {
        pct > 1.0 + limitTolerance
    }

    static func from(pct: Double) -> RiskLevel {
        if pct < 0.5  { return .safe }
        if isOverLimit(pct: pct) { return .exceeded }
        return .caution
    }
}
