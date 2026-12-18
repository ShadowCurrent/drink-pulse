import Charts
import SwiftUI

/// Stacked bars of drinks per month and type. The legend is in the By Type card around it.
struct TypesByMonthChart: View {
    let vm: InsightsViewModel
    let byMonth: DrinkTypesByMonth
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("insights.yourDrinks.byMonth.title")
                .font(.system(.headline, design: .rounded))
            if byMonth.isAverage {
                StatCaption(String(localized: "insights.yourDrinks.byMonth.average"))
            }
            chart.padding(.top, 8)
        }
    }

    // The full month name is the category: unique in the chart, and what the Audio Graph speaks.
    private var names: [String] { byMonth.months.map { vm.byMonthName($0, isAverage: byMonth.isAverage) } }

    private var chart: some View {
        let names = names
        let peak = byMonth.months.map(\.total).max() ?? 0
        return Chart(byMonth.months.indices, id: \.self) { index in
            let month = byMonth.months[index]
            ForEach(DrinkTypeGroup.chartOrder, id: \.self) { type in
                BarMark(x: .value(monthAxis, names[index]), y: .value(drinksAxis, month.count(of: type)),
                        width: .ratio(0.66))
                .foregroundStyle(type.color(scheme))
                .accessibilityHidden(true)
            }
            // One element per month, as tall as the chart: the parts of a bar are too small to touch.
            if month.total > 0 {
                BarMark(x: .value(monthAxis, names[index]), yStart: .value(drinksAxis, 0),
                        yEnd: .value(drinksAxis, peak), width: .ratio(1))
                .foregroundStyle(.clear)
                .accessibilityLabel(names[index])
                .accessibilityValue(vm.byMonthSpoken(month))
            }
        }
        .chartXScale(domain: names)
        .chartXAxis {
            AxisMarks(values: names) { value in
                // Twelve letters touch each other at accessibility sizes, so those show every third.
                if !dynamicTypeSize.isAccessibilitySize || value.index.isMultiple(of: 3) {
                    AxisValueLabel(collisionResolution: .disabled) {
                        Text(byMonth.months[value.index].start, format: .dateTime.month(.narrow))
                            .foregroundStyle(Color.dpSecondaryText)
                    }
                }
            }
        }
        // Whole drinks only: a half step on the axis means nothing.
        .chartYAxis {
            AxisMarks(values: .automatic(minimumStride: 1, desiredCount: 3)) {
                AxisGridLine()
                AxisValueLabel().foregroundStyle(Color.dpSecondaryText)
            }
        }
        .frame(height: 170)
        .accessibilityLabel(String(localized: "insights.yourDrinks.byMonth.chart.accessibilityLabel"))
    }

    private var monthAxis: String { String(localized: "insights.yourDrinks.axis.month") }
    private var drinksAxis: String { String(localized: "insights.yourDrinks.axis.drinks") }
}

#Preview {
    let vm = InsightsViewModel.preview
    vm.period = .year
    return GroupBox {
        if let byMonth = vm.yourDrinks.byMonth { TypesByMonthChart(vm: vm, byMonth: byMonth) }
    }
    .padding()
}
