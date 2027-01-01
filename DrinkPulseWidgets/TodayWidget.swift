import SwiftUI
import WidgetKit

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "TodayWidget", intent: SampleStateIntent.self, provider: SampleProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName("Today")
        .description("Your alcohol today and in the last 7 days.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let entry: TodayEntry

    var body: some View {
        content
            .foregroundStyle(Brand.ink(for: scheme))
            .containerBackground(for: .widget) {
                MeshGradient(width: 3, height: 3,
                             points: [[0, 0], [0.5, 0], [1, 0],
                                      [0, 0.5], [0.6, 0.45], [1, 0.5],
                                      [0, 1], [0.5, 1], [1, 1]],
                             colors: Brand.heroMesh(for: scheme))
            }
    }

    @ViewBuilder
    private var content: some View {
        if entry.isOutdated {
            OutdatedView()
        } else {
            switch family {
            case .systemSmall: SmallView(entry: entry)
            case .systemLarge: LargeView(entry: entry)
            default: MediumView(entry: entry)
            }
        }
    }
}

private struct SmallView: View {
    let entry: TodayEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                if let limit = entry.dailyLimit {
                    LimitRing(fraction: entry.todayGrams / limit, diameter: 56)
                } else {
                    Text("Today").font(.subheadline.weight(.semibold))
                }
                Spacer(minLength: 0)
                AddDrinkLink(isCompact: true)
            }
            Spacer(minLength: 4)
            AmountText(title: entry.dailyLimit == nil ? nil : "Today", grams: entry.todayGrams, limit: entry.dailyLimit)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private struct MediumView: View {
    let entry: TodayEntry

    var body: some View {
        VStack(spacing: 0) {
            AmountsRow(entry: entry)
            Spacer(minLength: 4)
            AddDrinkLink()
        }
    }
}

private struct LargeView: View {
    let entry: TodayEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            AmountsRow(entry: entry)
            WeekChart(entry: entry)
            HStack {
                Label("Alcohol-free streak", systemImage: "leaf.fill")
                Spacer()
                Text("^[\(entry.streakDays) day](inflect: true)")
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .privacySensitive()
            }
            .font(.subheadline)
            AddDrinkLink()
        }
    }
}

/// Shown when the summary of the app has no more days: 30 days after the app was last open.
private struct OutdatedView: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "arrow.clockwise").font(.title2)
            Text("Open DrinkPulse to update")
                .font(.subheadline)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview("Small", as: .systemSmall) { TodayWidget() } timeline: {
    TodayEntry(state: .withinLimit)
    TodayEntry(state: .overLimit)
    TodayEntry(state: .alcoholFree)
    TodayEntry(state: .noProfile)
    TodayEntry(state: .outdated)
}

#Preview("Medium", as: .systemMedium) { TodayWidget() } timeline: {
    TodayEntry(state: .withinLimit)
    TodayEntry(state: .overLimit)
    TodayEntry(state: .alcoholFree)
    TodayEntry(state: .noProfile)
    TodayEntry(state: .outdated)
}

#Preview("Large", as: .systemLarge) { TodayWidget() } timeline: {
    TodayEntry(state: .withinLimit)
    TodayEntry(state: .overLimit)
    TodayEntry(state: .alcoholFree)
    TodayEntry(state: .noProfile)
    TodayEntry(state: .outdated)
}
