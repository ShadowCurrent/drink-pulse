import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// The profile sheet (15 D-18): one profile with the choices, never a second one, and no lost edits
/// when a save fails.
@MainActor
@Suite struct ProfileSetupViewModelTests {
    private struct SaveError: Error {}

    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        container.mainContext.autosaveEnabled = false
    }

    private func profiles() throws -> [UserProfile] { try context.fetch(FetchDescriptor<UserProfile>()) }

    private func filledModel() -> ProfileSetupViewModel {
        let vm = ProfileSetupViewModel()
        vm.sex = .female
        vm.guideline = .de
        vm.unitSystem = .imperial
        vm.alcoholUnit = .grams
        return vm
    }

    @Test func canSave_isFalse_untilASexIsChosen() {
        let vm = ProfileSetupViewModel()
        #expect(vm.sex == nil)
        #expect(!vm.canSave)
        vm.sex = .male
        #expect(vm.canSave)
    }

    @Test func save_withoutASex_addsNoProfile() throws {
        #expect(ProfileSetupViewModel().save(in: context) == .failed)
        #expect(try profiles().isEmpty)
    }

    @Test func save_insertsOneProfile_withTheChoices() throws {
        let vm = filledModel()
        #expect(vm.save(in: context) == .saved)
        #expect(!vm.saveFailed)
        #expect(!context.hasChanges)
        let saved = try profiles()
        #expect(saved.count == 1)
        let profile = try #require(saved.first)
        #expect(profile.biologicalSex == .female)
        #expect(profile.guidelineChoice == .de)
        #expect(profile.unitSystem == .imperial)
        #expect(profile.alcoholUnit == .grams)
        let defaults = UserProfile()
        #expect(profile.bodyWeightKg == defaults.bodyWeightKg)
        #expect(profile.weeklyGoalGrams == defaults.weeklyGoalGrams)
        #expect(profile.currency == defaults.currency)
        #expect(profile.abvPrecisionPermille == defaults.abvPrecisionPermille)
    }

    /// A restore or an import can add a profile while the sheet is open; that one wins (D-15).
    @Test func save_addsNoSecondProfile_whenOneExistsAtSaveTime() throws {
        let vm = filledModel()
        context.insert(UserProfile(biologicalSex: .male, guidelineChoice: .uk))
        #expect(vm.save(in: context) == .alreadyExists)
        let saved = try profiles()
        #expect(saved.map(\.guidelineChoice) == [.uk])
        #expect(!vm.saveFailed)
    }

    @Test func save_rollsBack_andKeepsTheChoices_whenSavingFails() throws {
        let vm = filledModel()
        #expect(vm.save(in: context, save: { _ in throw SaveError() }) == .failed)
        #expect(vm.saveFailed)
        #expect(!context.hasChanges)
        #expect(try profiles().isEmpty)
        #expect(vm.sex == .female)
        #expect(vm.guideline == .de)
        #expect(vm.unitSystem == .imperial)
        #expect(vm.alcoholUnit == .grams)
    }

    @Test func save_succeedsOnRetry_andClearsTheFailure() throws {
        let vm = filledModel()
        _ = vm.save(in: context, save: { _ in throw SaveError() })
        #expect(vm.save(in: context) == .saved)
        #expect(!vm.saveFailed)
        #expect(try profiles().count == 1)
    }

    /// The flush of earlier edits fails: they must stay pending, not be rolled back.
    @Test func save_keepsEarlierEditsPending_whenTheFlushFails() throws {
        context.insert(ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺"))
        let vm = filledModel()
        #expect(vm.save(in: context, save: { _ in throw SaveError() }) == .failed)
        #expect(vm.saveFailed)
        #expect(context.insertedModelsArray.count == 1)
        #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 1)
        #expect(try profiles().isEmpty)
    }

    @Test func thresholdText_isNil_beforeASexIsChosen() {
        let vm = ProfileSetupViewModel()
        #expect(GuidelineChoice.selectable.allSatisfy { vm.thresholdText(for: $0) == nil })
        vm.sex = .female
        #expect(vm.thresholdText(for: .who) == GuidelineChoice.who.thresholdSummary(for: .female))
    }

    @Test(arguments: [("en_US", UnitSystem.usCustomary), ("en_GB", .imperial), ("pl_PL", .metric)])
    func volumeUnit_startsFromTheRegion(identifier: String, expected: UnitSystem) {
        #expect(ProfileSetupViewModel(locale: Locale(identifier: identifier)).unitSystem == expected)
    }
}
