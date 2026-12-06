import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// Pins `monthlyBuckets` (Year and All Time series) across its move onto `Calendar.days(in:)`.
/// The VM calendar is `Calendar.current`, so DST-at-midnight is covered in `CalendarDaysTests`, not here.
@MainActor
extension InsightsViewModelTests {

    private func noon(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private func monthStart(_ year: Int, _ month: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: 1))!
    }

    private func bucketEvent(at date: Date, grams: Double, in context: ModelContext) -> ConsumptionEvent {
        let abv = grams / (500 * 0.789)
        let e = ConsumptionEvent(consumptionDate: date, volumeMl: 500, abv: abv, category: .beer, icon: "🍺")
        context.insert(e)
        return e
    }

    private func isClose(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 0.0001 }

    @Test func seriesData_year_bucketsCountFirstAndLastDayOfRange() throws {
        let c = try makeContainer()
        let vm = makeVM()
        vm.period = .year
        vm.now = noon(2026, 6, 15)
        vm.events = [
            bucketEvent(at: noon(2025, 1, 1), grams: 10, in: c.mainContext),
            bucketEvent(at: noon(2025, 1, 31), grams: 5, in: c.mainContext),
            bucketEvent(at: noon(2025, 12, 31), grams: 20, in: c.mainContext),
        ]
        vm.navigatePrev()
        let points = vm.seriesData
        #expect(points.count == 12)
        #expect(points.first?.date == monthStart(2025, 1))
        #expect(isClose(points.first?.grams ?? -1, 15))
        #expect(points.last?.date == monthStart(2025, 12))
        #expect(isClose(points.last?.grams ?? -1, 20))
        #expect(isClose(points.reduce(0) { $0 + $1.grams }, 35))
    }

    @Test func seriesData_allTime_includesUpperBoundDay() throws {
        let c = try makeContainer()
        let vm = makeVM()
        vm.period = .allTime
        vm.now = noon(2025, 3, 1)
        vm.events = [
            bucketEvent(at: noon(2025, 1, 31), grams: 10, in: c.mainContext),
            bucketEvent(at: noon(2025, 3, 1), grams: 20, in: c.mainContext),
        ]
        let points = vm.seriesData
        #expect(points.map(\.date) == [monthStart(2025, 1), monthStart(2025, 2), monthStart(2025, 3)])
        #expect(points.count == 3 && zip(points.map(\.grams), [10.0, 0, 20]).allSatisfy { isClose($0, $1) })
    }
}
