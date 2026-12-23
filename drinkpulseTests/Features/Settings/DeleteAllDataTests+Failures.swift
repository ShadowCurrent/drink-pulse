import Testing
import Foundation
import SwiftData
@testable import drinkpulse

extension DeleteAllDataTests {

    private func failingSave(_ context: ModelContext) throws { throw SaveFailure() }

    /// Every file outside the store is still there.
    private func keepsCopies(_ fx: Fixture) -> Bool {
        let folders = fx.folders
        return [folders.recovery, folders.backup].allSatisfy(folders.exists) && folders.temporaryNames.count == 2
    }

    @Test func run_returnsStoreFailed_andKeepsEverything_whenSaveThrows() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        let outcome = await fx.run(save: failingSave)

        #expect(outcome == .storeFailed)
        #expect(try counts(in: fx.container) == Counts(events: fx.events.count, templates: 1, profiles: 1))
        #expect(keepsCopies(fx))
    }

    @Test func run_restoresProfile_whenSaveThrows() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        await fx.run(save: failingSave)

        let profile = try #require(try fx.context.fetch(FetchDescriptor<UserProfile>()).first)
        #expect(profile.bodyWeightKg == 95)
        #expect(profile.biologicalSex == .female)
        #expect(profile.guidelineChoice == .us)
        #expect(profile.currency == "EUR")
        #expect(profile.alcoholUnit == .grams)
        #expect(profile.modifiedDate == Date(timeIntervalSince1970: 1_000))
    }

    @Test func run_doesNotTouchFlag_orCopies_whenSaveThrows() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        await fx.run(save: failingSave)

        #expect(fx.flag.count == 0)
        #expect(keepsCopies(fx))
    }

    @Test func run_hasAlreadyRemovedHealthSamples_whenSaveThrows() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        await fx.run(save: failingSave)

        #expect(fx.store.deleteCount == fx.events.count)
    }

    @Test func run_warnsAndStillDeletes_whenHealthWriteIsDenied() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        fx.store.status = .denied

        let outcome = await fx.run()

        #expect(outcome == .deleted(healthRemovalIncomplete: true, copiesRemain: false))
        #expect(try counts(in: fx.container).events == 0)
        #expect(!fx.folders.exists(fx.folders.recovery))
    }

    @Test func run_warnsAndStillDeletes_whenSomeHealthDeletesFail() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        fx.store.failingDeleteUUIDs = [fx.events[0].healthKitUUID!]

        let outcome = await fx.run()

        #expect(outcome == .deleted(healthRemovalIncomplete: true, copiesRemain: false))
        #expect(try counts(in: fx.container).events == 0)
        #expect(!fx.folders.exists(fx.folders.recovery))
    }

    @Test func run_storeFailureOutranksHealthWarning() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        fx.store.status = .denied

        let outcome = await fx.run(save: failingSave)

        #expect(outcome == .storeFailed)
        #expect(keepsCopies(fx))
    }

    @Test func run_neverPromptsAndStaysSilent_whenHealthNotDetermined() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        fx.store.status = .notDetermined
        fx.store.authorizesOnRequest = true

        let outcome = await fx.run()

        #expect(outcome == Self.complete)
        #expect(fx.store.authRequestCount == 0)
        #expect(try counts(in: fx.container).events == 0)
    }

    @Test func run_succeedsOnRetry_afterAFailedSave() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        let first = await fx.run(save: failingSave)
        let second = await fx.run()

        #expect(first == .storeFailed)
        #expect(second == Self.complete)
        #expect(try counts(in: fx.container).events == 0)
        #expect(!fx.folders.exists(fx.folders.recovery))
    }

    @Test func run_touchesNothing_whenFlushingEarlierChangesFails() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        fx.context.insert(ConsumptionEvent(volumeMl: 330, abv: 0.04, category: .beer, icon: "🍺"))
        #expect(fx.context.hasChanges)

        let outcome = await fx.run(save: failingSave)

        #expect(outcome == .storeFailed)
        #expect(fx.store.deleteCount == 0)
        #expect(keepsCopies(fx))
    }
}
