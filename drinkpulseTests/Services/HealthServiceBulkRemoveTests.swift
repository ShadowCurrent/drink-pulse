import Testing
import Foundation
@testable import drinkpulse

@MainActor
struct HealthServiceBulkRemoveTests {

    /// `count` events; when `linked`, each has a Health sample in the fake and a cached link.
    private func makeEvents(_ count: Int, linked: Bool = true) -> (events: [ConsumptionEvent], seed: [UUID: UUID]) {
        var events: [ConsumptionEvent] = []
        var seed: [UUID: UUID] = [:]
        for _ in 0..<count {
            let event = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
            if linked {
                let sample = UUID()
                seed[event.uuid] = sample
                event.healthKitUUID = sample
            }
            events.append(event)
        }
        return (events, seed)
    }

    @Test func removeAllSamples_removesEverySample_whenAuthorized() async {
        let (events, seed) = makeEvents(3)
        let store = FakeHealthStore(seed: seed)

        let result = await HealthService(store: store).removeAllSamples(of: events)

        #expect(result == HealthBulkRemoval(attempted: 3, failed: 0, samplesMayRemain: false))
        #expect(!result.needsUserWarning)
        #expect(Set(store.deletedUUIDs) == Set(seed.values))
        #expect(store.samplesByEvent.isEmpty)
    }

    @Test func removeAllSamples_continuesAfterFailure_whenOneSampleDeleteThrows() async {
        let (events, seed) = makeEvents(3)
        let store = FakeHealthStore(seed: seed)
        let failing = seed[events[1].uuid]!
        store.failingDeleteUUIDs = [failing]

        let result = await HealthService(store: store).removeAllSamples(of: events)

        #expect(result.failed == 1)
        #expect(result.attempted == 3)
        #expect(result.needsUserWarning)
        #expect(Set(store.deletedUUIDs) == Set(seed.values).subtracting([failing]))
    }

    @Test func removeAllSamples_countsEveryEventFailed_whenAllDeletesThrow() async {
        let (events, seed) = makeEvents(2)
        let store = FakeHealthStore(seed: seed)
        store.throwOnDelete = true

        let result = await HealthService(store: store).removeAllSamples(of: events)

        #expect(result.failed == result.attempted)
        #expect(result.attempted == 2)
        #expect(result.needsUserWarning)
    }

    @Test func removeAllSamples_countsAttemptedNotFailed_whenEventHasNoSample() async {
        let (events, _) = makeEvents(1, linked: false)
        let store = FakeHealthStore()

        let result = await HealthService(store: store).removeAllSamples(of: events)

        #expect(result == HealthBulkRemoval(attempted: 1, failed: 0, samplesMayRemain: false))
        #expect(store.deleteCount == 0)
    }

    @Test func removeAllSamples_fallsBackToCachedLink_whenLookupThrows() async {
        let (events, seed) = makeEvents(1)
        let store = FakeHealthStore(seed: seed)
        store.throwOnQuery = true

        let result = await HealthService(store: store).removeAllSamples(of: events)

        #expect(result.failed == 0)
        #expect(store.deletedUUIDs == [events[0].healthKitUUID!])
    }

    @Test func removeAllSamples_countsFailure_whenLookupThrowsAndNoCachedLink() async {
        let (events, _) = makeEvents(1, linked: false)
        let store = FakeHealthStore()
        store.throwOnQuery = true

        let result = await HealthService(store: store).removeAllSamples(of: events)

        #expect(result.failed == 1)
        #expect(result.needsUserWarning)
    }

    @Test func removeAllSamples_warnsWithoutDeleting_whenDeniedAndEventsAreLinked() async {
        let (events, seed) = makeEvents(2)
        let store = FakeHealthStore(seed: seed)
        store.status = .denied

        let result = await HealthService(store: store).removeAllSamples(of: events)

        #expect(result == HealthBulkRemoval(attempted: 0, failed: 0, samplesMayRemain: true))
        #expect(result.needsUserWarning)
        #expect(store.deleteCount == 0)
        #expect(store.authRequestCount == 0)
    }

    @Test func removeAllSamples_isSilent_whenDeniedAndNoEventIsLinked() async {
        let (events, _) = makeEvents(2, linked: false)
        let store = FakeHealthStore()
        store.status = .denied

        let result = await HealthService(store: store).removeAllSamples(of: events)

        #expect(result == .nothingToRemove)
        #expect(!result.needsUserWarning)
    }

    @Test func removeAllSamples_neverPrompts_whenNotDetermined() async {
        let (events, seed) = makeEvents(2)
        let store = FakeHealthStore(seed: seed)
        store.status = .notDetermined
        store.authorizesOnRequest = true

        let result = await HealthService(store: store).removeAllSamples(of: events)

        #expect(result == .nothingToRemove)
        #expect(store.authRequestCount == 0)
        #expect(store.status == .notDetermined)
        #expect(store.deleteCount == 0)
    }

    @Test func removeAllSamples_doesNothing_whenHealthUnavailable() async {
        let (events, seed) = makeEvents(2)
        let store = FakeHealthStore(seed: seed)
        store.available = false

        let result = await HealthService(store: store).removeAllSamples(of: events)

        #expect(result == .nothingToRemove)
        #expect(store.deleteCount == 0)
        #expect(store.queryCount == 0)
    }

    @Test func removeAllSamples_reportsNothing_whenEventListIsEmpty() async {
        let store = FakeHealthStore()

        let result = await HealthService(store: store).removeAllSamples(of: [])

        #expect(result == HealthBulkRemoval(attempted: 0, failed: 0, samplesMayRemain: false))
        #expect(!result.needsUserWarning)
    }

    @Test func removeAllSamples_doesNotMutateEvents() async {
        let (events, seed) = makeEvents(2)
        let links = events.map(\.healthKitUUID)

        _ = await HealthService(store: FakeHealthStore(seed: seed)).removeAllSamples(of: events)

        #expect(events.map(\.healthKitUUID) == links)
    }
}
