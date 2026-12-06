import Testing
import Accessibility
import Foundation
@testable import drinkpulse

@MainActor
struct AlcoholAreaChartAXDescriptorTests {

    /// Grams are multiples of 8, so dividing by 1 or 8 is exact in binary.
    private func makeData(count: Int = 7) -> [ChartPoint] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        return (0..<count).compactMap { i -> ChartPoint? in
            guard let d = cal.date(byAdding: .day, value: -count + 1 + i, to: today) else { return nil }
            return ChartPoint(slot: i, date: d, grams: Double(i) * 8)
        }
    }

    private func makeDescriptor(
        _ data: [ChartPoint],
        unitDivisor: Double = 1,
        valueAxisTitle: String = "Grams",
        formattedValue: @escaping (Double) -> String = { "\($0) g" }
    ) -> AlcoholAreaChartAXDescriptor {
        AlcoholAreaChartAXDescriptor(data: data, unitDivisor: unitDivisor, valueAxisTitle: valueAxisTitle,
                                     formattedValue: formattedValue)
    }

    private func rawY(_ point: AXDataPoint) -> Double? {
        (point.yValue as AnyObject?)?.value(forKey: "number") as? Double
    }

    @Test func makeChartDescriptor_dataPointCountMatchesInput() {
        let data = makeData(count: 7)

        let chartDescriptor = makeDescriptor(data).makeChartDescriptor()

        #expect(chartDescriptor.series.first?.dataPoints.count == data.count)
    }

    @Test(arguments: [1.0, 8.0])
    func makeChartDescriptor_yValuesAreGramsOverUnitDivisor_neverRounded(unitDivisor: Double) {
        let data = makeData(count: 7)

        let chartDescriptor = makeDescriptor(data, unitDivisor: unitDivisor).makeChartDescriptor()
        let dataPoints = chartDescriptor.series.first?.dataPoints ?? []

        #expect(dataPoints.count == data.count)
        for (i, point) in dataPoints.enumerated() {
            #expect(rawY(point) == data[i].grams / unitDivisor)
        }
    }

    @Test func makeChartDescriptor_rangeUpperBoundIsMaxGramsOverUnitDivisor() {
        let data = makeData(count: 7)

        let chartDescriptor = makeDescriptor(data, unitDivisor: 8).makeChartDescriptor()

        #expect(chartDescriptor.yAxis?.range.upperBound == 48.0 / 8)
        #expect(chartDescriptor.yAxis?.range.lowerBound == 0)
    }

    @Test func makeChartDescriptor_nonPositiveDivisor_fallsBackToGrams() {
        let data = makeData(count: 3)

        let chartDescriptor = makeDescriptor(data, unitDivisor: 0).makeChartDescriptor()
        let dataPoints = chartDescriptor.series.first?.dataPoints ?? []

        #expect(dataPoints.map(rawY) == data.map(\.grams))
    }

    @Test func makeChartDescriptor_yAxisTitleIsInjectedTitle() {
        let chartDescriptor = makeDescriptor(makeData(), valueAxisTitle: "Standard drinks").makeChartDescriptor()

        #expect(chartDescriptor.yAxis?.title == "Standard drinks")
    }

    @Test func makeChartDescriptor_usesInjectedFormattedValueClosure_notInlineFormatting() {
        let data = makeData(count: 1)
        let marker = "MARKER-VALUE"

        let chartDescriptor = makeDescriptor(data, formattedValue: { _ in marker }).makeChartDescriptor()

        #expect(chartDescriptor.yAxis?.valueDescriptionProvider(data[0].grams) == marker)
    }

    @Test func makeChartDescriptor_providerReceivesGrams_valueTimesDivisor() {
        var received: [Double] = []

        let chartDescriptor = makeDescriptor(makeData(), unitDivisor: 8, formattedValue: { grams in
            received.append(grams)
            return ""
        }).makeChartDescriptor()
        // The framework may call the provider while building the axis; only the explicit call counts.
        received.removeAll()
        _ = chartDescriptor.yAxis?.valueDescriptionProvider(2.5)

        #expect(received == [20])
    }

    @Test func makeChartDescriptor_emptyData_zeroDataPoints_noCrash() {
        let chartDescriptor = makeDescriptor([]).makeChartDescriptor()

        #expect(chartDescriptor.series.first?.dataPoints.count == 0)
    }
}
