import Accessibility
import Foundation
import Testing
@testable import drinkpulse

/// Insights keeps its amounts per start of day, which is another instant in another time zone.
@MainActor
struct InsightsZoneChangeTests {
    /// One beer (500 ml, 5 %) on 23 December at noon in Warsaw; now is a day later.
    private func viewModel(in zone: String, period: InsightsPeriod) -> InsightsViewModel {
        let vm = InsightsViewModel()
        vm.calendar = TestZone.calendar(zone)
        vm.now = TestZone.date("Europe/Warsaw", 2026, 12, 24)
        vm.period = period
        vm.profile = UserProfile(guidelineChoice: .who, alcoholUnit: .grams)
        vm.events = [ConsumptionEvent(consumptionDate: TestZone.date("Europe/Warsaw", 2026, 12, 23),
                                      volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺", timeZoneIdentifier: nil)]
        return vm
    }

    @Test(arguments: InsightsPeriod.allCases,
          [("Europe/Warsaw", "Europe/Istanbul"), ("Europe/Istanbul", "Europe/Warsaw")])
    func total_staysAfterAZoneChange(period: InsightsPeriod, zones: (String, String)) {
        let vm = viewModel(in: zones.0, period: period)
        #expect(abs(vm.periodTotalGrams - 19.725) < 1e-9)
        vm.calendar = TestZone.calendar(zones.1)
        #expect(abs(vm.periodTotalGrams - 19.725) < 1e-9)
    }

    @Test func sameCalendar_doesNotRebuild() {
        let vm = viewModel(in: "Europe/Warsaw", period: .week)
        let before = vm.dataRevision
        vm.calendar = TestZone.calendar("Europe/Warsaw")
        #expect(vm.dataRevision == before)
        vm.calendar = TestZone.calendar("Europe/Istanbul")
        #expect(vm.dataRevision == before + 1)
    }

    /// Midnight in Kiritimati (UTC+14) is the day before almost everywhere else.
    @Test(arguments: [
        (InsightsPeriod.week, ["21", "27"]),
        (.month, ["December", "2026"]),
        (.year, ["2026"]),
        (.allTime, ["24", "25"]),
    ])
    func rangeLabel_usesTheCalendarsZone(period: InsightsPeriod, parts: [String]) {
        let label = viewModel(in: "Pacific/Kiritimati", period: period).rangeLabel
        for part in parts { #expect(label.contains(part), "\(label)") }
    }

    @Test func friendlyLabel_ofAnOlderMonth_usesTheCalendarsZone() {
        let label = InsightsPeriod.month.friendlyLabel(offset: -2, now: TestZone.date("Europe/Warsaw", 2026, 12, 24),
                                                       calendar: TestZone.calendar("Pacific/Kiritimati"))
        #expect(label.contains("October"))
    }

    /// 1 December in Kiritimati starts on 30 November almost everywhere else.
    @Test func monthText_usesTheCalendarsZone() {
        let vm = viewModel(in: "Pacific/Kiritimati", period: .allTime)
        let december = TestZone.date("Pacific/Kiritimati", 2026, 12, 1, 0)
        #expect(vm.monthText(december, withYear: false).contains("December"))
    }

    @Test func chartTexts_useTheCalendarsZone() {
        let calendar = TestZone.calendar("Pacific/Kiritimati")
        let december = TestZone.date("Pacific/Kiritimati", 2026, 12, 1, 0)
        #expect(AlcoholAreaChart.dateText(december, period: .month, calendar: calendar).contains("Dec"))
        #expect(AlcoholAreaChart.dateText(december, period: .year, calendar: calendar).contains("December"))
        let chart = AlcoholAreaChartAXDescriptor(
            data: [ChartPoint(slot: 0, date: december, grams: 1)], unitDivisor: 1, valueAxisTitle: "g",
            formattedValue: { "\($0)" }, calendar: calendar).makeChartDescriptor()
        #expect((chart.xAxis as? AXCategoricalDataAxisDescriptor)?.categoryOrder.first?.contains("December") == true)
    }
}
