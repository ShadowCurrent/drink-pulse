import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct DashboardZoneChangeTests {
    /// A beer on 24 December at 23:30 in Warsaw; now is 15 minutes later.
    private func viewModel(in zone: String) -> DashboardViewModel {
        let vm = DashboardViewModel()
        vm.calendar = TestZone.calendar(zone)
        vm.now = TestZone.date("Europe/Warsaw", 2026, 12, 24, 23, 45)
        // Without a zone the drink follows the phone: this test is about the calendar of the view model.
        vm.events = [ConsumptionEvent(consumptionDate: TestZone.date("Europe/Warsaw", 2026, 12, 24, 23, 30),
                                      volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺",
                                      timeZoneIdentifier: nil)]
        return vm
    }

    @Test func today_followsTheNewCalendar() {
        let vm = viewModel(in: "Europe/Istanbul")
        let before = vm.weekBarData.first(where: \.isToday)
        #expect(before?.day == TestZone.date("Europe/Istanbul", 2026, 12, 25, 0))
        #expect(abs((before?.grams ?? 0) - 19.725) < 1e-9)
        vm.calendar = TestZone.calendar("Europe/Warsaw")
        let after = vm.weekBarData.first(where: \.isToday)
        #expect(after?.day == TestZone.date("Europe/Warsaw", 2026, 12, 24, 0))
        #expect(abs((after?.grams ?? 0) - 19.725) < 1e-9)
    }

    @Test func subtitleAndBarLabels_useTheCalendarsZone() {
        let vm = viewModel(in: "Asia/Tokyo")   // 07:45 on Friday 25 December
        #expect(vm.subtitle.contains("25"))
        #expect(vm.weekBarData.first?.label == "Mon")
    }
}
