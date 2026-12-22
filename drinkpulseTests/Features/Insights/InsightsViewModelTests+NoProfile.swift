import Foundation
import Testing
@testable import drinkpulse

/// Insights without a profile (15 D-16, D-17): grams with one decimal, no limit, no risk and no
/// comparison.
@MainActor
extension InsightsViewModelTests {

    /// Ten beers today: far over any limit the app could assume.
    private func vmWithoutProfile() -> InsightsViewModel {
        let vm = InsightsViewModel()
        vm.events = [ConsumptionEvent(consumptionDate: .now, volumeMl: 500, abv: 0.05, quantity: 10,
                                      category: .beer, icon: "🍺")]
        return vm
    }

    @Test func effectiveDailyLimitGrams_isNil_whenNoProfile() {
        #expect(vmWithoutProfile().effectiveDailyLimitGrams == nil)
    }

    @Test func limitRuleCaption_isNil_whenNoProfile() {
        #expect(vmWithoutProfile().limitRuleCaption == nil)
    }

    @Test func guidelineComparisons_areEmpty_whenNoProfile() {
        #expect(vmWithoutProfile().guidelineComparisons.isEmpty)
    }

    @Test func riskLevel_isNil_whenNoProfile() {
        let vm = vmWithoutProfile()
        #expect(vm.riskLevel(for: 200) == nil)
        #expect(vm.weekdayAverages.allSatisfy { $0.riskLevel == nil })
    }

    @Test func displayUnit_isGrams_whenNoProfile() {
        let vm = vmWithoutProfile()
        #expect(vm.modeDensity == 0.789)
        #expect(vm.displayUnitLabel == "g")
        #expect(vm.displayUnitDivisor == 1)
        #expect(vm.formattedNumber(42) == "42.0")
    }

    /// 10 x 500 ml x 5 % x 0.789 = 197.25 g.
    @Test func spokenTotal_isInGrams_whenNoProfile() {
        let vm = vmWithoutProfile()
        #expect(vm.spokenTotal(19.725) == "19.7 grams of pure alcohol")
        #expect(abs(vm.periodTotalGrams - 197.25) < 1e-9)
    }

    /// The Your Drinks sheet: the typical day in grams.
    @Test func yourDrinksText_isInGrams_whenNoProfile() throws {
        let vm = YourDrinksFixture.viewModel(YourDrinksFixture.december)
        vm.profile = nil
        let habits = try #require(vm.yourDrinks.habits)
        #expect(vm.typicalDayFigure(habits).caption == "about 30.7 g, on days with alcohol")
    }

    @Test func formattedSpend_usesTheDefaultCurrency_whenNoProfile() {
        let vm = InsightsViewModel()
        let expected = InsightsViewModel()
        expected.profile = UserProfile(currency: CurrencyCatalog.defaultCode)
        #expect(vm.formattedSpend(5) == expected.formattedSpend(5))
    }

    @Test func calories_areUnchanged_whenNoProfile() {
        let vm = vmWithoutProfile()
        let without = vm.periodCaloriesKcal
        vm.profile = UserProfile()
        #expect(vm.periodCaloriesKcal == without)
    }

    @Test func limits_custom_usesTheWeeklyGoalOfTheProfile() throws {
        let limits: GuidelineLimits? = makeVM().limits(for: .custom)
        #expect(try abs(#require(limits).weeklyGrams - 100) < 0.01)
        #expect(try abs(#require(limits).dailyGrams - 100.0 / 7) < 0.01)
    }
}
