import Foundation
import Observation
import Testing
@testable import drinkpulse

/// The cards of Insights read the view model in their own `body`, so each value they show has to
/// report a change of the drinks by itself.
@MainActor
extension InsightsViewModelTests {
    private func beer(quantity: Int = 1) -> ConsumptionEvent {
        ConsumptionEvent(consumptionDate: .now, volumeMl: 500, abv: 0.05, quantity: quantity, category: .beer, icon: "🍺")
    }

    private func reportsChange(
        of value: () -> Void, when change: () -> Void
    ) -> Bool {
        final class Flag: @unchecked Sendable { var isSet = false }
        let flag = Flag()
        withObservationTracking(value) { flag.isSet = true }
        change()
        return flag.isSet
    }

    @Test func periodTotal_reportsChange_whenADrinkIsAdded() {
        let vm = makeVM()
        let first = beer()
        vm.events = [first]
        #expect(reportsChange(of: { _ = vm.periodTotalGrams }, when: { vm.events = [beer(), first] }))
    }

    @Test func seriesData_reportsChange_whenADrinkIsDeleted() {
        let vm = makeVM()
        let first = beer()
        vm.events = [beer(), first]
        #expect(reportsChange(of: { _ = vm.seriesData }, when: { vm.events = [first] }))
    }

    /// The list holds the same objects after an edit.
    @Test func heavyDays_reportChange_whenADrinkIsEdited() {
        let vm = makeVM()
        let drink = beer()
        vm.events = [drink]
        #expect(reportsChange(of: { _ = vm.bingeEpisodes }, when: {
            drink.quantity = 4
            vm.events = [drink]
        }))
        #expect(vm.bingeEpisodes == 1)
    }
}
