import Foundation

nonisolated struct AlcoholDisplay: Sendable, Equatable {
    let unit: AlcoholUnit
    let guideline: GuidelineChoice

    init(unit: AlcoholUnit, guideline: GuidelineChoice) {
        self.unit = unit
        self.guideline = guideline
    }

    @MainActor init(profile: UserProfile?) {
        self.init(unit: profile?.alcoholUnit ?? .standardDrinks, guideline: profile?.guidelineChoice ?? .who)
    }

    var density: Double { unit.density(for: guideline) }

    func formattedValue(_ grams: Double) -> String { unit.formattedValue(grams, guideline: guideline) }

    var unitLabel: String { unit.unitLabel(for: guideline) }
}
