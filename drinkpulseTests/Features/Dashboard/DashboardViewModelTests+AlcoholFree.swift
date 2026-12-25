import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// Today's alcohol-free figures follow the shared `AlcoholFreeDayRule` (plan 0050).
@MainActor
extension DashboardViewModelTests {

    private func pinnedVM() -> DashboardViewModel {
        let vm = DashboardViewModel()
        vm.calendar = .current
        vm.now = Self.nov26Morning
        return vm
    }

    /// Old code walked back 366 days because 0 % drinks never break the streak.
    @Test func currentStreak_zeroPercentOnlyYesterday_isOne() throws {
        let c = try makeContainer()
        let vm = pinnedVM()
        vm.events = [event(daysAgo: 1, grams: 0, relativeTo: Self.nov26Morning, in: c.mainContext)]
        #expect(vm.currentStreakDays == 1)
    }

    @Test func currentStreak_stopsAtFirstLogDay() throws {
        let c = try makeContainer()
        let vm = pinnedVM()
        vm.events = [event(daysAgo: 5, grams: 0, relativeTo: Self.nov26Morning, in: c.mainContext)]
        #expect(vm.currentStreakDays == 5)
    }

    @Test func streakDetail_beerYesterdayNothingToday_saysTodayStillCounts() throws {
        let c = try makeContainer()
        let vm = pinnedVM()
        vm.events = [event(daysAgo: 1, grams: 20, relativeTo: Self.nov26Morning, in: c.mainContext)]
        #expect(vm.currentStreakDays == 0)
        #expect(vm.streakDetail == "Today counts once it's over")
    }

    @Test func streakDetail_onlyZeroPercentToday_saysTodayStillCounts() throws {
        let c = try makeContainer()
        let vm = pinnedVM()
        vm.events = [event(daysAgo: 0, grams: 0, relativeTo: Self.nov26Morning, in: c.mainContext)]
        #expect(vm.streakDetail == "Today counts once it's over")
    }

    @Test func streakDetail_noDrinks_saysTodayStillCounts() {
        #expect(pinnedVM().streakDetail == "Today counts once it's over")
    }

    @Test func streakDetail_alcoholToday_pointsToTomorrow() throws {
        let c = try makeContainer()
        let vm = pinnedVM()
        vm.events = [event(daysAgo: 0, grams: 20, relativeTo: Self.nov26Morning, in: c.mainContext)]
        #expect(vm.streakDetail == "Start one tomorrow")
    }

    @Test func streakDetail_runningStreak_isNil() throws {
        let c = try makeContainer()
        let vm = pinnedVM()
        vm.events = [event(daysAgo: 3, grams: 20, relativeTo: Self.nov26Morning, in: c.mainContext)]
        #expect(vm.streakDetail == nil)
    }

    @Test func soberDaysThisMonth_excludesTodayWithoutAlcohol() throws {
        let c = try makeContainer()
        let vm = pinnedVM()
        vm.events = [
            event(daysAgo: 3, grams: 0, relativeTo: Self.nov26Morning, in: c.mainContext),
            event(daysAgo: 0, grams: 0, relativeTo: Self.nov26Morning, in: c.mainContext),
        ]
        #expect(vm.soberDaysThisMonth == 3)
    }

    /// Santiago skips midnight on 2026-09-06 (the day starts at 01:00). `alcoholFreeDates`
    /// normalises each day itself, so this count was right before and after the M3 fix.
    @Test func soberDaysThisMonth_santiagoDSTAtMidnight_countsEveryDay() throws {
        let c = try makeContainer()
        var santiago = Calendar(identifier: .gregorian)
        santiago.timeZone = TimeZone(identifier: "America/Santiago")!
        func noon(_ day: Int) -> Date {
            santiago.date(from: DateComponents(year: 2026, month: 9, day: day, hour: 12))!
        }
        let vm = DashboardViewModel()
        vm.calendar = santiago
        vm.now = noon(9)
        vm.events = [noon(4), noon(7)].map { date in
            let e = ConsumptionEvent(consumptionDate: date, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺",
                                     timeZoneIdentifier: santiago.timeZone.identifier)
            c.mainContext.insert(e)
            return e
        }
        #expect(vm.soberDaysThisMonthDates == [5, 6, 8].map { santiago.startOfDay(for: noon($0)) })
        #expect(vm.soberDaysThisMonth == 3)
    }
}
