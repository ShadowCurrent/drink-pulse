import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
struct DeleteAllDataTests {

    // MARK: - Shared helpers (internal: reused by DeleteAllDataTests+Failures)

    struct Fixture {
        let container: ModelContainer
        let context: ModelContext
        let profile: UserProfile
        let events: [ConsumptionEvent]
        let store: FakeHealthStore
        let service: HealthService
        let recoveryRoot: URL
    }

    /// Observations taken from inside the injected `save` closure, to pin the call order.
    final class SaveProbe {
        var healthDeletesAtSave: Int?
        var recoveryRootExistedAtSave: Bool?
    }

    struct SaveFailure: Error {}

    func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    func makeRecoveryRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("DeleteAllData-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try Data("snapshot".utf8).write(to: root.appendingPathComponent("store.sqlite"))
        return root
    }

    /// Two events (each with a seeded Health sample and a cached link), one template and a profile
    /// with non-default values, all saved so a rollback has a saved state to return to.
    func makeFixture(eventCount: Int = 2, linked: Bool = true) throws -> Fixture {
        let container = try makeContainer()
        let context = ModelContext(container)
        var events: [ConsumptionEvent] = []
        var seed: [UUID: UUID] = [:]
        for _ in 0..<eventCount {
            let event = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
            if linked {
                let sample = UUID()
                seed[event.uuid] = sample
                event.healthKitUUID = sample
            }
            context.insert(event)
            events.append(event)
        }
        let seeded = FakeHealthStore(seed: seed)
        context.insert(DrinkTemplate(name: "Lager", category: .beer, defaultVolumeMl: 500,
                                     abv: 0.05, icon: "🍺", colorHex: "#FFAA00"))
        let profile = UserProfile(bodyWeightKg: 95, biologicalSex: .female, guidelineChoice: .us,
                                  weeklyGoalGrams: 250, unitSystem: .imperial, currency: "EUR",
                                  abvPrecisionPermille: 2, alcoholUnit: .grams)
        profile.modifiedDate = Date(timeIntervalSince1970: 1_000)
        context.insert(profile)
        try context.save()
        return Fixture(container: container, context: context, profile: profile, events: events,
                       store: seeded, service: HealthService(store: seeded),
                       recoveryRoot: try makeRecoveryRoot())
    }

    func counts(in container: ModelContainer) throws -> (events: Int, templates: Int) {
        let other = ModelContext(container)
        return (try other.fetchCount(FetchDescriptor<ConsumptionEvent>()),
                try other.fetchCount(FetchDescriptor<DrinkTemplate>()))
    }

    // MARK: - Happy path

    @Test func run_returnsDeleted_whenEverythingSucceeds() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }

        let outcome = await DeleteAllData.run(in: fx.context, profile: fx.profile,
                                              healthService: fx.service, recoveryRoot: fx.recoveryRoot)

        #expect(outcome == .deleted(healthRemovalIncomplete: false))
    }

    @Test func run_removesHealthSamples_beforeTheStoreSave() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }
        let probe = SaveProbe()
        let store = fx.store

        _ = await DeleteAllData.run(in: fx.context, profile: fx.profile, healthService: fx.service,
                                    recoveryRoot: fx.recoveryRoot) { context in
            probe.healthDeletesAtSave = store.deleteCount
            try context.save()
        }

        #expect(probe.healthDeletesAtSave == fx.events.count)
    }

    @Test func run_commitsTheDelete_visibleToASecondContext() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }

        _ = await DeleteAllData.run(in: fx.context, profile: fx.profile,
                                    healthService: fx.service, recoveryRoot: fx.recoveryRoot)

        let remaining = try counts(in: fx.container)
        #expect(remaining.events == 0)
        #expect(remaining.templates == 0)
    }

    @Test func run_resetsProfileToDefaults_andTouchesIt() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }
        let before = fx.profile.modifiedDate

        _ = await DeleteAllData.run(in: fx.context, profile: fx.profile,
                                    healthService: fx.service, recoveryRoot: fx.recoveryRoot)

        let p = fx.profile
        #expect(p.bodyWeightKg == 70.0)
        #expect(p.biologicalSex == .male)
        #expect(p.guidelineChoice == .who)
        #expect(p.weeklyGoalGrams == 100.0)
        #expect(p.unitSystem == .metric)
        #expect(p.currency == "USD")
        #expect(p.abvPrecisionPermille == 5)
        #expect(p.alcoholUnit == .standardDrinks)
        #expect(p.modifiedDate > before)
    }

    @Test func run_clearsRecoverySnapshots_onlyAfterTheSave() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }
        let probe = SaveProbe()
        let root = fx.recoveryRoot
        #expect(FileManager.default.fileExists(atPath: root.path))

        _ = await DeleteAllData.run(in: fx.context, profile: fx.profile, healthService: fx.service,
                                    recoveryRoot: root) { context in
            probe.recoveryRootExistedAtSave = FileManager.default.fileExists(atPath: root.path)
            try context.save()
        }

        #expect(probe.recoveryRootExistedAtSave == true)
        #expect(!FileManager.default.fileExists(atPath: root.path))
    }

    @Test func run_worksWithoutHealthService() async throws {
        let fx = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fx.recoveryRoot) }

        let outcome = await DeleteAllData.run(in: fx.context, profile: fx.profile,
                                              healthService: nil, recoveryRoot: fx.recoveryRoot)

        #expect(outcome == .deleted(healthRemovalIncomplete: false))
        #expect(try counts(in: fx.container).events == 0)
    }
}
