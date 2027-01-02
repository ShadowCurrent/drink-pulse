import SwiftUI
import WidgetKit

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetSummary.widgetKind, provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName(String(localized: "dashboard.section.today"))
        .description(String(localized: "widget.today.description"))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular])
    }
}

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.redactionReasons) private var redactionReasons
    let entry: TodayEntry

    /// If the system redacts an entry, show the placeholder: redaction covers only texts, and the ring and
    /// the bars would still show the level. A locked iPhone alone is no reason to redact (ADR 0026).
    private var shownContent: WidgetContent {
        redactionReasons.isDisjoint(with: [.privacy, .placeholder]) ? entry.content : .placeholder
    }

    var body: some View {
        if family.isOnLockScreen {
            LockScreenView(content: entry.content)
        } else {
            content.widgetBackground()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch shownContent {
        case .day(let day): sized(day)
        case .placeholder: sized(nil)
        // `.addDrink` is only for the Lock Screen.
        case .outdated, .addDrink: OutdatedView()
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
