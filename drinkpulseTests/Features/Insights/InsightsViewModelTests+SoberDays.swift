import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
extension InsightsViewModelTests {

    // MARK: - drinkFreeDays (shared AlcoholFreeDayRule, plan 0050)

    private var july18Noon: Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 7, day: 18, hour: 12))!
    }

    @Test func drinkFreeDays_nothingCountedWhenNoEvents() {
        let vm = makeVM()
        vm.events = []
        vm.now = july18Noon
        vm.period = .week
        let (free, total) = vm.drinkFreeDays
        #expect(free == 0 && total == 0)
    }

    @Test func drinkFreeDays_oneDrinkingDay() throws {
        let c = try makeContainer()
        let vm = makeVM()
        vm.period = .week
        vm.now = july18Noon
        vm.events = [event(daysAgo: 0, grams: 30, relativeTo: july18Noon, in: c.mainContext)]
        let (free, total) = vm.drinkFreeDays
        #expect(free == 0 && total == 1)
    }

    @Test func drinkFreeDays_monthNoEvents_nothingCounted() {
        let vm = makeVM()
        vm.events = []
        vm.now = july18Noon
        vm.period = .month
        let (free, total) = vm.drinkFreeDays
        #expect(free == 0 && total == 0)
    }

    @Test func drinkFreeDays_monthWithDrinkingDay_countsFromFirstLogToYesterday() throws {
        let c = try makeContainer()
        let vm = makeVM()
        vm.period = .month
        vm.now = july18Noon
        vm.events = [event(daysAgo: 13, grams: 30, relativeTo: july18Noon, in: c.mainContext)]
        let (free, total) = vm.drinkFreeDays
        #expect(free == 12 && total == 13)
    }

    @Test func drinkFreeDays_zeroPercentToday_nothingCounted() throws {
        let c = try makeContainer()
        let vm = makeVM()
        vm.period = .week
        vm.now = july18Noon
        vm.events = [event(daysAgo: 0, grams: 0, relativeTo: july18Noon, in: c.mainContext)]
        let (free, total) = vm.drinkFreeDays
        #expect(free == 0 && total == 0)
    }

    // MARK: - longestSoberStreak

    @Test func longestSoberStreak_noEvents_isZero() {
        let vm = makeVM()
        vm.events = []
        vm.now = july18Noon
        vm.period = .week
        #expect(vm.longestSoberStreak == 0)
    }

    @Test func longestSoberStreak_reducedWhenHasDrinkingDay() throws {
        let c = try makeContainer()
        let vm = makeVM()
        vm.period = .month
        vm.now = july18Noon
        vm.events = [
            event(daysAgo: 5, grams: 0, relativeTo: july18Noon, in: c.mainContext),
            event(daysAgo: 2, grams: 30, relativeTo: july18Noon, in: c.mainContext),
        ]
        #expect(vm.longestSoberStreak == 3)
    }

    @Test func longestSoberStreak_monthNoEvents_isZero() {
        let vm = makeVM()
        vm.events = []
        vm.now = july18Noon
        vm.period = .month
        #expect(vm.longestSoberStreak == 0)
    }

    @Test func longestSoberStreak_endsYesterdayWithoutAlcoholToday() throws {
        let c = try makeContainer()
        let vm = makeVM()
        vm.period = .month
        vm.now = july18Noon
        vm.events = [event(daysAgo: 13, grams: 30, relativeTo: july18Noon, in: c.mainContext)]
        #expect(vm.longestSoberStreak == 12)
    }
}
