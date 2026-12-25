import Foundation

/// What the History calendar shows: the selected day and a date in the visible month.
struct HistoryCalendarPosition: Equatable {
    var selectedDay: Date
    var visibleMonth: Date

    /// The same position after the phone changed its time zone. The days are instants (start of day), so they have to be
    /// worked out again for the new calendar: today stays today, any other day keeps its year, month and day.
    /// In the same zone nothing changes, so a new day alone keeps the selected day.
    func moved(from old: Calendar, oldNow: Date, to new: Calendar, now: Date) -> HistoryCalendarPosition {
        guard old.timeZone != new.timeZone else { return self }
        let isToday = old.isDate(selectedDay, inSameDayAs: oldNow)
        let showsCurrentMonth = old.isDate(visibleMonth, equalTo: oldNow, toGranularity: .month)
        return HistoryCalendarPosition(
            selectedDay: isToday ? new.startOfDay(for: now) : new.day(of: selectedDay, in: old.timeZone),
            visibleMonth: isToday && showsCurrentMonth ? now : new.day(of: visibleMonth, in: old.timeZone)
        )
    }

    /// Whether the calendar can show this position. The visible month counts as a whole, because a
    /// date in it can lie after the last day of the range.
    func isInside(_ range: DateInterval, calendar: Calendar) -> Bool {
        let month = calendar.dateInterval(of: .month, for: visibleMonth)?.start ?? visibleMonth
        return min(selectedDay, month) >= range.start && max(selectedDay, month) < range.end
    }
}
