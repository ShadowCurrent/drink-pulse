import Testing
import Foundation
@testable import drinkpulse

/// Future slots of the area chart (owner decision B1, quick-261206-k7q): a point is future only
/// when its `unit` bin starts after the bin that contains `now`. Today and the current month count
/// as elapsed.
@MainActor
struct ChartPointFutureTests {
    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return c
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) ?? .distantPast
    }

    private func point(_ slot: Int, _ date: Date) -> ChartPoint {
        ChartPoint(slot: slot, date: date, grams: Double(slot) * 8)
    }

    // MARK: - isFuture, day granularity

    @Test func isFuture_day_pastDayIsNotFuture() {
        let now = date(2026, 12, 6, 15)
        #expect(!point(0, date(2026, 12, 5)).isFuture(relativeTo: now, unit: .day, calendar: cal))
    }

    @Test func isFuture_day_todayCountsAsElapsed() {
        let now = date(2026, 12, 6, 15)
        #expect(!point(0, date(2026, 12, 6)).isFuture(relativeTo: now, unit: .day, calendar: cal))
    }

    @Test func isFuture_day_tomorrowIsFuture() {
        let now = date(2026, 12, 6, 15)
        #expect(point(0, date(2026, 12, 7)).isFuture(relativeTo: now, unit: .day, calendar: cal))
    }

    // MARK: - isFuture, month granularity

    @Test func isFuture_month_currentMonthIsNotFuture_atItsLastMinute() {
        let now = date(2026, 12, 31, 23, 59)
        #expect(!point(0, date(2026, 12, 1)).isFuture(relativeTo: now, unit: .month, calendar: cal))
    }

    @Test func isFuture_month_nextMonthIsFuture() {
        let now = date(2026, 12, 31, 23, 59)
        #expect(point(0, date(2027, 1, 1)).isFuture(relativeTo: now, unit: .month, calendar: cal))
    }

    @Test func isFuture_firstOfMonthAtMidnight_isTheOnlyElapsedDay() {
        let now = date(2026, 12, 1)
        #expect(!point(0, date(2026, 12, 1)).isFuture(relativeTo: now, unit: .day, calendar: cal))
        #expect(point(1, date(2026, 12, 2)).isFuture(relativeTo: now, unit: .day, calendar: cal))
    }

    // MARK: - spokenPoints

    @Test func spokenPoints_dropsOnlyFuturePoints_keepingOrderAndSlots() {
        let now = date(2026, 12, 6, 15)
        let points = (0..<10).map { point($0, date(2026, 12, 1 + $0)) }
        let spoken = ChartPoint.spokenPoints(points, now: now, unit: .day, calendar: cal)
        #expect(spoken.map(\.slot) == Array(0...5))
        #expect(spoken.map(\.date) == points.prefix(6).map(\.date))
    }

    @Test func spokenPoints_emptyInput_givesEmptyOutput() {
        #expect(ChartPoint.spokenPoints([], now: date(2026, 12, 6), unit: .day, calendar: cal).isEmpty)
    }

    @Test func spokenPoints_allPastInput_isUnchanged() {
        let now = date(2026, 12, 6, 15)
        let points = (0..<5).map { point($0, date(2026, 7 + $0, 1)) }
        let spoken = ChartPoint.spokenPoints(points, now: now, unit: .month, calendar: cal)
        #expect(spoken.map(\.slot) == points.map(\.slot))
        #expect(spoken.map(\.grams) == points.map(\.grams))
    }
}
