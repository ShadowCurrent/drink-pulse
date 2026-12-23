import Foundation

/// The one rule for how the app shows an amount of alcohol: the unit, the density behind the
/// amount, and the label.
///
/// With a profile, it follows the profile's unit and guideline. Without one, amounts are grams of
/// pure alcohol at density 0.789, because every other unit depends on a guideline the user has not
/// chosen (15 D-17).
nonisolated struct AlcoholDisplay: Sendable, Equatable {
    let unit: AlcoholUnit
    let guideline: GuidelineChoice

    init(unit: AlcoholUnit, guideline: GuidelineChoice) {
        self.unit = unit
        self.guideline = guideline
    }

    @MainActor init(profile: UserProfile?) {
        if let profile = profile.ifNotRemoved {
            self.init(unit: profile.alcoholUnit, guideline: profile.guidelineChoice)
        } else {
            // The type needs a guideline; in grams it changes nothing.
            self.init(unit: .grams, guideline: .who)
        }
    }

    var density: Double { unit.density(for: guideline) }

    func formattedValue(_ grams: Double) -> String { unit.formattedValue(grams, guideline: guideline) }

    var unitLabel: String { unit.unitLabel(for: guideline) }
}
