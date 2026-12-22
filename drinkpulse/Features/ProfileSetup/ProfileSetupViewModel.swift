import Foundation
import SwiftData

@MainActor @Observable
final class ProfileSetupViewModel {
    enum SaveResult: Equatable { case saved, alreadyExists, failed }

    var sex: BiologicalSex?
    var guideline: GuidelineChoice = .who
    var unitSystem: UnitSystem = .metric
    var alcoholUnit: AlcoholUnit = .standardDrinks
    private(set) var saveFailed = false

    init(locale: Locale = .current) {}

    var canSave: Bool { true }

    func thresholdText(for choice: GuidelineChoice) -> String? {
        choice.thresholdSummary(for: sex ?? .male)
    }

    func save(
        in context: ModelContext, save: (ModelContext) throws -> Void = { try $0.save() }
    ) -> SaveResult { .failed }
}
