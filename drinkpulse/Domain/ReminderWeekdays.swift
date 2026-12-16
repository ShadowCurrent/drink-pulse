import Foundation

/// The weekdays on which the log reminder fires, stored as a bit mask under
/// `AppStorageKeys.reminderWeekdays`. Weekday numbers follow `Calendar`: 1 = Sunday ... 7 = Saturday.
nonisolated struct ReminderWeekdays: OptionSet, Hashable, Sendable {
    let rawValue: Int

    static let everyDay = ReminderWeekdays(rawValue: 0b111_1111)

    init(rawValue: Int) {
        self.rawValue = rawValue
    }

    /// One day, or the empty set for a number outside 1...7.
    init(weekday: Int) {
        self.init(rawValue: (1...7).contains(weekday) ? 1 << (weekday - 1) : 0)
    }

    /// The stored days; a missing key counts as every day.
    static func stored(in defaults: UserDefaults) -> ReminderWeekdays {
        guard let mask = defaults.object(forKey: AppStorageKeys.reminderWeekdays) as? Int else { return .everyDay }
        return ReminderWeekdays(rawValue: mask).normalized
    }

    /// Valid days only. A mask without any valid day means every day, because the main toggle,
    /// not an empty selection, turns the reminder off.
    var normalized: ReminderWeekdays {
        let valid = intersection(.everyDay)
        return valid.isEmpty ? .everyDay : valid
    }

    func contains(weekday: Int) -> Bool {
        !isDisjoint(with: ReminderWeekdays(weekday: weekday))
    }

    /// Adds or removes a day. The last selected day stays selected.
    func toggling(weekday: Int) -> ReminderWeekdays {
        let toggled = normalized.symmetricDifference(ReminderWeekdays(weekday: weekday))
        return toggled.isEmpty ? normalized : toggled
    }

    /// Weekday numbers in the order of the user's calendar.
    static func orderedWeekdays(calendar: Calendar = .current) -> [Int] {
        (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }

    /// "Every Day", or the short day names in calendar order ("Fri, Sat").
    func summary(calendar: Calendar = .current) -> String {
        let days = normalized
        if days == .everyDay { return String(localized: "settings.reminder.days.everyDay") }
        return Self.orderedWeekdays(calendar: calendar)
            .filter { days.contains(weekday: $0) }
            .map { calendar.shortStandaloneWeekdaySymbols[$0 - 1] }
            .joined(separator: ", ")
    }
}
