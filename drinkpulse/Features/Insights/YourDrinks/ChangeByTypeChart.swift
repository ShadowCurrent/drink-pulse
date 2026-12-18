import Charts
import SwiftUI

/// Less to the left, more to the right, one bar per drink type. At accessibility text sizes the
/// amounts need the whole width, so the rows are text only.
struct ChangeByTypeChart: View {
    let vm: InsightsViewModel
    let changes: [ConsumptionChange.TypeChange]
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .subheadline) private var rowHeight: CGFloat = 34

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(changes, id: \.type) { change in
                    VStack(alignment: .leading) {
                        Text(change.type.shortTitle).font(.subheadline)
                        Text(vm.signedAmount(change.grams))
                            .font(.system(.title3, design: .rounded, weight: .semibold))
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(change.type.shortTitle)
                    .accessibilityValue(vm.spokenAmountChange(change.grams))
                }
            }
        } else {
            // Own label column: the category axis does not centre its labels on the bars.
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(changes, id: \.type) { change in
                        Text(change.type.shortTitle).font(.subheadline).frame(maxHeight: .infinity)
                    }
                }
                .accessibilityHidden(true)
                chart
            }
            .frame(height: CGFloat(changes.count) * rowHeight)
        }
    }

    private var chart: some View {
        Chart {
            ForEach(changes, id: \.type) { change in
                BarMark(x: .value(String(localized: "insights.yourDrinks.axis.change"), change.grams),
                        y: .value(String(localized: "insights.yourDrinks.axis.type"), change.type.shortTitle),
                        height: .fixed(16))
                .foregroundStyle(change.type.color(scheme))
                .cornerRadius(4)
                .annotation(position: change.grams < 0 ? .leading : .trailing, spacing: 6) {
                    Text(vm.signedAmount(change.grams))
                        .font(.system(.footnote, design: .rounded, weight: .semibold))
                        .monospacedDigit()
                }
                .accessibilityLabel(change.type.shortTitle)
                .accessibilityValue(vm.spokenAmountChange(change.grams))
            }
            RuleMark(x: .value(String(localized: "insights.yourDrinks.axis.change"), 0))
                .lineStyle(StrokeStyle(lineWidth: 1))
                .foregroundStyle(Color.dpSecondaryText)
                .accessibilityHidden(true)
        }
        .chartXScale(domain: domain)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .accessibilityLabel(String(localized: "insights.yourDrinks.change.chart.accessibilityLabel"))
    }

    /// Always holds zero, with room for the amounts beside the longest bars.
    private var domain: ClosedRange<Double> {
        let low = min(changes.map(\.grams).min() ?? 0, 0)
        let high = max(changes.map(\.grams).max() ?? 0, 0)
        let room = max(high - low, 1) * 0.4
        return (low - room)...(high + room)
    }
}

#Preview {
    ChangeByTypeChart(vm: .preview, changes: [.init(type: .beerCider, grams: -78.9), .init(type: .wine, grams: 15.4),
                                              .init(type: .spirits, grams: 12.6)])
        .padding()
}

#Preview("AX5") {
    ChangeByTypeChart(vm: .preview, changes: [.init(type: .beerCider, grams: -78.9), .init(type: .wine, grams: 0)])
        .padding().dynamicTypeSize(.accessibility5)
}
