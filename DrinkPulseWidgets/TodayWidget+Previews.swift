import SwiftUI
import WidgetKit

private extension TodayEntry {
    static func day(_ summary: WidgetSummary) -> TodayEntry {
        TodayEntry(date: .now, content: summary.days.first.map(WidgetContent.day) ?? .outdated)
    }

    /// Within the limit, over the limit, alcohol-free streak, no profile, outdated, placeholder, and the
    /// longest texts.
    static var states: [TodayEntry] {
        [
            day(.sample()),
            day(.sample(grams: [44, 20, 33, 0, 40, 24, 20])),
            day(.sample(grams: [0, 0, 0, 0, 0, 16, 20])),
            day(.sample(dailyLimit: nil, weeklyLimit: nil)),
            TodayEntry(date: .now, content: .outdated),
            TodayEntry(date: .now, content: .placeholder),
            day(.sample(grams: [14.5, 20, 18.5, 10, 15, 14.5, 12], dailyLimit: 2, weeklyLimit: 14, unit: "units")),
        ]
    }
}

#Preview("Small", as: .systemSmall) { TodayWidget() } timeline: {
    for entry in TodayEntry.states { entry }
}

#Preview("Medium", as: .systemMedium) { TodayWidget() } timeline: {
    for entry in TodayEntry.states { entry }
}

#Preview("Large", as: .systemLarge) { TodayWidget() } timeline: {
    for entry in TodayEntry.states { entry }
}

#Preview("Lock Screen, circular", as: .accessoryCircular) { TodayWidget() } timeline: {
    for entry in TodayEntry.states { entry }
    TodayEntry(date: .now, content: .addDrink)
}

#Preview("Lock Screen, rectangular", as: .accessoryRectangular) { TodayWidget() } timeline: {
    for entry in TodayEntry.states { entry }
    TodayEntry(date: .now, content: .addDrink)
}
