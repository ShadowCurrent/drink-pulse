import Foundation

/// What the strength says about a drink with little or no alcohol. Derived from the stored
/// strength, never stored itself. Only `.zero` may be called alcohol-free; `.low` is alcohol.
nonisolated enum LowAlcoholChoice: CaseIterable {
    case zero, low

    /// `nil` for every strength above 0.5 %.
    init?(abv: Double) {
        let key = AlcoholStrength.comparisonKey(abv)
        if key <= 0 {
            self = .zero
        } else if key <= AlcoholStrength.comparisonKey(Self.low.abv) {
            self = .low
        } else {
            return nil
        }
    }

    /// The strength a tap sets. "Less than 0.5%" on a label is logged as its upper limit.
    var abv: Double { self == .zero ? 0 : 0.005 }

    /// "0.0%" or "≤0.5%"
    var label: String {
        let strength = AlcoholStrength.label(abv)
        return self == .zero ? strength : "≤\(strength)"
    }

    var spokenLabel: String {
        switch self {
        case .zero: String(localized: "lowAlcohol.zero.accessibilityLabel")
        case .low: String(localized: "lowAlcohol.low.accessibilityLabel")
        }
    }
}
