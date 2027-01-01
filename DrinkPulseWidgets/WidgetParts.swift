import Charts
import SwiftUI
import WidgetKit

/// Today and the last 7 days side by side (medium and large).
struct AmountsRow: View {
    let entry: TodayEntry

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            column("Today", grams: entry.todayGrams, limit: entry.dailyLimit)
            column("7 Days", grams: entry.sevenDayGrams, limit: entry.weeklyLimit)
        }
    }

    private func column(_ title: String, grams: Double, limit: Double?) -> some View {
        HStack(alignment: .center, spacing: 8) {
            AmountText(title: title, grams: grams, limit: limit)
            Spacer(minLength: 0)
            if let limit { LimitRing(fraction: grams / limit, diameter: 52) }
        }
        .frame(maxWidth: .infinity)
    }
}

struct AmountText: View {
    let title: String?
    let grams: Double
    let limit: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title { Text(title).font(.subheadline.weight(.semibold)) }
            Text("\(Int(grams)) g")
                .font(.title.bold())
                .fontDesign(.rounded)
                .monospacedDigit()
                .privacySensitive()
            Text(limit.map { "of \(Int($0)) g limit" } ?? "pure alcohol").font(.caption)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }
}

/// The 240° arc of the Today hero, with the percent of the limit inside.
struct LimitRing: View {
    let fraction: Double
    let diameter: CGFloat

    private var tone: Color { RiskLevel.from(pct: fraction).heroTone }
    private let sweep = 240.0 / 360
    private let stroke = StrokeStyle(lineWidth: 6, lineCap: .round)

    var body: some View {
        ZStack {
            Circle().trim(from: 0, to: sweep).stroke(tone.opacity(0.2), style: stroke)
                .rotationEffect(.degrees(60))
            if fraction > 0 {
                Circle().trim(from: 0, to: sweep * min(fraction, 1)).stroke(tone, style: stroke)
                    .rotationEffect(.degrees(60))
                    .widgetAccentable()
            }
            Text(verbatim: DPPercent.limitText(fraction))
                .font(.caption.weight(.semibold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(8)
        }
        .frame(width: diameter, height: diameter)
        .privacySensitive()
        .accessibilityElement()
        .accessibilityLabel("Limit")
        .accessibilityValue(DPPercent.limitText(fraction))
    }
}

/// Opens the app on Add Drink. Nothing is logged from the widget.
struct AddDrinkLink: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    var isCompact = false

    /// A tinted or clear Home Screen draws every opaque shape white, so the label would disappear on it.
    private var fill: Color { renderingMode == .fullColor ? Brand.accentFill : .white.opacity(0.2) }

    var body: some View {
        if let url = URL(string: "drinkpulse://add-drink") {
            Link(destination: url) {
                if isCompact {
                    Image(systemName: "plus")
                        .font(.headline)
                        .frame(width: 36, height: 36)
                        .background(fill, in: .circle)
                } else {
                    Label("Add Drink", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(fill, in: .capsule)
                }
            }
            .foregroundStyle(.white)
            .accessibilityLabel("Add Drink")
        }
    }
}

/// The calendar week, as This Week on Today: bars in the risk tone and a dashed daily limit.
struct WeekChart: View {
    @Environment(\.colorScheme) private var scheme
    let entry: TodayEntry

    private var top: Double { max(entry.week.map(\.grams).max() ?? 0, entry.dailyLimit ?? 0, 1) }

    var body: some View {
        Chart {
            ForEach(entry.week) { item in
                BarMark(x: .value("Day", item.day, unit: .day), y: .value("Grams", max(item.grams, top * 0.05)),
                        width: .ratio(0.6))
                    .foregroundStyle(color(for: item))
                    .cornerRadius(4)
            }
            if let limit = entry.dailyLimit {
                RuleMark(y: .value("Daily limit", limit))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .foregroundStyle(Brand.ink(for: scheme).opacity(0.6))
            }
        }
        .chartYScale(domain: 0...top)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) {
                AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                    .foregroundStyle(Brand.ink(for: scheme))
            }
        }
        .privacySensitive()
    }

    private func color(for item: DayAmount) -> Color {
        guard item.grams > 0 else { return Brand.ink(for: scheme).opacity(item.isFuture ? 0.06 : 0.15) }
        guard let limit = entry.dailyLimit else { return Brand.accent }
        return RiskLevel.from(pct: item.grams / limit).heroTone
    }
}
