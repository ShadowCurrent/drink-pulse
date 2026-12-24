import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
extension DashboardViewModelTests {

    // MARK: - todayCaloriesKcal

    @Test func todayCaloriesKcal_uses7KcalPerGram() throws {
        let c = try makeContainer()
        let vm = DashboardViewModel()
        vm.profile = UserProfile()
        vm.events = [event(daysAgo: 0, grams: 20, in: c.mainContext)]
        vm.now = .now
        #expect(vm.todayCaloriesKcal == 140)
    }

    @Test func todayCaloriesKcal_zeroGrams_givesZero() {
        let vm = DashboardViewModel()
        vm.profile = UserProfile()
        vm.events = []
        vm.now = .now
        #expect(vm.todayCaloriesKcal == 0)
    }

    // MARK: - todayDrinkCount

    @Test func todayDrinkCount_zeroWithNoEventsToday() {
        let vm = DashboardViewModel()
        vm.profile = UserProfile()
        vm.events = []
        vm.now = .now
        #expect(vm.todayDrinkCount == 0)
    }

    @Test func todayDrinkCount_countsOnlyTodayEvents() throws {
        let c = try makeContainer()
        let vm = DashboardViewModel()
        vm.profile = UserProfile()
        vm.events = [
            event(daysAgo: 0, grams: 20, in: c.mainContext),
            event(daysAgo: 0, grams: 20, in: c.mainContext),
            event(daysAgo: 1, grams: 20, in: c.mainContext),
        ]
        vm.now = .now
        #expect(vm.todayDrinkCount == 2)
    }

    /// D0054-1: a 0 % log is not a drink on this tile; a low-alcohol one is.
    @Test func todayDrinkCount_ignoresZeroPercentOnly() {
        let vm = DashboardViewModel()
        vm.now = .now
        func log(_ abv: Double) -> ConsumptionEvent {
            ConsumptionEvent(consumptionDate: vm.now, volumeMl: 500, abv: abv, quantity: 2, category: .beer, icon: "🍺")
        }
        vm.events = [log(0)]
        #expect(vm.todayDrinkCount == 0)
        vm.events = [log(0), log(0.005), log(0.05)]
        #expect(vm.todayDrinkCount == 2)
    }

    // MARK: - effectiveDailyLimitGrams

    @Test func effectiveDailyLimit_usesActualDailyWhenNonZero() throws {
        let c = try makeContainer()
        let profile = UserProfile(biologicalSex: .male, guidelineChoice: .who, alcoholUnit: .grams)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        #expect(vm.effectiveDailyLimitGrams == vm.dailyLimitGrams)
    }

    @Test func effectiveDailyLimit_fallsBackToWeeklyOver7_forUK() throws {
        let c = try makeContainer()
        let profile = UserProfile(biologicalSex: .male, guidelineChoice: .uk, alcoholUnit: .grams)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        #expect(vm.dailyLimitGrams == 0)
        #expect(try abs(#require(vm.effectiveDailyLimitGrams) - #require(vm.weeklyLimitGrams) / 7) < 0.001)
    }

    // MARK: - todayPct

    @Test func todayPct_isZero_whenNoEvents() {
        let vm = DashboardViewModel()
        vm.profile = UserProfile()
        vm.events = []
        vm.now = .now
        #expect(vm.todayPct == 0)
    }

    @Test func todayPct_isCorrect_atHalfDailyLimit() throws {
        let c = try makeContainer()
        let profile = UserProfile(biologicalSex: .male, guidelineChoice: .who, alcoholUnit: .grams)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        vm.events = [event(daysAgo: 0, grams: 10, in: c.mainContext)]
        vm.now = .now
        #expect(try abs(#require(vm.todayPct) - 0.5) < 0.001)
    }

    @Test func todayPct_exceedsOne_whenOverDailyLimit() throws {
        let c = try makeContainer()
        let profile = UserProfile(biologicalSex: .male, guidelineChoice: .who, alcoholUnit: .grams)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        vm.events = [event(daysAgo: 0, grams: 30, in: c.mainContext)]
        vm.now = .now
        #expect(try #require(vm.todayPct) > 1.0)
    }

    @Test func todayPct_usesEffectiveDailyLimit_forUKGuideline() throws {
        let c = try makeContainer()
        let profile = UserProfile(biologicalSex: .male, guidelineChoice: .uk, alcoholUnit: .grams)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        vm.events = [event(daysAgo: 0, grams: 8.0, in: c.mainContext)]
        vm.now = .now
        #expect(try abs(#require(vm.todayPct) - 0.5) < 0.001)
    }

    // MARK: - todayPct exactness across display units (plan-0029: clean math, no drift)

