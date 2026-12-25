import Accessibility
import SwiftUI

/// Audio Graph of the area chart. Data and range are in the display unit (grams / divisor,
/// exact); the y-axis title names that unit, and values are spoken by the same formatter as the
/// marks (B3, quick-261206-k7q). The caller passes only the elapsed points (B1).
struct AlcoholAreaChartAXDescriptor: AXChartDescriptorRepresentable {
    let data: [ChartPoint]
    /// Grams per display unit.
    let unitDivisor: Double
    let valueAxisTitle: String
    /// Formats grams, as for the marks.
    let formattedValue: (Double) -> String
    /// The calendar whose time zone the dates use.
    var calendar: Calendar = .current

    private var safeDivisor: Double { unitDivisor > 0 ? unitDivisor : 1.0 }

    private func dateText(_ date: Date) -> String {
        date.formatted(.dateTime.year().month(.wide).day().inZone(of: calendar))
    }

    func makeChartDescriptor() -> AXChartDescriptor {
        let xAxis = AXCategoricalDataAxisDescriptor(
            title: String(localized: "insights.chart.axis.date"),
            categoryOrder: data.map { dateText($0.date) }
        )

        let divisor = safeDivisor
        let maxValue = (data.map(\.grams).max() ?? 0) / divisor
        let yAxis = AXNumericDataAxisDescriptor(
            title: valueAxisTitle,
            range: 0...maxValue,
            gridlinePositions: []
        ) { formattedValue($0 * divisor) }

        let series = AXDataSeriesDescriptor(
            name: String(localized: "insights.section.areaChart"),
            isContinuous: true,
            dataPoints: data.map {
                .init(x: dateText($0.date), y: $0.grams / divisor)
            }
        )

        return AXChartDescriptor(
            title: String(localized: "insights.section.areaChart"),
            summary: nil,
            xAxis: xAxis,
            yAxis: yAxis,
            additionalAxes: [],
            series: [series]
        )
    }
}
