import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// `reusingDailySums`: the same values inside, and nothing old after it. Wednesday 16 December 2026 in Warsaw.
@MainActor
struct DashboardDailySumsTests {
    private static let zone = "Europe/Warsaw"
    private let container: ModelContainer
    private let viewModel = DashboardViewModel()

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        viewModel.calendar = TestZone.calendar(Self.zone)
        viewModel.now = TestZone.date(Self.zone, 2026, 12, 16, 22)
        viewModel.events = [(10, 0.0), (11, 0.05), (14, 0.05), (14, 0.12), (15, 0)].map { drink(day: $0.0, abv: $0.1) }
        let profile = UserProfile(guidelineChoice: .de, alcoholUnit: .grams)
        container.mainContext.insert(profile)
        viewModel.profile = profile
    }

    private func drink(day: Int, abv: Double) -> ConsumptionEvent {
        let event = ConsumptionEvent(consumptionDate: TestZone.date(Self.zone, 2026, 12, day, 20), volumeMl: 500,
                                     abv: abv, category: .beer, icon: "🍺", timeZoneIdentifier: Self.zone)
        container.mainContext.insert(event)
        return event
    }

    /// Every value that comes from the daily sums or from the first day.
    private struct Values: Equatable {
        let days: [Date]
        let grams: [Double]
        let top: Double
        let streak: Int
        let month: [Date]

        @MainActor init(_ vm: DashboardViewModel) {
            days = vm.weekBarData.map(\.day)
            grams = vm.weekBarData.map(\.grams)
            top = vm.weekChartMax
            streak = vm.currentStreakDays
            month = vm.soberDaysThisMonthDates
        }
    }

    /// What a view model that was never in a scope gives for the same inputs.
    private var expected: Values {
        let fresh = DashboardViewModel()
        fresh.calendar = viewModel.calendar
        fresh.now = viewModel.now
        fresh.events = viewModel.events
        fresh.profile = viewModel.profile
        return Values(fresh)
    }

    enum Change: CaseIterable { case volume, date, deleted, added, unit, profile, calendar }

    private func apply(_ change: Change) throws {
        switch change {
        case .volume: viewModel.events[2].volumeMl = 750
        case .date: viewModel.events[1].consumptionDate = TestZone.date(Self.zone, 2026, 12, 15, 20)
        case .deleted:
            container.mainContext.delete(viewModel.events.remove(at: 0))
            try container.mainContext.save()
        case .added: viewModel.events.append(drink(day: 16, abv: 0.05))
        case .unit: viewModel.profile?.alcoholUnit = .standardDrinks
        case .profile: viewModel.profile = UserProfile(guidelineChoice: .who, alcoholUnit: .standardDrinks)
        case .calendar: viewModel.calendar = TestZone.calendar("Asia/Tokyo")
        }
    }

    @Test(arguments: Change.allCases)
    func aChangeAfterTheScope_isVisibleAtOnce(change: Change) throws {
        let before = viewModel.reusingDailySums { Values(viewModel) }
        #expect(before == expected)
        try apply(change)
        #expect(Values(viewModel) == expected)
        #expect(Values(viewModel) != before)
    }

    @Test(arguments: Change.allCases)
    func aChangeBetweenTwoScopes_isInTheSecond(change: Change) throws {
        let before = viewModel.reusingDailySums { Values(viewModel) }
        try apply(change)
        let after = viewModel.reusingDailySums { Values(viewModel) }
        #expect(after == expected)
        #expect(after != before)
    }

    /// The inner scope ends the reuse early: slower, never wrong.
    @Test func aScopeInAScope_keepsTheValues() {
        let values = viewModel.reusingDailySums {
            [viewModel.reusingDailySums { Values(viewModel) }, Values(viewModel)]
        }
        #expect(values == [expected, expected])
    }

    // MARK: - Observation

    private final class Flag: @unchecked Sendable { var isSet = false }

    private func changeFlag(_ read: () -> Void) -> Flag {
        let flag = Flag()
        withObservationTracking(read) { flag.isSet = true }
        return flag
    }

    @Test func aScope_isNotAChangeForAnObserver() {
        let changed = changeFlag { _ = Values(viewModel) }
        _ = viewModel.reusingDailySums { Values(viewModel) }
        #expect(!changed.isSet)
    }

    @Test func readsAfterTheScope_stillObserveADrink() {
        _ = viewModel.reusingDailySums { Values(viewModel) }
        let changed = changeFlag { _ = viewModel.currentStreakDays }
        viewModel.events[2].volumeMl = 750
        #expect(changed.isSet)
    }
}