    @Test func todayPct_stdDrinksMode_oneBeerIs100PctOfWHODaily() throws {
        let c = try makeContainer()
        let profile = UserProfile(biologicalSex: .male, guidelineChoice: .who, alcoholUnit: .standardDrinks)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        let e = ConsumptionEvent(consumptionDate: .now, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        c.mainContext.insert(e)
        vm.events = [e]
        vm.now = .now
        #expect(abs(vm.todayGrams - 20.0) < 1e-9)
        #expect(try abs(#require(vm.todayPct) - 1.0) < 1e-9)
        #expect(vm.formattedNumber(vm.todayGrams) == "2.0")
        #expect(vm.todayRiskLevel == .caution)
    }

    @Test func todayPct_stdDrinksMode_tenBeersIs1000Pct() throws {
        let c = try makeContainer()
        let profile = UserProfile(biologicalSex: .male, guidelineChoice: .who, alcoholUnit: .standardDrinks)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        let e = ConsumptionEvent(consumptionDate: .now, volumeMl: 500, abv: 0.05, quantity: 10, category: .beer, icon: "🍺")
        c.mainContext.insert(e)
        vm.events = [e]
        vm.now = .now
        #expect(abs(vm.todayGrams - 200.0) < 1e-9)
        #expect(try abs(#require(vm.todayPct) - 10.0) < 1e-9)
        #expect(vm.formattedNumber(vm.todayGrams) == "20.0")
    }

    @Test func todayPct_gramsMode_oneBeerIs98Point6Pct() throws {
        let c = try makeContainer()
        let profile = UserProfile(biologicalSex: .male, guidelineChoice: .who, alcoholUnit: .grams)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        let e = ConsumptionEvent(consumptionDate: .now, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        c.mainContext.insert(e)
        vm.events = [e]
        vm.now = .now
        #expect(abs(vm.todayGrams - 19.725) < 1e-9)
        #expect(try abs(#require(vm.todayPct) - 0.98625) < 1e-6)
        #expect(vm.formattedNumber(vm.todayGrams) == "19.7")
    }

    @Test func todayCalories_sameAcrossDisplayUnits() throws {
        let c1 = try makeContainer()
        let c2 = try makeContainer()
        let unitsP = UserProfile(guidelineChoice: .who, alcoholUnit: .standardDrinks)
        let gramsP = UserProfile(guidelineChoice: .who, alcoholUnit: .grams)
        c1.mainContext.insert(unitsP)
        c2.mainContext.insert(gramsP)
        let e1 = ConsumptionEvent(consumptionDate: .now, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        let e2 = ConsumptionEvent(consumptionDate: .now, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        c1.mainContext.insert(e1)
        c2.mainContext.insert(e2)
        let unitsVM = DashboardViewModel(); unitsVM.profile = unitsP; unitsVM.events = [e1]; unitsVM.now = .now
        let gramsVM = DashboardViewModel(); gramsVM.profile = gramsP; gramsVM.events = [e2]; gramsVM.now = .now
        #expect(unitsVM.todayCaloriesKcal == gramsVM.todayCaloriesKcal)
        #expect(unitsVM.todayCaloriesKcal == 138)
    }

    @Test func todayCalories_equalInsightsCalories_forTheSameDrinks() {
        let drinks = [1, 3].map {
            ConsumptionEvent(consumptionDate: .now, volumeMl: 500, abv: 0.05, quantity: $0, category: .beer, icon: "🍺")
        }
        let today = DashboardViewModel(); today.events = drinks
        let insights = InsightsViewModel(); insights.events = drinks
        #expect(today.todayCaloriesKcal == insights.periodCaloriesKcal)
    }

    // MARK: - limits custom guideline (SB-2)

    @Test func limits_customGuideline_usesWeeklyGoal() throws {
        let c = try makeContainer()
        let profile = UserProfile(guidelineChoice: .custom, weeklyGoalGrams: 140)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        #expect(vm.weeklyLimitGrams == 140)
        #expect(try abs(#require(vm.dailyLimitGrams) - 140.0 / 7) < 0.001)
    }

    @Test func limits_customGuideline_zeroGoal_doesNotReturnZeroWeeklyLimit() throws {
        let c = try makeContainer()
        let profile = UserProfile(guidelineChoice: .custom, weeklyGoalGrams: 0)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        #expect(try #require(vm.weeklyLimitGrams) > 0)
    }

    @Test func riskLevel_notSafe_whenDrinking_customGuidelineZeroGoal() throws {
        let c = try makeContainer()
        let profile = UserProfile(guidelineChoice: .custom, weeklyGoalGrams: 0)
        c.mainContext.insert(profile)
        let vm = DashboardViewModel()
        vm.profile = profile
        vm.events = [event(daysAgo: 0, grams: 50, in: c.mainContext)]
        vm.now = .now
        #expect(vm.riskLevel != .safe)
    }
}
