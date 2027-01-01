import AppIntents
import WidgetKit

/// Prototype only: the sample data to show, chosen with Edit Widget on the Home Screen. The real
/// widget has no configuration and reads the summary that the app writes.
enum SampleState: String, AppEnum {
    case withinLimit, overLimit, alcoholFree, noProfile, outdated

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sample Data"
    static let caseDisplayRepresentations: [SampleState: DisplayRepresentation] = [
        .withinLimit: "Near the limit",
        .overLimit: "Over the limit",
        .alcoholFree: "Alcohol-free",
        .noProfile: "No profile",
        .outdated: "Not opened for 30 days",
    ]
}

struct SampleStateIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Sample Data"

    @Parameter(title: "State", default: .withinLimit)
    var state: SampleState
}

struct DayAmount: Identifiable {
    var id: Date { day }
    let day: Date
    let grams: Double
    let isFuture: Bool
}

struct TodayEntry: TimelineEntry {
    let date: Date
    let todayGrams: Double
    let sevenDayGrams: Double
    /// Nil without a profile, as in the app: amounts only, no limit and no status.
    let dailyLimit: Double?
    let weeklyLimit: Double?
    let week: [DayAmount]
    let streakDays: Int
    let isOutdated: Bool

    init(state: SampleState, date: Date = .now, calendar: Calendar = .current) {
        // Today first, then the days before it.
        let amounts: [Double] = switch state {
        case .withinLimit, .noProfile, .outdated: [20, 0, 33, 0, 12, 0, 0]
        case .overLimit: [44, 20, 33, 0, 40, 24, 20]
        case .alcoholFree: [0, 0, 0, 0, 0, 16, 20]
        }
        let today = calendar.startOfDay(for: date)
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        self.date = date
        todayGrams = amounts[0]
        sevenDayGrams = amounts.reduce(0, +)
        dailyLimit = state == .noProfile ? nil : 24
        weeklyLimit = state == .noProfile ? nil : 168
        week = (0..<7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: weekStart),
                  let daysAgo = calendar.dateComponents([.day], from: day, to: today).day else { return nil }
            return DayAmount(day: day, grams: amounts.indices.contains(daysAgo) ? amounts[daysAgo] : 0,
                             isFuture: daysAgo < 0)
        }
        streakDays = state == .alcoholFree ? 4 : 0
        isOutdated = state == .outdated
    }
}

struct SampleProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> TodayEntry { TodayEntry(state: .withinLimit) }

    func snapshot(for configuration: SampleStateIntent, in context: Context) async -> TodayEntry {
        TodayEntry(state: configuration.state)
    }

    func timeline(for configuration: SampleStateIntent, in context: Context) async -> Timeline<TodayEntry> {
        Timeline(entries: [TodayEntry(state: configuration.state)], policy: .never)
    }
}
