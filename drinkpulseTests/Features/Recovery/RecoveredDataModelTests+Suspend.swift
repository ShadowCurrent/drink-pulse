import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 15-05 Task 1: Delete All Data stops the work on the copies and lets it go on afterwards.
extension RecoveredDataModelTests {

    @Test func model_startsNoReadOrRestore_whileSuspended() async throws {
        let store = FakeHealthStore()
        try await Harness.opened(Self.twoDrinks) { harness in
            try harness.fixture.addPlaceholder(Harness.middle)
            harness.setContent(Self.twoDrinks, of: Harness.middle)
            await harness.model.suspend()

            #expect(harness.model.isSuspended)
            await harness.model.reload()
            await harness.model.retry(Harness.newest)
            #expect(harness.reads.count == 2, "Only the read before the suspension")
            let restore = harness.model.restore(Harness.newest, in: harness.context)
            #expect(restore == nil)
            await restore?.value
            #expect(harness.model.prepareExport(Harness.newest) == nil)
            #expect(harness.model.prepareFileCopy(Harness.newest) == nil)
            #expect(!harness.model.dismiss(Harness.newest))
            #expect(!harness.model.delete(Harness.newest))
            let write = harness.model.addToHealth(Harness.newest, in: harness.context, using: HealthService(store: store))
            #expect(write == nil)
            #expect(harness.fixture.catalog.entries().count == 2)
            #expect(harness.manifest().handledAt == nil)
            #expect(harness.spoken.isEmpty)
        }
    }

    @Test func start_waitsForTheEndOfASuspension() async throws {
        try await Harness.with([Harness.newest: Self.twoDrinks]) { harness in
            await harness.model.suspend()
            await harness.model.start()
            #expect(harness.reads.isEmpty)

            await harness.model.resume(dataWasDeleted: false)
            #expect(!harness.model.isSuspended)
            #expect(harness.model.unhandled.map(\.id) == [Harness.newest])
        }
    }

    /// Nothing was deleted, so the model goes on where it stopped: the summary of the restore is
    /// still true, and the copy that waited is read now.
    @Test func model_isUsableAgain_afterAFailedDelete() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            await harness.model.restore(Harness.newest, in: harness.context)?.value
            try harness.fixture.addPlaceholder(Harness.oldest)
            harness.setContent(Self.twoDrinks, of: Harness.oldest)

            let outcome = await DeleteAllData.run(
                .everything, in: harness.context, healthService: nil, recoveryRoot: harness.fixture.root, backupRoot: nil,
                tempRoot: harness.fixture.scratchRoot, removeOldStore: { true },
                suspendRecovery: harness.model.suspend, resetOnboarding: {},
                save: { _ in throw Harness.SaveFailure() }
            )
            #expect(outcome == .storeFailed)
            #expect(harness.model.isSuspended, "Whoever suspends it resumes it")
            await harness.model.resume(dataWasDeleted: false)

            #expect(harness.copy?.result?.added == 2)
            #expect(harness.savedDrinkCount == 2)
            #expect(harness.model.unhandled.map(\.id) == [Harness.oldest])
            harness.model.screenAppeared(Harness.oldest, isNew: true, in: harness.context)
            let next = harness.model.restore(Harness.oldest, in: harness.context)
            #expect(next != nil)
            await next?.value
        }
    }

    /// A copy that could not be removed is offered again, without the summary of a restore whose
    /// drinks are gone.
    @Test func resume_afterADelete_knowsOnlyTheCopiesThatRemain() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            await harness.model.restore(Harness.newest, in: harness.context)?.value
            #expect(harness.copy?.result != nil)
            await harness.model.suspend()

            await harness.model.resume(dataWasDeleted: true)

            #expect(harness.copy?.records != nil, "The remaining copy is read again")
            #expect(harness.reads.count == 4)
            #expect(harness.copy?.result == nil)
            #expect(harness.copy?.health == .hidden)
        }
    }

    /// The delete removes the samples next, so the write ends at the next drink. When the delete
    /// then fails, Try Again has the drinks that are left.
    @Test func suspend_endsAHealthWriteAtTheNextDrink_andKeepsTheRestForTryAgain() async throws {
        let store = FakeHealthStore()
        let service = HealthService(store: store)
        let drinks = (1...20).map { Plan.drink($0, at: Plan.date.addingTimeInterval(Double($0) * 3_600)) }
        try await Harness.opened(Plan.records(drinks)) { harness in
            await harness.model.restore(Harness.newest, in: harness.context, health: service, isHealthEnabled: true)?.value
            let spoken = harness.spoken
            let write = harness.model.addToHealth(Harness.newest, in: harness.context, using: service)
            for _ in 0..<10_000 where store.saveCount == 0 { await Task.yield() }

            await harness.model.suspend()

            let written = store.saveCount
            #expect(written < 20)
            await write?.value
            #expect(store.saveCount == written, "Nothing is written after the suspension has begun")
            guard case .incomplete(let missing) = harness.copy?.health else {
                Issue.record("The write did not end as incomplete")
                return
            }
            #expect(missing.count == 20 - written)
            #expect(harness.spoken == spoken, "An interruption by the user is no failure to announce")

            await harness.model.resume(dataWasDeleted: false)
            await harness.model.addToHealth(Harness.newest, in: harness.context, using: service)?.value
            #expect(harness.copy?.health == .added)
            #expect(store.saveCount == 20)
        }
    }
}
