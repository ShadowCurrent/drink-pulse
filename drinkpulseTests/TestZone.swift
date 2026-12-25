import Foundation

/// Calendars and dates of a named time zone, so that a test does not depend on the zone of the Mac.
enum TestZone {
    static func calendar(_ id: String, firstWeekday: Int = 2) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US_POSIX")
        calendar.timeZone = TimeZone(identifier: id)!
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    static func date(_ id: String, _ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0) -> Date {
        calendar(id).date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
}
