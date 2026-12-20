import Foundation

/// The memory behind the "Low or No Alcohol" capsules: the strength a second tap brings back. The
/// forms own it, so it survives a type change, which rebuilds the serving section. Which capsule
/// is on is not stored here; `LowAlcoholChoice` derives it from the strength.
struct LowAlcoholToggle: Equatable {
    /// The last strength above 0.5 %; `nil` when the form started at 0.5 % or less.
    private(set) var lastNormalABV: Double?

    init(lastNormalABV: Double? = nil) {
        self.lastNormalABV = lastNormalABV
    }

    /// Call with the old strength before every strength the user picks. A change of the precision
    /// setting is not a pick, so it keeps the memory.
    mutating func record(_ abv: Double) {
        if LowAlcoholChoice(abv: abv) == nil { lastNormalABV = abv }
    }

    /// The strength after a tap on `choice`: 0 or 0.5 %, or for the capsule that is on, the last
    /// normal strength or else the default of the type.
    func strength(
        tapping choice: LowAlcoholChoice, current: Double, values: [Double], defaultABV: Double
    ) -> Double {
        guard LowAlcoholChoice(abv: current) == choice else {
            return DrinkServingOptions.nearest(choice.abv, in: values)
        }
        // Only normal strengths, so a second tap always turns the capsule off.
        return DrinkServingOptions.nearest(
            lastNormalABV ?? defaultABV, in: values.filter { LowAlcoholChoice(abv: $0) == nil })
    }

    /// How a drink with little or no alcohol counts; `nil` for every other strength.
    static func caption(abv: Double) -> String? {
        switch LowAlcoholChoice(abv: abv) {
        case .zero: String(localized: "addDrink.lowAlcohol.zero.caption")
        case .low: String(format: String(localized: "addDrink.lowAlcohol.low.caption"), AlcoholStrength.label(abv))
        case nil: nil
        }
    }
}
