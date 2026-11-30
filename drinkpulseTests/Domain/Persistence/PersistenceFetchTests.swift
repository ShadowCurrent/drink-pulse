import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
struct PersistenceFetchTests {

    private struct FetchFailure: Error {}

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    @Test func all_returnsEveryStoredRow_onTheDefaultFetchPath() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.insert(ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺"))
        context.insert(ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺"))
        try context.save()

        #expect(PersistenceFetch.all(ConsumptionEvent.self, in: context).count == 2)
    }

    @Test func all_returnsTheRowsOfTheInjectedFetch() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let event = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        context.insert(event)

        let rows = PersistenceFetch.all(ConsumptionEvent.self, in: context, using: { _ in [event] })

        #expect(rows.count == 1)
        #expect(rows.first === event)
    }

    @Test func all_returnsEmpty_whenFetchThrows() throws {
        let container = try makeContainer()
        let context = container.mainContext

        let rows = PersistenceFetch.all(ConsumptionEvent.self, in: context, using: { _ in throw FetchFailure() })

        #expect(rows.isEmpty)
    }

    @Test func all_callsFetchOnce_whenFetchThrows() throws {
        let container = try makeContainer()
        let context = container.mainContext
        var calls = 0

        _ = PersistenceFetch.all(ConsumptionEvent.self, in: context, using: { _ in
            calls += 1
            throw FetchFailure()
        })

        #expect(calls == 1)
    }
}
