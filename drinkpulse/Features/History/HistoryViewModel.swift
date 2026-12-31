import SwiftUI

struct DaySection: Identifiable, Equatable {
    let id: Date
    /// The identity of the section in the lists. `id` is an instant, so another time zone gives the same day a
    /// new one; the rows would lose their state, and a form opened from a row would close.
    let calendarDay: DateComponents
    let title: String
    let events: [ConsumptionEvent]
}

@Observable @MainActor final class HistoryViewModel {

    /// Calendar paging range: start of the month of the earliest drink day (or of this month) … end of
    /// the last day, which is today or the later day of a drink from a zone further east
    /// (`Calendar.lastDay`). `drinkDays` are days in `calendar`. Day-stable, so `DecoratedCalendar`
    /// does not reset its range on every render.
    func calendarRange(drinkDays: [Date], now: Date, calendar: Calendar) -> DateInterval {
        let last = calendar.lastDay(now: now, drinkDays: drinkDays)
        let lastDay = calendar.dateInterval(of: .day, for: last) ?? DateInterval(start: last, duration: 0)
        let first = drinkDays.min().map { min($0, now) } ?? now
        let start = calendar.dateInterval(of: .month, for: first)?.start ?? calendar.startOfDay(for: now)
        return DateInterval(start: start, end: lastDay.end)
    }

    /// The drinks of the visible month and of the selected day by their own day. `fetched` comes from a
    /// query by instant that is wider on both sides.
    static func calendarEvents(
        _ fetched: [ConsumptionEvent],
        month: Date,
        selectedDay: Date,
        calendar: Calendar
    ) -> [ConsumptionEvent] {
        fetched.filter {
            let day = $0.day(in: calendar)
            return calendar.isDate(day, equalTo: month, toGranularity: .month)
                || calendar.isDate(day, inSameDayAs: selectedDay)
        }
    }

    /// Groups by the drink's own day; inside a day the order of `events` stays.
    func daySections(
        _ events: [ConsumptionEvent],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [DaySection] {
        let todayStart = calendar.startOfDay(for: now)
        let yesterdayStart = calendar.date(byAdding: .day, value: -1, to: todayStart)
        let dict = Dictionary(grouping: events) { $0.day(in: calendar) }
        return dict
            .sorted { $0.key > $1.key }
            .map { day, dayEvents in
                DaySection(
                    id: day,
                    calendarDay: calendar.dateComponents([.era, .year, .month, .day], from: day),
                    title: sectionTitle(for: day, todayStart: todayStart, yesterdayStart: yesterdayStart,
                                        calendar: calendar),
                    events: dayEvents
                )
            }
    }

    /// "Today", "Yesterday", else wide weekday + day + abbreviated month; the year only when
    /// the day is outside the current year (plan 0045, D0045-2).
    func sectionTitle(for day: Date, todayStart: Date, yesterdayStart: Date?, calendar: Calendar) -> String {
        if day == todayStart { return String(localized: "history.today") }
        if let yesterdayStart, day == yesterdayStart { return String(localized: "history.yesterday") }
        let style = Date.FormatStyle.dateTime.weekday(.wide).day().month(.abbreviated).inZone(of: calendar)
        if calendar.isDate(day, equalTo: todayStart, toGranularity: .year) {
            return day.formatted(style)
        }
        return day.formatted(style.year())
    }
}
