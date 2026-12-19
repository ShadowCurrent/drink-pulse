import Foundation
import Testing
@testable import drinkpulse

/// A 0 % drink has no Apple Health sample: it is not written, and a change to 0 % removes the old one.
@MainActor
struct HealthServiceZeroStrengthTests {

    private func makeEvent(abv: Double) -> ConsumptionEvent {
        ConsumptionEvent(volumeMl: 500, abv: abv, category: .beer, icon: "🍺")
    }

    @Test func write_savesNothing_atZero() async {
        let fake = FakeHealthStore()
        let event = makeEvent(abv: 0)

        await HealthService(store: fake).write(event)

        #expect(fake.saveCount == 0)
        #expect(event.healthKitUUID == nil)
    }

    @Test func write_neverAsksForPermission_atZero() async {
        let fake = FakeHealthStore()
        fake.status = .notDetermined

        await HealthService(store: fake).write(makeEvent(abv: 0))

        #expect(fake.authRequestCount == 0)
    }

    @Test func backfill_savesOnlyDrinksAboveZero() async {
        let fake = FakeHealthStore()

        await HealthService(store: fake).backfill([makeEvent(abv: 0), makeEvent(abv: 0.005), makeEvent(abv: 0)])

        #expect(fake.saveCount == 1)
    }

    @Test func backfill_neverAsksForPermission_withOnlyZero() async {
        let fake = FakeHealthStore()
        fake.status = .notDetermined

        await HealthService(store: fake).backfill([makeEvent(abv: 0), makeEvent(abv: 0)])

        #expect(fake.authRequestCount == 0)
    }

    @Test func write_savesThePhysicalGrams_atHalfAPercent() async throws {
        let fake = FakeHealthStore()

        await HealthService(store: fake).write(makeEvent(abv: 0.005))

        let grams = try #require(fake.savedGrams.first)
        #expect(abs(grams - 1.9725) < 1e-9)
    }

    @Test func update_toZero_deletesTheSample_andClearsTheID() async {
        let fake = FakeHealthStore()
        let service = HealthService(store: fake)
        let event = makeEvent(abv: 0.05)
        await service.write(event)
        let written = event.healthKitUUID

        event.abv = 0
        await service.update(event)

        #expect(fake.deletedUUIDs == [written])
        #expect(fake.saveCount == 1)
        #expect(fake.samplesByEvent.isEmpty)
        #expect(event.healthKitUUID == nil)
    }

    @Test(arguments: [nil, UUID()])
    func update_toZero_deletesTheCurrentSample_whenTheCachedIDIsMissingOrStale(cached: UUID?) async {
        let event = makeEvent(abv: 0)
        let current = UUID()
        let fake = FakeHealthStore(seed: [event.uuid: current])
        event.healthKitUUID = cached

        await HealthService(store: fake).update(event)

        #expect(fake.deletedUUIDs == [current])
        #expect(fake.saveCount == 0)
        #expect(event.healthKitUUID == nil)
    }

    /// The old sample stays for a later edit or delete; nothing is lost and nothing is written.
    @Test(arguments: [true, false])
    func update_toZero_keepsTheLink_whenHealthFails(lookupFails: Bool) async {
        let event = makeEvent(abv: 0)
        let current = UUID()
        let fake = FakeHealthStore(seed: [event.uuid: current])
        fake.throwOnQuery = lookupFails
        fake.throwOnDelete = !lookupFails
        event.healthKitUUID = current

        await HealthService(store: fake).update(event)

        #expect(fake.saveCount == 0)
        #expect(fake.samplesByEvent[event.uuid] == current)
        #expect(event.healthKitUUID == current)
    }

    @Test func update_fromZero_savesTheSample() async throws {
        let fake = FakeHealthStore()
        let service = HealthService(store: fake)
        let event = makeEvent(abv: 0)
        await service.write(event)

        event.abv = 0.05
        await service.update(event)

        let grams = try #require(fake.savedGrams.first)
        #expect(abs(grams - 19.725) < 1e-9)
        #expect(fake.saveCount == 1)
        #expect(event.healthKitUUID == fake.samplesByEvent[event.uuid])
    }
}
