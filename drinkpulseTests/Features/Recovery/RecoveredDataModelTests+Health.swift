import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 15-04 Task 2: the question about Apple Health after a restore, with a fake Health store.
extension RecoveredDataModelTests {

    enum HealthCondition: CaseIterable {
        case all, writingIsOff, notDetermined, denied, noService, onlyAlcoholFree, nothingAdded

        var status: HealthAuthStatus {
            switch self {
            case .notDetermined: .notDetermined
            case .denied: .denied
            default: .authorized
            }
        }
    }

    /// Restores the copy that is open, with Write to Apple Health on.
    @discardableResult
    private static func restore(_ harness: Harness, using store: FakeHealthStore) async -> HealthService {
        let service = HealthService(store: store)
        await harness.model.restore(Harness.newest, in: harness.context, health: service, isHealthEnabled: true)?.value
        return service
    }

    private static func drink(_ number: Int, in harness: Harness) throws -> ConsumptionEvent {
        let id = Plan.id(number)
        let drinks = try harness.context.fetch(FetchDescriptor<ConsumptionEvent>(predicate: #Predicate { $0.uuid == id }))
        return try #require(drinks.first)
    }

    private static let both = [Plan.id(1), Plan.id(2)]

    // MARK: - Offer

    @Test(arguments: HealthCondition.allCases)
    func offer_isShown_onlyWhenWritingIsOn_authorized_andAnAlcoholicDrinkWasAdded(_ condition: HealthCondition) async throws {
        let records = condition == .onlyAlcoholFree ? Plan.records([Plan.drink(1, abv: 0)]) : Self.twoDrinks
        let store = FakeHealthStore()
        store.status = condition.status
        try await Harness.opened(records, prepare: { context in
            guard condition == .nothingAdded else { return }
            Self.insertDrink(1, into: context)
            Self.insertDrink(2, into: context)
        }) { harness in
            await harness.model.restore(
                Harness.newest, in: harness.context, health: condition == .noService ? nil : HealthService(store: store),
                isHealthEnabled: condition != .writingIsOff
            )?.value
            #expect(harness.copy?.result != nil)
            #expect(harness.copy?.health == (condition == .all ? .offered(Self.both) : .hidden))
            #expect(store.authRequestCount == 0, "The question never opens the permission sheet")
            #expect(store.saveCount == 0)
        }
    }

    /// A 0 % drink never gets a sample, so with it in the offer the write could not end as added.
    @Test func offer_leavesOutAlcoholFreeDrinks_andAMixedRestoreEndsAsAdded() async throws {
        let store = FakeHealthStore()
        try await Harness.opened(Plan.records([Plan.drink(1, abv: 0), Plan.drink(2)])) { harness in
            let service = await Self.restore(harness, using: store)
            #expect(harness.copy?.result?.added == 2)
            #expect(harness.copy?.health == .offered([Plan.id(2)]))
            await harness.model.addToHealth(Harness.newest, in: harness.context, using: service)?.value
            #expect(harness.copy?.health == .added)
            #expect(store.saveCount == 1)
        }
    }

    @Test func offer_holdsOnlyTheAddedDrinks() async throws {
        let store = FakeHealthStore()
        try await Harness.opened(Self.twoDrinks, prepare: { Self.insertDrink(1, into: $0) }) { harness in
            let service = await Self.restore(harness, using: store)
            #expect(harness.copy?.health == .offered([Plan.id(2)]))
            await harness.model.addToHealth(Harness.newest, in: harness.context, using: service)?.value
            #expect(Set(store.samplesByEvent.keys) == [Plan.id(2)], "The drink that was in the app is not written")
        }
    }

    // MARK: - Add

    @Test func add_writesOneSamplePerOfferedDrink_andSavesTheLink() async throws {
        let store = FakeHealthStore()
        try await Harness.opened(Self.twoDrinks) { harness in
            let service = await Self.restore(harness, using: store)
            await harness.model.addToHealth(Harness.newest, in: harness.context, using: service)?.value
            #expect(harness.copy?.health == .added)
            #expect(store.saveCount == 2)
            let saved = try ModelContext(harness.container).fetch(FetchDescriptor<ConsumptionEvent>())
            #expect(saved.count == 2)
            #expect(saved.allSatisfy { $0.healthKitUUID != nil && $0.healthKitUUID == store.samplesByEvent[$0.uuid] })
            #expect(harness.spoken.last == "Added to Apple Health.")
        }
    }

    @Test func add_reusesAnExistingSample() async throws {
        let existing = UUID()
        let store = FakeHealthStore(seed: [Plan.id(1): existing])
        try await Harness.opened(Self.twoDrinks) { harness in
            let service = await Self.restore(harness, using: store)
            await harness.model.addToHealth(Harness.newest, in: harness.context, using: service)?.value
            #expect(harness.copy?.health == .added)
            #expect(store.saveCount == 1)
            let linked = try Self.drink(1, in: harness)
            #expect(linked.healthKitUUID == existing)
        }
    }

    @Test func add_reportsIncomplete_whenAStoreCallFails_andTryAgainWritesOnlyTheMissingOnes() async throws {
        // The first drink has its sample, so only the second one needs the call that fails.
        let store = FakeHealthStore(seed: [Plan.id(1): UUID()])
        store.throwOnSave = true
        try await Harness.opened(Self.twoDrinks) { harness in
            let service = await Self.restore(harness, using: store)
            await harness.model.addToHealth(Harness.newest, in: harness.context, using: service)?.value
            #expect(harness.copy?.health == .incomplete([Plan.id(2)]))
            #expect(harness.spoken.last == "Some drinks couldn't be added to Apple Health.")

            store.throwOnSave = false
            await harness.model.addToHealth(Harness.newest, in: harness.context, using: service)?.value
            #expect(harness.copy?.health == .added)
            #expect(store.saveCount == 2)
            #expect(store.queryCount == 3, "The first drink is not looked up again")
        }
    }

    @Test func add_reportsIncomplete_whenTheSaveFails() async throws {
        let store = FakeHealthStore()
        try await Harness.opened(Self.twoDrinks) { harness in
            let service = await Self.restore(harness, using: store)
            await harness.model.addToHealth(
                Harness.newest, in: harness.context, using: service, save: { _ in throw Harness.SaveFailure() }
            )?.value
            #expect(harness.copy?.health == .incomplete(Self.both))

            await harness.model.addToHealth(Harness.newest, in: harness.context, using: service)?.value
            #expect(harness.copy?.health == .added)
            #expect(store.saveCount == 2, "The second try finds the samples of the first one")
        }
    }

    @Test func add_ignoresADrinkThatWasDeletedInTheMeantime() async throws {
        let store = FakeHealthStore()
        try await Harness.opened(Self.twoDrinks) { harness in
            let service = await Self.restore(harness, using: store)
            harness.context.delete(try Self.drink(1, in: harness))
            try harness.context.save()
            await harness.model.addToHealth(Harness.newest, in: harness.context, using: service)?.value
            #expect(harness.copy?.health == .added)
            #expect(Set(store.samplesByEvent.keys) == [Plan.id(2)])
        }
    }

    /// The screen stays usable while the samples are written, so a drink can go away in between. The
    /// first write stays open until the drinks are deleted: with a poll for it, the second write could
    /// get its turn before the delete.
    @Test func add_survivesADeleteDuringTheWrite() async throws {
        let store = FakeHealthStore()
        let slow = SlowHealthStore(wrapped: store)
        try await Harness.opened(Self.twoDrinks) { harness in
            await Self.restore(harness, using: store)
            slow.onFirstSave = {
                #expect(harness.copy?.health == .writing)
                do {
                    let drinks = try harness.context.fetch(FetchDescriptor<ConsumptionEvent>())
                    #expect(drinks.count == 2)
                    drinks.forEach(harness.context.delete)
                    try harness.context.save()
                } catch {
                    Issue.record(error)
                }
            }
            await harness.model.addToHealth(
                Harness.newest, in: harness.context, using: HealthService(store: slow)
            )?.value
            #expect(harness.savedDrinkCount == 0)
            #expect(harness.copy?.health == .added)
            #expect(store.saveCount == 1, "A deleted drink is not written")
        }
    }

    @Test func add_startsOnce_onADoubleCall() async throws {
        let store = FakeHealthStore()
        try await Harness.opened(Self.twoDrinks) { harness in
            let service = await Self.restore(harness, using: store)
            let first = harness.model.addToHealth(Harness.newest, in: harness.context, using: service)
            #expect(harness.copy?.health == .writing)
            #expect(harness.model.addToHealth(Harness.newest, in: harness.context, using: service) == nil)
            #expect(!harness.model.delete(Harness.newest), "The copy stays until the write has ended")
            #expect(harness.model.prepareExport(Harness.newest) != nil, "Everything else goes on")
            await first?.value
            #expect(first != nil)
            #expect(store.saveCount == 2)
            #expect(harness.copy?.health == .added)
            #expect(harness.copy?.activity == .exporting, "The end of the write does not end the export")
        }
    }

    // MARK: - Not Now

    @Test func notNow_writesNothing_andRemovesTheSection() async throws {
        let store = FakeHealthStore()
        try await Harness.opened(Self.twoDrinks) { harness in
            let service = await Self.restore(harness, using: store)
            #expect(harness.copy?.health == .offered(Self.both))
            harness.model.declineHealth(Harness.newest)
            #expect(harness.copy?.health == .hidden)
            #expect(harness.model.addToHealth(Harness.newest, in: harness.context, using: service) == nil)
            #expect(store.saveCount == 0)
            #expect(harness.copy?.result != nil, "The summary stays")
        }
    }

    /// Nothing is written without a tap, and the next visit starts with the preview (D-14).
    @Test func leavingTheScreen_countsAsNotNow() async throws {
        let store = FakeHealthStore()
        try await Harness.opened(Self.twoDrinks) { harness in
            _ = await Self.restore(harness, using: store)
            #expect(harness.copy?.health == .offered(Self.both))
            harness.model.screenDisappeared(Harness.newest)
            harness.model.screenAppeared(Harness.newest, isNew: true, in: harness.context)
            #expect(harness.copy?.health == .hidden)
            #expect(harness.copy?.result == nil)
            #expect(store.saveCount == 0)
        }
    }

    /// A tap on the weekly summary shows another tab. The screen is still open under it.
    @Test func anotherTab_keepsTheQuestion() async throws {
        let store = FakeHealthStore()
        try await Harness.opened(Self.twoDrinks) { harness in
            let service = await Self.restore(harness, using: store)
            harness.model.screenDisappeared(Harness.newest)
            harness.model.screenAppeared(Harness.newest, isNew: false, in: harness.context)
            #expect(harness.copy?.health == .offered(Self.both))
            await harness.model.addToHealth(Harness.newest, in: harness.context, using: service)?.value
            #expect(store.saveCount == 2)
        }
    }

    /// A tap on Add is a yes, so leaving does not stop the write. The next screen shows its end.
    @Test func leavingDuringTheWrite_keepsItsEndForTheNextScreen() async throws {
        let store = FakeHealthStore()
        store.throwOnSave = true
        try await Harness.opened(Self.twoDrinks) { harness in
            let service = await Self.restore(harness, using: store)
            let write = harness.model.addToHealth(Harness.newest, in: harness.context, using: service)
            harness.model.screenDisappeared(Harness.newest)
            harness.model.screenAppeared(Harness.newest, isNew: true, in: harness.context)
            #expect(harness.copy?.health == .writing, "A screen that opens during the write shows it")
            harness.model.screenDisappeared(Harness.newest)
            await write?.value
            harness.model.screenAppeared(Harness.newest, isNew: true, in: harness.context)
            #expect(harness.copy?.health == .incomplete(Self.both))
            #expect(harness.copy?.result != nil)

            harness.model.screenDisappeared(Harness.newest)
            harness.model.screenAppeared(Harness.newest, isNew: true, in: harness.context)
            #expect(harness.copy?.health == .hidden, "Seen once, then the screen starts with the preview")
        }
    }
}
