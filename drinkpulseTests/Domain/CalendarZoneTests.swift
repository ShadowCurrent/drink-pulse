import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct CalendarZoneTests {
    @Test(arguments: [
        ("Europe/Warsaw", 2026, 12, 24, 23, 30, "Europe/Istanbul"),
        ("Europe/Istanbul", 2026, 12, 25, 0, 30, "Europe/Warsaw"),
        ("America/New_York", 2026, 12, 24, 20, 0, "Europe/Warsaw"),
        ("Europe/Warsaw", 2026, 12, 25, 3, 0, "America/New_York"),
        ("Europe/Warsaw", 2026, 9, 6, 12, 0, "America/Santiago"),   // no midnight there that day
        ("America/Santiago", 2026, 9, 6, 1, 30, "Europe/Warsaw"),
        ("Africa/Cairo", 2026, 4, 24, 1, 15, "Europe/Warsaw"),
        ("Pacific/Kiritimati", 2027, 1, 1, 0, 30, "Pacific/Pago_Pago"),
    ])
    func day_keepsYearMonthAndDay(zone: String, y: Int, m: Int, d: Int, h: Int, min: Int, phone: String) throws {
        let calendar = TestZone.calendar(phone)
        let day = calendar.day(of: TestZone.date(zone, y, m, d, h, min), in: try #require(TimeZone(identifier: zone)))
        #expect(calendar.dateComponents([.year, .month, .day], from: day) == DateComponents(year: y, month: m, day: d))
        #expect(calendar.startOfDay(for: day) == day)
    }

    @Test func withZone_changesOnlyTheZone() throws {
        let warsaw = TestZone.calendar("Europe/Warsaw", firstWeekday: 7)
        let tokyo = warsaw.with(zone: try #require(TimeZone(identifier: "Asia/Tokyo")))
        #expect(tokyo == TestZone.calendar("Asia/Tokyo", firstWeekday: 7))
    }
}
