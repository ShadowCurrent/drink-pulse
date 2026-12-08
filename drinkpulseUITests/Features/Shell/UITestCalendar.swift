import Foundation

/// The calendar the app runs under during UI tests (UIT-03, D-16).
///
/// `XCUIApplication.dpMake()` launches the app with `-AppleLocale en_US`, so the app's weeks start
/// on Sunday. The test runner keeps the simulator's own locale (a Monday week start on the
/// Polish-German simulator), so runner-side week and month math must use this calendar instead
/// of `Calendar.current`. The time zone stays at the default, which matches the simulator.
enum UITestCalendar {
    static var app: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: UITestLocale.english.region)
        return calendar
    }
}
