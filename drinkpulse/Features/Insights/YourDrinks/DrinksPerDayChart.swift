import Charts
import SwiftUI

/// Days with one, two, three, and four or more drinks.
struct DrinksPerDayChart: View {
    /// Four counts of days.
    let buckets: [Int]
    @ScaledMetric(relativeTo: .subheadline) private var height: CGFloat = 140
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The first bar names the units. At accessibility sizes the words do not fit above and below a
    /// bar, and the sentence over the chart names them.
    private var namesUnits: Bool { !dynamicTypeSize.isAccessibilitySize }

    private var labels: [String] {
        [namesUnits ? String(localized: "insights.yourDrinks.phrase.drinks \(1)") : "1", "2", "3",
         String(localized: "insights.yourDrinks.several.fourOrMore")]
    }

    private func spokenLabel(_ index: Int) -> String {
        index == 3 ? String(localized: "insights.yourDrinks.several.four.accessibilityLabel")
            : String(localized: "insights.yourDrinks.phrase.drinks \(index + 1)")
    }

    private func days(_ count: Int) -> String {
        String(localized: "insights.yourDrinks.phrase.days \(count)")
    }

    var body: some View {
        Chart(buckets.indices, id: \.self) { index in
            BarMark(x: .value(String(localized: "insights.yourDrinks.axis.drinks"), labels[index]),
                    y: .value(String(localized: "insights.yourDrinks.axis.days"), buckets[index]),
                    width: .ratio(0.7))
            .foregroundStyle(Brand.accent)
            .cornerRadius(6)
            .annotation(position: .top, spacing: 4) {
                Text(index == 0 && namesUnits ? days(buckets[index]) : "\(buckets[index])")
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .monospacedDigit()
            }
            .accessibilityLabel(spokenLabel(index))
            .accessibilityValue(days(buckets[index]))
        }
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks { AxisValueLabel().font(.subheadline).foregroundStyle(Color.dpSecondaryText) }
        }
        .frame(height: height)
        .accessibilityLabel(String(localized: "insights.yourDrinks.several.chart.accessibilityLabel"))
    }
}

#Preview {
    DrinksPerDayChart(buckets: [2, 1, 2, 0]).padding()
}

#Preview("AX5") {
    DrinksPerDayChart(buckets: [12, 8, 4, 1]).padding().dynamicTypeSize(.accessibility5)
}
