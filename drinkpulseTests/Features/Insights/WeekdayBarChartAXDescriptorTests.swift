import Testing
import Accessibility
import Foundation
@testable import drinkpulse

@MainActor
struct WeekdayBarChartAXDescriptorTests {

    /// Averages are multiples of 8, so dividing by 1 or 8 is exact in binary.
    private func makeBars() -> [WeekdayBar] {
        ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"].enumerated().map { i, label in
            WeekdayBar(weekdayIndex: i, label: label, averageGrams: Double(i) * 8, riskLevel: .safe)
        }
    }

    private func makeDescriptor(
        _ bars: [WeekdayBar],
        unitDivisor: Double = 1,
        valueAxisTitle: String = "Grams",
        formattedValue: @escaping (Double) -> String = { "\($0) g" }
    ) -> WeekdayBarChartAXDescriptor {
        WeekdayBarChartAXDescriptor(bars: bars, unitDivisor: unitDivisor, valueAxisTitle: valueAxisTitle,
                                    formattedValue: formattedValue)
    }

    private func rawY(_ point: AXDataPoint) -> Double? {
        (point.yValue as AnyObject?)?.value(forKey: "number") as? Double
    }

    @Test func makeChartDescriptor_dataPointCountMatchesSevenBars() {
        let chartDescriptor = makeDescriptor(makeBars()).makeChartDescriptor()

        #expect(chartDescriptor.series.first?.dataPoints.count == 7)
    }

    @Test func makeChartDescriptor_yValuesAreDivisorAdjusted_neverRawAverageGrams() {
        let bars = makeBars()
        let unitDivisor = 8.0

        let chartDescriptor = makeDescriptor(bars, unitDivisor: unitDivisor).makeChartDescriptor()
        let dataPoints = chartDescriptor.series.first?.dataPoints ?? []

        #expect(dataPoints.count == bars.count)
        for (i, point) in dataPoints.enumerated() {
            #expect(rawY(point) == bars[i].averageGrams / unitDivisor)
        }
    }

    @Test func makeChartDescriptor_yAxisTitleIsInjectedTitle() {
        let chartDescriptor = makeDescriptor(makeBars(), valueAxisTitle: "Units").makeChartDescriptor()

        #expect(chartDescriptor.yAxis?.title == "Units")
    }

    @Test func makeChartDescriptor_providerUsesInjectedFormatter_withGrams() {
        var received: [Double] = []

        let chartDescriptor = makeDescriptor(makeBars(), unitDivisor: 8, formattedValue: { grams in
            received.append(grams)
            return "MARKER-VALUE"
        }).makeChartDescriptor()
        // The framework may call the provider while building the axis; only the explicit call counts.
        received.removeAll()
        let spoken = chartDescriptor.yAxis?.valueDescriptionProvider(1.5)

        #expect(spoken == "MARKER-VALUE")
        #expect(received == [12])
    }

    @Test func makeChartDescriptor_categoryOrderMatchesBarLabelsInOrder() {
        let bars = makeBars()

        let chartDescriptor = makeDescriptor(bars).makeChartDescriptor()
        let xAxis = chartDescriptor.xAxis as? AXCategoricalDataAxisDescriptor

        #expect(xAxis?.categoryOrder == bars.map(\.label))
    }

    @Test func makeChartDescriptor_emptyBars_zeroDataPoints_noCrash() {
        let chartDescriptor = makeDescriptor([]).makeChartDescriptor()

        #expect(chartDescriptor.series.first?.dataPoints.count == 0)
    }
}
