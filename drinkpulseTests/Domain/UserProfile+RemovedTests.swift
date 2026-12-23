import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Regression for a crash of Delete All Data (plan 15-05): Today and Insights keep the profile in
/// their view models, and a render between the delete and the next `onChange` read it.
@MainActor
struct UserProfileRemovedTests {

    /// A saved profile as a launch gets it: fetched, with no attribute read yet. Deleted and saved,
    /// such a one traps at the first read.
    private func withSavedProfile(_ body: (ModelContext, UserProfile) throws -> Void) throws {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let writer = ModelContext(container)
        let inserted = UserProfile(bodyWeightKg: 61, biologicalSex: .female, guidelineChoice: .us)
        writer.insert(inserted)
        #expect(!inserted.isRemoved, "Not saved yet")
        try writer.save()
        let profile = try #require(try container.mainContext.fetch(FetchDescriptor<UserProfile>()).first)
        try withExtendedLifetime(container) { try body(container.mainContext, profile) }
    }

    @Test func isRemoved_isFalse_forAProfileThatWasNeverInserted() {
        #expect(!UserProfile().isRemoved)
    }

    @Test func isRemoved_isTrue_onlyAfterTheDeleteIsSaved() throws {
        try withSavedProfile { context, profile in
            #expect(!profile.isRemoved)
            context.delete(profile)
            #expect(!profile.isRemoved, "The delete can still be rolled back")
            try context.save()
            #expect(profile.isRemoved)
        }
    }

    @Test func isRemoved_isFalse_afterARollback() throws {
        try withSavedProfile { context, profile in
            context.delete(profile)
            context.rollback()
            #expect(!profile.isRemoved)
        }
    }

    @Test func today_hasNoProfile_onceItsProfileIsDeleted() throws {
        try withSavedProfile { context, profile in
            let vm = DashboardViewModel()
            vm.profile = profile
            #expect(vm.guidelineChoice == .us)
            context.delete(profile)
            try context.save()

            try #require(vm.profile == nil)
            #expect(vm.guidelineChoice == nil)
            #expect(vm.effectiveDailyLimitGrams == nil)
            #expect(vm.todayGrams == 0)
        }
    }

    @Test func insights_hasNoProfile_onceItsProfileIsDeleted() throws {
        try withSavedProfile { context, profile in
            let vm = InsightsViewModel()
            vm.profile = profile
            #expect(vm.guidelineChoice == .us)
            context.delete(profile)
            try context.save()

            try #require(vm.profile == nil)
            // The new event list arrives before the new profile.
            vm.events = []
            #expect(vm.guidelineChoice == nil)
        }
    }

    /// Rows of History are built from the profile their parent passed before the delete.
    @Test func amounts_areShownAsWithoutAProfile_onceItIsDeleted() throws {
        try withSavedProfile { context, profile in
            context.delete(profile)
            try context.save()

            #expect(AlcoholDisplay(profile: profile) == AlcoholDisplay(profile: nil))
            #expect(RowUnitContext(profile) == RowUnitContext(nil))
        }
    }

    /// A picker in Settings reads its binding once more when an alert dims the screen.
    @Test func settingsBinding_keepsTheLastValue_andWritesNothing_onceTheProfileIsDeleted() throws {
        try withSavedProfile { context, profile in
            let unit = profile.touchingBinding(\.alcoholUnit)
            // The save of an earlier change makes SwiftData load the attributes again when needed.
            profile.currency = "EUR"
            try context.save()
            context.delete(profile)
            try context.save()

            #expect(unit.wrappedValue == .standardDrinks)
            unit.wrappedValue = .grams
            #expect(!context.hasChanges)
        }
    }
}
