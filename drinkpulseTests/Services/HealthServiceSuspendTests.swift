import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Review of phase 15: Delete All Data pauses every write, so no sample comes after the removal.
@MainActor
struct HealthServiceSuspendTests {

    private func drinks(_ count: Int) -> [ConsumptionEvent] {
        (0..<count).map { _ in ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺") }
    }

    @Test func whileSuspended_noWriteOrUpdateReachesHealth() async {
        let store = FakeHealthStore()
        let service = HealthService(store: store)
        let drink = drinks(1)[0]
        service.suspendWrites()

        await service.write(drink)
        await service.update(drink)
        await service.backfill([drink])
        #expect(store.saveCount == 0)
        #expect(store.queryCount == 0)

        service.resumeWrites()
        await service.write(drink)
        #expect(store.saveCount == 1)
    }

    /// The pause can be over before the backfill gets its next turn. It must not go on then.
    @Test func aBackfillThatWasRunning_doesNotGoOnAfterThePause() async {
        let store = FakeHealthStore()
        let service = HealthService(store: SlowHealthStore(wrapped: store))
        let backfill = Task { await service.backfill(drinks(20)) }
        for _ in 0..<10_000 where store.saveCount == 0 { await Task.yield() }
        try? await Task.sleep(for: .milliseconds(10))
        let written = store.saveCount

        service.suspendWrites()
        service.resumeWrites()
        await backfill.value

        #expect(store.saveCount < 20)
        #expect(store.saveCount <= written + 1, "Only the drink whose write was running")
    }

    /// The task of a write can start after the drink is gone; SwiftData traps when it is read then.
    @Test func aDeletedDrink_isNotRead() async throws {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let drink = drinks(1)[0]
        context.insert(drink)
        try context.save()
        context.delete(drink)
        try context.save()
        let store = FakeHealthStore()

        await HealthService(store: store).write(drink)
        await HealthService(store: store).update(drink)

        #expect(store.saveCount == 0)
    }
}
