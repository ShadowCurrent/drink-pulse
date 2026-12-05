import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// Hero trend windows and display (audit M7, D-01 to D-03). Totals are compared with a tolerance
/// because the VM works in grams mode at density 0.789 and `event(...)` derives the ABV from it.
@MainActor
extension InsightsViewModelTests {

    // MARK: - Helpers

    private var trendCal: Calendar { Calendar.current }

    private func trendDay(_ year: Int, _ month: Int, _ day: Int) -> Date {
        trendCal.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func logged(
        _ date: Date, grams: Double, in context: ModelContext
    ) -> ConsumptionEvent {
        let abv = grams / (500 * 0.789)
        let e = ConsumptionEvent(consumptionDate: date, volumeMl: 500, abv: abv, category: .beer, icon: "🍺")
        context.insert(e)
        return e
    }

    private func trendVM(
        _ period: InsightsPeriod, now: Date, events: [ConsumptionEvent]
    ) -> InsightsViewModel {
        let vm = makeVM()
        vm.period = period
        vm.now = now
        vm.events = events
        return vm
    }

    private func plusDays(_ n: Int, to date: Date) -> Date {
        trendCal.date(byAdding: .day, value: n, to: date)!
    }

    private func changeValues(_ trend: InsightsTrend?) -> (fraction: Double, previous: Double)? {
        guard case .change(let fraction, let previous)? = trend else { return nil }
        return (fraction, previous)
    }

    // MARK: - Partial week

    @Test func trendWindows_partialWeek_compareSameElapsedDays() throws {
        let c = try makeContainer()
        let ctx = c.mainContext
        let now = trendDay(2026, 6, 17)
        let weekStart = try #require(trendCal.dateInterval(of: .weekOfYear, for: now)?.start)
        let n = try #require(trendCal.dateComponents([.day], from: weekStart, to: trendCal.startOfDay(for: now)).day) + 1
        let prevStart = plusDays(-7, to: weekStart)
        let events = [
            logged(now, grams: 30, in: ctx),                                   // today: current side
            logged(plusDays(1, to: now), grams: 50, in: ctx),                  // after today: excluded
            logged(plusDays(n - 1, to: prevStart), grams: 10, in: ctx),        // last compared day
            logged(plusDays(n, to: prevStart), grams: 100, in: ctx),           // first day outside
            logged(plusDays(6, to: prevStart), grams: 200, in: ctx),           // previous week's last day
        ]
        let vm = trendVM(.week, now: now, events: events)
        let windows = vm.trendWindows
        #expect(windows.current.count == n)
        #expect(windows.previous.count == n)
        #expect(windows.previous.first == trendCal.startOfDay(for: prevStart))
        #expect(abs(vm.prevPeriodTotalGrams - 10) < 1e-6)
        #expect(abs(vm.periodTotalGrams - 80) < 1e-6, "the hero total keeps the whole period")
        let values = try #require(changeValues(vm.trend))
        #expect(abs(values.fraction - 2.0) < 1e-6)
        #expect(abs(values.previous - 10) < 1e-6)
    }

    // MARK: - Month

    @Test func trendWindows_month_longerCurrentThanPrevious_clampsToPreviousLength() throws {
        let c = try makeContainer()
        let ctx = c.mainContext
        let events = [
            logged(trendDay(2026, 3, 31), grams: 40, in: ctx),
            logged(trendDay(2026, 2, 1), grams: 10, in: ctx),
            logged(trendDay(2026, 2, 28), grams: 10, in: ctx),
            logged(trendDay(2026, 1, 31), grams: 500, in: ctx),
        ]
        let vm = trendVM(.month, now: trendDay(2026, 3, 31), events: events)
        #expect(vm.trendWindows.current.count == 31)
        #expect(vm.trendWindows.previous.count == 28)
        #expect(abs(vm.prevPeriodTotalGrams - 20) < 1e-6)
    }

    @Test func trendWindows_month_shorterCurrentThanPrevious_usesFirstDaysOnly() throws {
        let c = try makeContainer()
        let ctx = c.mainContext
        let events = [
            logged(trendDay(2026, 2, 15), grams: 5, in: ctx),
            logged(trendDay(2026, 1, 15), grams: 10, in: ctx),
            logged(trendDay(2026, 1, 16), grams: 500, in: ctx),
        ]
        let vm = trendVM(.month, now: trendDay(2026, 2, 15), events: events)
        #expect(vm.trendWindows.current.count == 15)
        #expect(vm.trendWindows.previous.count == 15)
        #expect(abs(vm.prevPeriodTotalGrams - 10) < 1e-6)
    }

    // MARK: - Year and leap days

    @Test func trendWindows_year_leapPreviousYear_countsDaysNotCalendarDates() throws {
        let c = try makeContainer()
        let ctx = c.mainContext
        let events = [
            logged(trendDay(2025, 3, 1), grams: 10, in: ctx),
            logged(trendDay(2024, 2, 29), grams: 10, in: ctx),
            logged(trendDay(2024, 3, 1), grams: 500, in: ctx),
        ]
        let vm = trendVM(.year, now: trendDay(2025, 3, 1), events: events)
        #expect(vm.trendWindows.current.count == 60)
        #expect(vm.trendWindows.previous.count == 60)
        #expect(abs(vm.prevPeriodTotalGrams - 10) < 1e-6, "Feb 29 is in, Mar 1 is out")
    }

    @Test func trendWindows_year_leapCurrentYear_previousRunsToMarchSecond() throws {
        let vm = trendVM(.year, now: trendDay(2028, 3, 1), events: [])
        #expect(vm.trendWindows.current.count == 61)
        #expect(vm.trendWindows.previous.count == 61)
        #expect(vm.trendWindows.previous.last == trendCal.startOfDay(for: trendDay(2027, 3, 2)))
    }

    // MARK: - Empty previous side

    @Test func trend_previousZeroWithCurrentAbove_isNoPreviousDrinks() throws {
        let c = try makeContainer()
        let vm = trendVM(.week, now: trendDay(2026, 6, 17),
                         events: [logged(trendDay(2026, 6, 17), grams: 20, in: c.mainContext)])
        #expect(vm.trend == .noPreviousDrinks)
    }

    @Test func trend_noEventsAtAll_isNoPreviousDrinks() {
        let vm = trendVM(.month, now: trendDay(2026, 6, 17), events: [])
        #expect(vm.trend == .noPreviousDrinks)
    }

    @Test func trend_emptyComparedWindowWhileRestOfPreviousPeriodHasDrinks_isNoPreviousDrinks() throws {
        let c = try makeContainer()
        let now = trendDay(2026, 6, 17)
        let weekStart = try #require(trendCal.dateInterval(of: .weekOfYear, for: now)?.start)
        let prevLastDay = plusDays(-1, to: weekStart)
        let vm = trendVM(.week, now: now, events: [
            logged(now, grams: 20, in: c.mainContext),
            logged(prevLastDay, grams: 20, in: c.mainContext),
        ])
        #expect(vm.prevPeriodTotalGrams == 0)
        #expect(vm.trend == .noPreviousDrinks)
    }

    // MARK: - Completed past periods compare full against full

    @Test func trendWindows_pastWeek_isSevenAgainstSeven() throws {
        let c = try makeContainer()
        let now = trendDay(2026, 6, 17)
        let vm = trendVM(.week, now: now, events: [logged(plusDays(-14, to: now), grams: 10, in: c.mainContext)])
        vm.navigatePrev()
        #expect(vm.weekOffset == -1)
        #expect(vm.trendWindows.current.count == 7)
        #expect(vm.trendWindows.previous.count == 7)
    }

    @Test func trendWindows_pastMonth_comparesFebruaryWithFullJanuary() throws {
        let c = try makeContainer()
        let vm = trendVM(.month, now: trendDay(2026, 3, 15),
                         events: [logged(trendDay(2026, 1, 10), grams: 10, in: c.mainContext)])
        vm.navigatePrev()
        #expect(vm.monthOffset == -1)
        #expect(vm.trendWindows.current.count == 28)
        #expect(vm.trendWindows.previous.count == 31)
    }

    @Test func trendWindows_pastYear_comparesFullYearWithLeapYear() throws {
        let c = try makeContainer()
        let vm = trendVM(.year, now: trendDay(2026, 6, 15),
                         events: [logged(trendDay(2024, 5, 1), grams: 10, in: c.mainContext)])
        vm.navigatePrev()
        #expect(vm.yearOffset == -1)
        #expect(vm.trendWindows.current.count == 365)
        #expect(vm.trendWindows.previous.count == 366)
    }

    // MARK: - All Time

    @Test func trend_allTime_hasNoTrendAndEmptyWindows() throws {
        let c = try makeContainer()
        let now = trendDay(2026, 6, 17)
        let vm = trendVM(.allTime, now: now, events: [logged(now, grams: 20, in: c.mainContext)])
        #expect(vm.trend == nil)
        #expect(vm.trendDisplay == nil)
        #expect(vm.trendWindows.current.isEmpty)
        #expect(vm.trendWindows.previous.isEmpty)
        #expect(vm.prevPeriodTotalGrams == 0)
        #expect(vm.trendFraction == 0)
    }

    // MARK: - Display strings

    @Test(arguments: [
        (InsightsPeriod.week, "No drinks in previous week"),
        (InsightsPeriod.month, "No drinks in previous month"),
        (InsightsPeriod.year, "No drinks in previous year"),
    ])
    func trendDisplay_noPreviousDrinks_isPlainTextWithoutSymbol(_ period: InsightsPeriod, _ expected: String) {
        let vm = trendVM(period, now: trendDay(2026, 6, 17), events: [])
        let display = vm.trendDisplay
        #expect(display?.text == expected)
        #expect(display?.symbolName == nil)
    }

    @Test func trendDisplay_flatChange_readsZeroPercentWithEqualSymbol() throws {
        let c = try makeContainer()
        let now = trendDay(2026, 6, 17)
        let vm = trendVM(.week, now: now, events: [
            logged(now, grams: 10, in: c.mainContext),
            logged(plusDays(-7, to: now), grams: 10, in: c.mainContext),
        ])
        let display = try #require(vm.trendDisplay)
        #expect(display.text == "0% vs previous week (" + vm.formattedValue(vm.prevPeriodTotalGrams) + ")")
        #expect(display.symbolName == "equal")
    }

    @Test func trendDisplay_increase_carriesUpArrow() throws {
        let c = try makeContainer()
        let now = trendDay(2026, 6, 17)
        let vm = trendVM(.week, now: now, events: [
            logged(now, grams: 20, in: c.mainContext),
            logged(plusDays(-7, to: now), grams: 10, in: c.mainContext),
        ])
        let display = try #require(vm.trendDisplay)
        #expect(display.symbolName == "arrow.up.right")
        #expect(display.text.hasPrefix("100% vs previous week ("))
    }
}
