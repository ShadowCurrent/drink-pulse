import Foundation

/// Profile part of an export bundle. Backups written before 2026-11-27 (bundle version 2)
/// may still carry a date of birth; the synthesized decoder ignores keys it does not know,
/// so those backups import unchanged and the bundle version stays 2 (quick 261127-l7y).
/// The settings of the drink list are nil in a file from before plan 0057.
nonisolated struct ProfileRecord: Codable, Equatable {
    var bodyWeightKg: Double
    var biologicalSex: BiologicalSex
    var guidelineChoice: GuidelineChoice
    var weeklyGoalGrams: Double
    var unitSystem: UnitSystem
    var currency: String
    var abvPrecisionPermille: Int
    var alcoholUnit: AlcoholUnit
    /// Every stored value, unknown ones included.
    var hiddenTypes: [String]?
    var templateLayout: String?
    var showsRecent: Bool?
    var modifiedDate: Date?

    init(from profile: UserProfile) {
        bodyWeightKg          = profile.bodyWeightKg
        biologicalSex         = profile.biologicalSex
        guidelineChoice       = profile.guidelineChoice
        weeklyGoalGrams       = profile.weeklyGoalGrams
        unitSystem            = profile.unitSystem
        currency              = profile.currency
        abvPrecisionPermille  = profile.abvStepPermille
        alcoholUnit           = profile.alcoholUnit
        hiddenTypes           = profile.hiddenTypeValues.sorted()
        templateLayout        = profile.templateLayoutRaw
        showsRecent           = profile.showsRecent
        modifiedDate          = profile.modifiedDate
    }

    /// A missing value, or one outside `ImportValidation`'s limits, keeps the profile's current one. An
    /// unknown layout of a later version is stored as it is and works as the default.
    @MainActor
    func apply(to profile: UserProfile) {
        if ImportValidation.bodyWeightsKg.contains(bodyWeightKg) {
            profile.bodyWeightKg = bodyWeightKg
        }
        profile.biologicalSex        = biologicalSex
        profile.guidelineChoice      = guidelineChoice
        if ImportValidation.weeklyGoalsGrams.contains(weeklyGoalGrams) {
            profile.weeklyGoalGrams = weeklyGoalGrams
        }
        profile.unitSystem           = unitSystem
        profile.currency             = currency
        if ImportValidation.abvPrecisionsPermille.contains(abvPrecisionPermille) {
            profile.abvPrecisionPermille = abvPrecisionPermille
        }
        profile.alcoholUnit          = alcoholUnit
        if let hiddenTypes { profile.hiddenTypeValues = Set(hiddenTypes) }
        if let templateLayout { profile.templateLayoutRaw = templateLayout }
        if let showsRecent { profile.showsRecent = showsRecent }
        profile.modifiedDate         = modifiedDate ?? .now
    }
}
