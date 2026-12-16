import Foundation
import Testing
@testable import drinkpulse

struct ReminderWeekdaysTests {

    private let friday = ReminderWeekdays(weekday: 6)
    private let saturday = ReminderWeekdays(weekday: 7)

    private func makeCalendar(firstWeekday: Int) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    // MARK: - Mask

    @Test func rawValues_arePersistedBitsPerWeekday() {
        #expect((1...7).map { ReminderWeekdays(weekday: $0).rawValue } == [1, 2, 4, 8, 16, 32, 64])
        #expect(ReminderWeekdays.everyDay.rawValue == 127)
    }

    @Test(arguments: [0, 8, -1, 100])
    func weekdayOutsideTheWeek_isEmpty(weekday: Int) {
        #expect(ReminderWeekdays(weekday: weekday).isEmpty)
        #expect(!ReminderWeekdays.everyDay.contains(weekday: weekday))
    }

    @Test(arguments: [0, 128, 256 + 512, Int.min])
    func normalized_withoutAnyValidDay_isEveryDay(rawValue: Int) {
        #expect(ReminderWeekdays(rawValue: rawValue).normalized == .everyDay)
    }

    @Test func normalized_dropsInvalidBits_andKeepsValidDays() {
        #expect(ReminderWeekdays(rawValue: 32 + 128).normalized == friday)
        #expect(ReminderWeekdays(rawValue: 32 + 64).normalized == [friday, saturday])
    }

    // MARK: - Stored value

    @Test func stored_missingKey_isEveryDay() throws {
        let defaults = try #require(UserDefaults(suiteName: "test.reminderWeekdays.\(UUID().uuidString)"))
        #expect(ReminderWeekdays.stored(in: defaults) == .everyDay)
    }

    @Test(arguments: [(0, 127), (128, 127), (96, 96)])
    func stored_returnsNormalizedMask(rawValue: Int, expected: Int) throws {
        let defaults = try #require(UserDefaults(suiteName: "test.reminderWeekdays.\(UUID().uuidString)"))
        defaults.set(rawValue, forKey: "dp_reminder_weekdays")
        #expect(ReminderWeekdays.stored(in: defaults).rawValue == expected)
    }

    // MARK: - Last-day rule

    @Test func toggling_addsAndRemovesADay() {
        #expect(friday.toggling(weekday: 7) == [friday, saturday])
        #expect(ReminderWeekdays([friday, saturday]).toggling(weekday: 7) == friday)
    }

    @Test(arguments: 1...7)
    func toggling_theLastSelectedDay_keepsIt(weekday: Int) {
        let only = ReminderWeekdays(weekday: weekday)
        #expect(only.toggling(weekday: weekday) == only)
    }

    @Test func toggling_fromAnInvalidMask_startsFromEveryDay() {
        #expect(ReminderWeekdays(rawValue: 0).toggling(weekday: 1).rawValue == 126)
    }

    // MARK: - Order

    @Test func orderedWeekdays_startAtTheCalendarsFirstWeekday() {
        #expect(ReminderWeekdays.orderedWeekdays(calendar: makeCalendar(firstWeekday: 1)) == [1, 2, 3, 4, 5, 6, 7])
        #expect(ReminderWeekdays.orderedWeekdays(calendar: makeCalendar(firstWeekday: 2)) == [2, 3, 4, 5, 6, 7, 1])
        #expect(ReminderWeekdays.orderedWeekdays(calendar: makeCalendar(firstWeekday: 7)) == [7, 1, 2, 3, 4, 5, 6])
    }

    // MARK: - Summary

    @Test func summary_allDays_isEveryDay() {
        #expect(ReminderWeekdays.everyDay.summary(calendar: makeCalendar(firstWeekday: 2)) == "Every Day")
    }

    @Test func summary_listsShortNames_inCalendarOrder() {
        let days: ReminderWeekdays = [ReminderWeekdays(weekday: 1), friday]
        #expect(days.summary(calendar: makeCalendar(firstWeekday: 1)) == "Sun, Fri")
        #expect(days.summary(calendar: makeCalendar(firstWeekday: 2)) == "Fri, Sun")
        #expect(friday.summary(calendar: makeCalendar(firstWeekday: 2)) == "Fri")
    }
}
