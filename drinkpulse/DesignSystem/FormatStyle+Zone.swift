import Foundation

extension Date.FormatStyle {
    /// Shows a date in the time zone of `calendar`; without it the style uses the zone of the phone.
    nonisolated func inZone(of calendar: Calendar) -> Date.FormatStyle {
        var style = self
        style.timeZone = calendar.timeZone
        return style
    }
}
