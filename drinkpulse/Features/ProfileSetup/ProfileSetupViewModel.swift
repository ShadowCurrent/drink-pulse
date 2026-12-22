import Foundation
import SwiftData
import OSLog

/// State of the profile sheet (15 D-18). It adds a profile only when none exists: a restore or an
/// import can add one while the sheet is open, and that one stays (15 D-15).
@MainActor @Observable
final class ProfileSetupViewModel {
    enum SaveResult: Equatable {
        case saved
        /// A profile was there already. Nothing was changed.
        case alreadyExists
        /// Nothing was added. The choices stay, so the user can try again.
        case failed
    }

    /// Nothing is preselected: no limit may come from an assumed sex.
    var sex: BiologicalSex?
    var guideline: GuidelineChoice = .who
    var unitSystem: UnitSystem
    var alcoholUnit: AlcoholUnit = .standardDrinks
    private(set) var saveFailed = false

    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "ProfileSetup")

    init(locale: Locale = .current) {
        unitSystem = OnboardingViewModel.unitSystem(for: locale)
    }

    var canSave: Bool { sex != nil }

    /// The limits of a guideline for the chosen sex; nil before a choice.
    func thresholdText(for choice: GuidelineChoice) -> String? {
        sex.map { choice.thresholdSummary(for: $0) }
    }

    func save(
        in context: ModelContext, save: (ModelContext) throws -> Void = { try $0.save() }
    ) -> SaveResult {
        guard let sex else { return .failed }
        saveFailed = false
        do {
            // Flush earlier unsaved edits, so that a rollback below reverts only the new profile.
            if context.hasChanges { try save(context) }
        } catch {
            // No rollback: those edits belong to the user and stay pending.
            return failed("before the insert", error)
        }
        do {
            guard try context.fetchCount(FetchDescriptor<UserProfile>()) == 0 else { return .alreadyExists }
            context.insert(UserProfile(
                biologicalSex: sex, guidelineChoice: guideline, unitSystem: unitSystem, alcoholUnit: alcoholUnit
            ))
            try save(context)
            return .saved
        } catch {
            context.rollback()
            return failed("rolled back", error)
        }
    }

    /// Logs the error type only: the choices are health data.
    private func failed(_ step: StaticString, _ error: any Error) -> SaveResult {
        Self.logger.error("Profile save failed, \(step): \(String(describing: type(of: error)), privacy: .public)")
        saveFailed = true
        return .failed
    }
}
