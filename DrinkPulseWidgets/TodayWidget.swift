import SwiftUI
import WidgetKit

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetSummary.widgetKind, provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName(String(localized: "dashboard.section.today"))
        .description(String(localized: "widget.today.description"))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.redactionReasons) private var redactionReasons
    let entry: TodayEntry

    /// The Data Protection entitlement hides the content of a locked iPhone. If the system redacts an
    /// entry in another way, show the same placeholder: redaction covers only texts, and the ring and
    /// the bars would still show the level.
    private var shownContent: WidgetContent {
        redactionReasons.isDisjoint(with: [.privacy, .placeholder]) ? entry.content : .placeholder
    }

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
        switch shownContent {
        case .day(let day): sized(day)
        case .placeholder: sized(nil)
        case .outdated: OutdatedView()
        }
    }

    /// Without a day: the placeholder.
    @ViewBuilder
    private func sized(_ day: WidgetSummary.Day?) -> some View {
        switch family {
        case .systemSmall: SmallView(day: day)
        case .systemLarge: LargeView(day: day)
        default: MediumView(day: day)
        }
    }
}

private struct SmallView: View {
    let day: WidgetSummary.Day?

    private var title: String { String(localized: "dashboard.section.today") }
    private var hasRing: Bool { LimitRing.isShown(for: day?.today) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                if hasRing {
                    LimitRing(fraction: day?.today.fraction, diameter: 56)
                } else {
                    // `AmountText` reads the title.
                    Text(verbatim: title).font(.subheadline.weight(.semibold)).accessibilityHidden(true)
                }
                Spacer(minLength: 0)
                AddDrinkLink(isCompact: true)
            }
            Spacer(minLength: 4)
            AmountText(title: title, showsTitle: hasRing, amount: day?.today)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private struct MediumView: View {
    let day: WidgetSummary.Day?

    var body: some View {
        VStack(spacing: 0) {
            AmountsRow(day: day)
            Spacer(minLength: 4)
            AddDrinkLink()
        }
    }
}

private struct LargeView: View {
    let day: WidgetSummary.Day?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            AmountsRow(day: day)
            WeekChart(day: day)
            AlcoholFreeRow(day: day)
            AddDrinkLink()
        }
    }
}

/// Shown when there is no summary, or when it has no more days: 30 days after the app was last open.
private struct OutdatedView: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "arrow.clockwise").font(.title2).accessibilityHidden(true)
            Text(String(localized: "widget.outdated"))
                .font(.subheadline)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
