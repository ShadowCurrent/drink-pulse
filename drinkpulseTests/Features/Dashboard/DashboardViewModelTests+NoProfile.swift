import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Setup is done and there is no profile (15 D-16, D-17): amounts in grams, and no limit, percent
/// or risk. An absent limit is nil, never zero.
@MainActor
extension DashboardViewModelTests {

    private func beer(quantity: Int = 1) -> ConsumptionEvent {
        ConsumptionEvent(volumeMl: 500, abv: 0.05, quantity: quantity, category: .beer, icon: "🍺")
    }

    /// Ten beers today: far over any limit the app could assume.
    private func vmWithoutProfile() -> DashboardViewModel {
        let vm = DashboardViewModel()
        vm.events = [beer(quantity: 10)]
        return vm
    }

    @Test func limits_areNil_whenNoProfile() {
        let vm = vmWithoutProfile()
        #expect(vm.dailyLimitGrams == nil)
        #expect(vm.weeklyLimitGrams == nil)
        #expect(vm.thirtyDayLimitGrams == nil)
        #expect(vm.effectiveDailyLimitGrams == nil)
    }

    @Test func todayPct_isNil_whenNoProfile() { #expect(vmWithoutProfile().todayPct == nil) }

    @Test func todayRiskLevel_isNil_whenNoProfile() { #expect(vmWithoutProfile().todayRiskLevel == nil) }

    @Test func weeklyRiskLevel_isNil_whenNoProfile() {
        let vm = vmWithoutProfile()
        #expect(vm.weeklyPct == nil)
        #expect(vm.riskLevel == nil)
    }

    @Test func limitRuleCaption_isNil_whenNoProfile() { #expect(vmWithoutProfile().limitRuleCaption == nil) }

    @Test func todayAmount_isInGrams_whenNoProfile() {
        let vm = DashboardViewModel()
        vm.events = [beer()]
        #expect(vm.formattedAlcohol(vm.todayGrams) == "19.7 g")
    }

    @Test func subtitle_hasNoGuideline_whenNoProfile() {
        let vm = vmWithoutProfile()
        #expect(!vm.subtitle.contains("·"))
        #expect(!vm.subtitle.isEmpty)
        vm.profile = UserProfile(guidelineChoice: .uk)
        #expect(vm.subtitle.hasSuffix("· UK (NHS)"))
    }

    @Test func caloriesAndDrinks_areUnchanged_whenNoProfile() {
        let vm = vmWithoutProfile()
        let without = (vm.todayCaloriesKcal, vm.todayDrinkCount)
        vm.profile = UserProfile()
        #expect(without == (vm.todayCaloriesKcal, vm.todayDrinkCount))
    }

    @Test func streaks_areUnchanged_whenNoProfile() throws {
        let c = try makeContainer()
        let vm = DashboardViewModel()
        vm.now = Self.nov26Morning
        vm.events = [event(daysAgo: 4, relativeTo: Self.nov26Morning, in: c.mainContext)]
        #expect(vm.currentStreakDays == 3)
        #expect(vm.soberDaysThisMonth == 3)
    }

    /// The week chart follows the highest day; with only empty days the scale is 1.
    @Test func weekChartMax_isTheHighestDay_whenNoProfile() {
        let vm = DashboardViewModel()
        #expect(vm.weekChartMax == 1)
        vm.events = [ConsumptionEvent(volumeMl: 100, abv: 0.05, category: .beer, icon: "🍺")]
        #expect(abs(vm.weekChartMax - 3.945) < 1e-9)
    }

    @Test func weekChartMax_isAtLeastTheLimit_withProfile() {
        let vm = DashboardViewModel()
        vm.profile = UserProfile()
        #expect(vm.weekChartMax == 20)
        vm.events = [beer(quantity: 10)]
        #expect(abs(vm.weekChartMax - 200) < 1e-9)
    }
}
