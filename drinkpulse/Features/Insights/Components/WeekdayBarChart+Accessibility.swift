import Accessibility
import SwiftUI

/// Audio Graph of Weekday Patterns. Data and range are in the display unit (average grams /
/// divisor, exact); the y-axis title names that unit, and values are spoken by the same formatter
/// as the bars and the area chart (B3, quick-261206-k7q).
struct WeekdayBarChartAXDescriptor: AXChartDescriptorRepresentable {
    let bars: [WeekdayBar]
    /// Grams per display unit.
    let unitDivisor: Double
    let valueAxisTitle: String
    /// Formats grams, as for the bars.
    let formattedValue: (Double) -> String

    private var safeDivisor: Double { unitDivisor > 0 ? unitDivisor : 1.0 }

    func makeChartDescriptor() -> AXChartDescriptor {
        let xAxis = AXCategoricalDataAxisDescriptor(
            title: String(localized: "insights.chart.axis.weekday"),
            categoryOrder: bars.map(\.label)
        )

        let divisor = safeDivisor
        let maxValue = bars.map { $0.averageGrams / divisor }.max() ?? 0
        let yAxis = AXNumericDataAxisDescriptor(
            title: valueAxisTitle,
            range: 0...maxValue,
            gridlinePositions: []
        ) { formattedValue($0 * divisor) }

        let series = AXDataSeriesDescriptor(
            name: String(localized: "insights.section.weekdayPatterns"),
            isContinuous: false,
            dataPoints: bars.map {
                .init(x: $0.label, y: $0.averageGrams / divisor)
            }
        )

        return AXChartDescriptor(
            title: String(localized: "insights.section.weekdayPatterns"),
            summary: nil,
            xAxis: xAxis,
            yAxis: yAxis,
            additionalAxes: [],
            series: [series]
        )
    }
}
