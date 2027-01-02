import SwiftUI
import WidgetKit

/// Today and the last 7 days side by side (medium and large). Without a day: the placeholder.
struct AmountsRow: View {
    let day: WidgetSummary.Day?

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            column(String(localized: "dashboard.section.today"), day?.today)
            column(String(localized: "dashboard.overview.days7"), day?.sevenDays)
        }
    }

    private func column(_ title: String, _ amount: WidgetSummary.Amount?) -> some View {
        HStack(alignment: .center, spacing: 8) {
            // No spacer: it would take half of the width from a text that can shrink.
            AmountText(title: title, isInRow: true, amount: amount).frame(maxWidth: .infinity, alignment: .leading)
            if LimitRing.isShown(for: amount) { LimitRing(fraction: amount?.fraction, diameter: 52) }
        }
        .frame(maxWidth: .infinity)
    }
}

/// VoiceOver reads the title, the amount, the limit and the percent here, as one element.
struct AmountText: View {
    let title: String
    var showsTitle = true
    /// Beside another amount: the line keeps its full height when a long amount shrinks, so that the texts
    /// and the rings of both columns stay level.
    var isInRow = false
    /// Nil in the placeholder.
    let amount: WidgetSummary.Amount?

    static func detail(_ amount: WidgetSummary.Amount?) -> String {
        guard let limit = amount?.limitText else { return String(localized: "widget.pureAlcohol") }
        return String(format: String(localized: "widget.limit"), limit)
    }

    static func spoken(_ title: String, _ amount: WidgetSummary.Amount?) -> String {
        guard let amount else { return title }
        return [title, amount.text, detail(amount), amount.fraction.map(DPPercent.limitText)]
            .compactMap(\.self).joined(separator: ", ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showsTitle { Text(verbatim: title).font(.subheadline.weight(.semibold)) }
            Group {
                ZStack(alignment: .leadingFirstTextBaseline) {
                    if isInRow { Text(verbatim: "0").hidden() }
                    Text(verbatim: amount?.text ?? "00.0 g")
                }
                .font(.title.bold())
                .fontDesign(.rounded)
                .monospacedDigit()
                // "104.5 units" beside a ring at the largest text size. The priority keeps it the
                // largest text when the height is short, too.
                .minimumScaleFactor(0.4)
                .layoutPriority(1)
                Text(verbatim: Self.detail(amount)).font(.caption)
            }
            .redacted(reason: amount == nil ? .placeholder : [])
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: Self.spoken(title, amount)))
    }
}

/// The 240° arc of the Today hero, with the percent of the limit inside. Without a fraction: an empty
/// track in a neutral colour, so that it does not look like 0 %.
struct LimitRing: View {
    @Environment(\.colorScheme) private var scheme
    let fraction: Double?
    let diameter: CGFloat

    private let sweep = 240.0 / 360
    private let stroke = StrokeStyle(lineWidth: 6, lineCap: .round)

    /// The placeholder has a ring; an amount without a limit has none.
    static func isShown(for amount: WidgetSummary.Amount?) -> Bool {
        amount == nil || amount?.fraction != nil
    }

    var body: some View {
        ZStack {
            if let fraction {
                let tone = RiskLevel.from(pct: fraction).heroTone
                arc(to: 1, tone.opacity(0.2))
                if fraction > 0 {
                    arc(to: min(fraction, 1), tone).widgetAccentable()
                }
                Text(verbatim: DPPercent.limitText(fraction))
                    .font(.caption.weight(.semibold))
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(8)
            } else {
                arc(to: 1, Brand.ink(for: scheme).opacity(0.15))
            }
        }
        .frame(width: diameter, height: diameter)
        // `AmountText` reads the percent.
        .accessibilityHidden(true)
    }

    private func arc(to end: Double, _ color: Color) -> some View {
        Circle().trim(from: 0, to: sweep * end).stroke(color, style: stroke).rotationEffect(.degrees(60))
    }
}

/// The alcohol-free streak, or the alcohol-free days of this month while there is no streak.
struct AlcoholFreeRow: View {
    let day: WidgetSummary.Day?

    private var hasStreak: Bool { (day?.streakDays ?? 0) > 0 }
    private var days: Int { (hasStreak ? day?.streakDays : day?.alcoholFreeDaysThisMonth) ?? 0 }

    var body: some View {
        HStack {
            Label(hasStreak ? String(localized: "dashboard.streak.current")
                            : String(localized: "dashboard.streak.soberThisMonth"), systemImage: "leaf.fill")
            Spacer()
            // With the specifier, because Xcode guesses "%@" here and adds a second key to the catalog.
            Text("^[\(days, specifier: "%lld") day](inflect: true)")
                .fontWeight(.semibold)
                .monospacedDigit()
        }
        .font(.subheadline)
        .redacted(reason: day == nil ? .placeholder : [])
        .accessibilityElement(children: .combine)
        .accessibilityHidden(day == nil)
    }
}

/// Opens the app on Add Drink. Nothing is logged from the widget.
struct AddDrinkLink: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    var isCompact = false

    /// A tinted or clear Home Screen draws every opaque shape white, so the label would disappear on it.
    private var fill: Color { renderingMode == .fullColor ? Brand.accentFill : .white.opacity(0.2) }

    var body: some View {
        if let url = WidgetLink.addDrinkURL {
            Link(destination: url) {
                if isCompact {
                    Image(systemName: "plus")
                        .font(.headline)
                        .frame(width: 36, height: 36)
                        .background(fill, in: .circle)
                } else {
                    Label(String(localized: "addDrink.title"), systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(fill, in: .capsule)
                }
            }
            .foregroundStyle(.white)
            .accessibilityLabel(String(localized: "addDrink.title"))
        }
    }
}

/// Shown when there is nothing to show: on Today without a summary, or when it has no more days, 30 days after the
/// app was last open; on Drinks by Day when the store cannot be read.
struct OutdatedView: View {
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

extension View {
    /// The mesh of the Today hero and its text colour. The system removes the background in StandBy.
    func widgetBackground() -> some View { modifier(WidgetBackground()) }
}

private struct WidgetBackground: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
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
}
