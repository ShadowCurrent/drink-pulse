import Charts
import SwiftUI

/// The calendar week, as This Week on Today: bars in the risk tone and a dashed daily limit. VoiceOver
/// reads it as one element. Without a day: one plain block, because missing bars would look like 0.
struct WeekChart: View {
    @Environment(\.colorScheme) private var scheme
    let day: WidgetSummary.Day?

    /// Empty days still draw a sliver, so that the week reads as seven slots.
    private static let sliver = 0.05

    var body: some View {
        if let day {
            chart(day)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(String(localized: "widget.week.accessibilityLabel"))
                // Empty without a limit.
                .accessibilityValue(Text(day.daysOverLimit.map(WidgetSummary.Day.spokenDaysOverLimit) ?? ""))
        } else {
            RoundedRectangle(cornerRadius: 8)
                .fill(Brand.ink(for: scheme).opacity(0.15))
                .accessibilityHidden(true)
        }
    }

    /// The index is x, because the letters "T" and "S" appear twice. As text, so that the chart has one
    /// band per day and the bar width can be a part of it.
    private func chart(_ day: WidgetSummary.Day) -> some View {
        Chart {
            ForEach(Array(day.week.enumerated()), id: \.offset) { index, bar in
                BarMark(x: .value("Day", String(index)), y: .value("Height", max(bar.height, Self.sliver)),
                        width: .ratio(0.6))
                    .foregroundStyle(color(for: bar))
                    .cornerRadius(4)
            }
            if let limit = day.limitHeight {
                RuleMark(y: .value("Limit", limit))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .foregroundStyle(Brand.ink(for: scheme).opacity(0.6))
            }
        }
        .chartYScale(domain: 0...1)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let index = value.as(String.self).flatMap(Int.init), day.week.indices.contains(index) {
                        Text(verbatim: day.week[index].label).foregroundStyle(Brand.ink(for: scheme))
                    }
                }
            }
        }
    }

    private func color(for bar: WidgetSummary.Bar) -> Color {
        guard bar.hasAlcohol else { return Brand.ink(for: scheme).opacity(bar.isFuture ? 0.06 : 0.15) }
        guard let fraction = bar.fraction else { return Brand.accent }
        return RiskLevel.from(pct: fraction).heroTone
    }
}
