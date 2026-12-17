import Foundation
import Testing
import UIKit
@testable import drinkpulse

@MainActor
@Suite struct TodayToolbarItemTests {
    @Test func test_symbol_usesDayNumber_inCalendarTimeZone() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let lateEvening = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 23, minute: 30))
        )
        #expect(TodayToolbarItem.symbol(for: lateEvening, calendar: calendar) == "17.calendar")

        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Warsaw"))
        #expect(TodayToolbarItem.symbol(for: lateEvening, calendar: calendar) == "18.calendar")
    }

    @Test(arguments: 1...31)
    func test_symbol_existsForEveryDay(day: Int) throws {
        let calendar = Calendar(identifier: .gregorian)
        let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day)))
        #expect(UIImage(systemName: TodayToolbarItem.symbol(for: date, calendar: calendar)) != nil)
    }
}
