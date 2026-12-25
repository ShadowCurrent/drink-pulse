import Foundation

extension ConsumptionEvent {
    /// The zone the drink was logged in, or the zone of `calendar` when none or an unknown one is stored.
    func timeZone(in calendar: Calendar) -> TimeZone {
        timeZoneIdentifier.flatMap(TimeZone.init(identifier:)) ?? calendar.timeZone
    }

    /// The day the drink belongs to, as a start of day in `calendar`.
    func day(in calendar: Calendar) -> Date {
        calendar.day(of: consumptionDate, in: timeZone(in: calendar))
    }
}
