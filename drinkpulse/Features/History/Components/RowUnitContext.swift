import Foundation

struct RowUnitContext: Equatable, Sendable {
    let alcoholUnit: AlcoholUnit
    let guideline: GuidelineChoice
    let unitSystem: UnitSystem

    init(_ profile: UserProfile?) {
        let display = AlcoholDisplay(profile: profile)
        self.alcoholUnit = display.unit
        self.guideline = display.guideline
        self.unitSystem = profile.ifNotRemoved?.unitSystem ?? .metric
    }

    init(alcoholUnit: AlcoholUnit, guideline: GuidelineChoice, unitSystem: UnitSystem) {
        self.alcoholUnit = alcoholUnit
        self.guideline = guideline
        self.unitSystem = unitSystem
    }

    var density: Double { alcoholUnit.density(for: guideline) }
}
