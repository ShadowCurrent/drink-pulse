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

    // MARK: - Last day

    private static let newYork = TestZone.calendar("America/New_York")
    private static let now = TestZone.date("America/New_York", 2026, 12, 22, 18)

    private static func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        TestZone.date("America/New_York", year, month, day, 0)
    }

    @Test func lastDay_isNow_withoutSuchADrink() {
        #expect(Self.newYork.lastDay(now: Self.now, drinkDays: []) == Self.now)
        let days = [Self.day(2026, 12, 22), Self.day(2026, 12, 21), Self.day(2025, 1, 1)]
        #expect(Self.newYork.lastDay(now: Self.now, drinkDays: days) == Self.now)
    }

    @Test func lastDay_isNow_forATimeLaterToday() {
        let tonight = TestZone.date("America/New_York", 2026, 12, 22, 23)
        #expect(Self.newYork.lastDay(now: Self.now, drinkDays: [tonight]) == Self.now)
    }

    @Test func lastDay_ignoresADrinkYearsAhead() {
        let wrong = Self.day(2030, 3, 1)
        let tomorrow = Self.day(2026, 12, 23)
        #expect(Self.newYork.lastDay(now: Self.now, drinkDays: [wrong, tomorrow]) == tomorrow)
        #expect(Self.newYork.lastDay(now: Self.now, drinkDays: [wrong]) == Self.now)
    }

    @Test func lastDay_isTheLatestDay_atMostTwoDaysAhead() {
        let days = [23, 24, 25].map { Self.day(2026, 12, $0) }
        #expect(Self.newYork.lastDay(now: Self.now, drinkDays: days) == Self.day(2026, 12, 24))
        #expect(Self.newYork.lastDay(now: Self.now, drinkDays: [days[2]]) == Self.now)
    }

    /// The clocks change on Sunday 8 March, so two days are 47 hours; and back on 1 November: 49.
    @Test func lastDay_countsDays_notHours_whenTheClocksChange() {
        let march = TestZone.date("America/New_York", 2026, 3, 7, 23, 30)
        #expect(Self.newYork.lastDay(now: march, drinkDays: [Self.day(2026, 3, 9)]) == Self.day(2026, 3, 9))
        #expect(Self.newYork.lastDay(now: march, drinkDays: [Self.day(2026, 3, 10)]) == march)
        let october = TestZone.date("America/New_York", 2026, 10, 31, 0, 30)
        #expect(Self.newYork.lastDay(now: october, drinkDays: [Self.day(2026, 11, 2)]) == Self.day(2026, 11, 2))
    }

    @Test func zoneMargin_isTwoDays() {
        #expect(Calendar.zoneMargin == 172_800)
    }
}
