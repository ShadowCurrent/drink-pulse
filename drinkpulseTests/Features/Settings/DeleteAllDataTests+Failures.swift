import Testing
import Foundation
import SwiftData
@testable import drinkpulse

extension DeleteAllDataTests {

    private func failingSave(_ context: ModelContext) throws { throw SaveFailure() }

    private func rootExists(_ fx: Fixture) -> Bool {
        FileManager.default.fileExists(atPath: fx.recoveryRoot.path)
    }

    @Test func run_returnsStoreFailed_andKeepsEverything_whenSaveThrows() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }

        let outcome = await DeleteAllData.run(in: fx.context, profile: fx.profile, healthService: fx.service,
                                              recoveryRoot: fx.recoveryRoot, save: failingSave)

        #expect(outcome == .storeFailed)
        let remaining = try counts(in: fx.container)
        #expect(remaining.events == fx.events.count)
        #expect(remaining.templates == 1)
        #expect(rootExists(fx))
    }

    @Test func run_restoresProfile_whenSaveThrows() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }

        _ = await DeleteAllData.run(in: fx.context, profile: fx.profile, healthService: fx.service,
                                    recoveryRoot: fx.recoveryRoot, save: failingSave)

        #expect(fx.profile.bodyWeightKg == 95)
        #expect(fx.profile.biologicalSex == .female)
        #expect(fx.profile.guidelineChoice == .us)
        #expect(fx.profile.currency == "EUR")
        #expect(fx.profile.alcoholUnit == .grams)
        #expect(fx.profile.modifiedDate == Date(timeIntervalSince1970: 1_000))
    }

    @Test func run_hasAlreadyRemovedHealthSamples_whenSaveThrows() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }

        _ = await DeleteAllData.run(in: fx.context, profile: fx.profile, healthService: fx.service,
                                    recoveryRoot: fx.recoveryRoot, save: failingSave)

        #expect(fx.store.deleteCount == fx.events.count)
    }

    @Test func run_warnsAndStillDeletes_whenHealthWriteIsDenied() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }
        fx.store.status = .denied

        let outcome = await DeleteAllData.run(in: fx.context, profile: fx.profile,
                                              healthService: fx.service, recoveryRoot: fx.recoveryRoot)

        #expect(outcome == .deleted(healthRemovalIncomplete: true))
        #expect(try counts(in: fx.container).events == 0)
        #expect(!rootExists(fx))
    }

    @Test func run_warnsAndStillDeletes_whenSomeHealthDeletesFail() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }
        fx.store.failingDeleteUUIDs = [fx.events[0].healthKitUUID!]

        let outcome = await DeleteAllData.run(in: fx.context, profile: fx.profile,
                                              healthService: fx.service, recoveryRoot: fx.recoveryRoot)

        #expect(outcome == .deleted(healthRemovalIncomplete: true))
        #expect(try counts(in: fx.container).events == 0)
        #expect(!rootExists(fx))
    }

    @Test func run_storeFailureOutranksHealthWarning() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }
        fx.store.status = .denied

        let outcome = await DeleteAllData.run(in: fx.context, profile: fx.profile, healthService: fx.service,
                                              recoveryRoot: fx.recoveryRoot, save: failingSave)

        #expect(outcome == .storeFailed)
        #expect(rootExists(fx))
    }

    @Test func run_neverPromptsAndStaysSilent_whenHealthNotDetermined() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }
        fx.store.status = .notDetermined
        fx.store.authorizesOnRequest = true

        let outcome = await DeleteAllData.run(in: fx.context, profile: fx.profile,
                                              healthService: fx.service, recoveryRoot: fx.recoveryRoot)

        #expect(outcome == .deleted(healthRemovalIncomplete: false))
        #expect(fx.store.authRequestCount == 0)
        #expect(try counts(in: fx.container).events == 0)
    }

    @Test func run_deletesEventsAndTemplates_whenProfileIsNil() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }

        let outcome = await DeleteAllData.run(in: fx.context, profile: nil,
                                              healthService: fx.service, recoveryRoot: fx.recoveryRoot)

        #expect(outcome == .deleted(healthRemovalIncomplete: false))
        let remaining = try counts(in: fx.container)
        #expect(remaining.events == 0)
        #expect(remaining.templates == 0)
    }

    @Test func run_succeedsOnRetry_afterAFailedSave() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }

        let first = await DeleteAllData.run(in: fx.context, profile: fx.profile, healthService: fx.service,
                                            recoveryRoot: fx.recoveryRoot, save: failingSave)
        let second = await DeleteAllData.run(in: fx.context, profile: fx.profile, healthService: fx.service,
                                             recoveryRoot: fx.recoveryRoot)

        #expect(first == .storeFailed)
        #expect(second == .deleted(healthRemovalIncomplete: false))
        #expect(try counts(in: fx.container).events == 0)
        #expect(!rootExists(fx))
    }

    @Test func run_touchesNothing_whenFlushingEarlierChangesFails() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }
        fx.context.insert(ConsumptionEvent(volumeMl: 330, abv: 0.04, category: .beer, icon: "🍺"))
        #expect(fx.context.hasChanges)

        let outcome = await DeleteAllData.run(in: fx.context, profile: fx.profile, healthService: fx.service,
                                              recoveryRoot: fx.recoveryRoot, save: failingSave)

        #expect(outcome == .storeFailed)
        #expect(fx.store.deleteCount == 0)
        #expect(rootExists(fx))
    }
}
