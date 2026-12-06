import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// Audio Graph y-axis title of both Insights charts (B3, quick-261206-k7q): it names the display
/// unit the descriptor data is in. The UK split mirrors `AlcoholUnit.unitLabel(for:)`.
@MainActor
extension InsightsViewModelTests {

    @Test func test_chartValueAxisTitle_isGrams_whenNoProfile() {
        let vm = InsightsViewModel()
        // Matches divisor 1 and the grams formatter used without a profile.
        #expect(vm.chartValueAxisTitle == "Grams")
    }

    @Test func test_chartValueAxisTitle_isGrams_inGramsMode() throws {
        let c = try makeContainer()
        let profile = UserProfile(guidelineChoice: .who, alcoholUnit: .grams)
        c.mainContext.insert(profile)
        let vm = InsightsViewModel()
        vm.profile = profile
        #expect(vm.chartValueAxisTitle == "Grams")
    }

    @Test func test_chartValueAxisTitle_isStandardDrinks_inStandardDrinksMode() throws {
        let c = try makeContainer()
        let profile = UserProfile(guidelineChoice: .who, alcoholUnit: .standardDrinks)
        c.mainContext.insert(profile)
        let vm = InsightsViewModel()
        vm.profile = profile
        #expect(vm.chartValueAxisTitle == "Standard drinks")
    }

    @Test func test_chartValueAxisTitle_isUnits_inStandardDrinksModeWithUKGuideline() throws {
        let c = try makeContainer()
        let profile = UserProfile(guidelineChoice: .uk, alcoholUnit: .standardDrinks)
        c.mainContext.insert(profile)
        let vm = InsightsViewModel()
        vm.profile = profile
        #expect(vm.chartValueAxisTitle == "Units")
    }
}
