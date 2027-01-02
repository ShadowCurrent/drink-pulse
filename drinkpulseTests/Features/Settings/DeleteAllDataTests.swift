import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
struct DeleteAllDataTests {

    // MARK: - Shared helpers (internal: reused by the extensions in +Failures and +Copies)

    /// The folders of one test. The folders of the host app are never touched.
    @MainActor
    struct Folders {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("DeleteAllData-\(UUID().uuidString)", isDirectory: true)
        var recovery: URL { directory.appendingPathComponent("RecoveredStores", isDirectory: true) }
        var backup: URL { directory.appendingPathComponent("PreMigrationBackups", isDirectory: true) }
        var temp: URL { directory.appendingPathComponent("tmp", isDirectory: true) }

        /// A copy, a read marker, a backup and two leftovers of an ended process.
        func fill() throws {
            for file in [
                recovery.appendingPathComponent("copy/default.store"), recovery.appendingPathComponent("reading.json"),
                backup.appendingPathComponent("SchemaV4/default.store"),
                temp.appendingPathComponent("RecoveredStoreScratch-1/default.store"),
                temp.appendingPathComponent("StoreCopyExport-1/default.store"),
            ] {
                try FileManager.default.createDirectory(
                    at: file.deletingLastPathComponent(), withIntermediateDirectories: true
                )
                try Data("copy".utf8).write(to: file)
            }
        }

        func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

        var temporaryNames: [String] {
            (try? FileManager.default.contentsOfDirectory(atPath: temp.path)) ?? []
        }

        func remove() { StoreFailureFixture.restorePermissionsThenRemove(directory) }
    }

    @MainActor
    struct Fixture {
        let container: ModelContainer
        let context: ModelContext
        let profile: UserProfile
        let events: [ConsumptionEvent]
        let store: FakeHealthStore
        let service: HealthService
        let folders: Folders
        let flag = Flag()
        let saved = Flag()
        let reloaded = Flag()
        var removeOldStore: () -> Bool = { true }

        /// The delete with the folders of this fixture.
        @discardableResult
        func run(
            _ scope: DeleteAllData.Scope = .everything, withHealth: Bool = true, save: (ModelContext) throws -> Void = { try $0.save() }
        ) async -> DeleteAllData.Outcome {
            await DeleteAllData.run(
                scope, in: context, healthService: withHealth ? service : nil,
                recoveryRoot: folders.recovery, backupRoot: folders.backup, tempRoot: folders.temp,
                removeOldStore: removeOldStore,
                suspendRecovery: {},
                resetOnboarding: { flag.set(folders) },
                didSave: { saved.set(folders) },
                reloadWidgets: { reloaded.set(folders) },
                save: save
            )
        }
    }

    /// Stands for one step after the save (the onboarding flag, or `didSave`), and remembers what was
    /// on disk when it ran.
    @MainActor
    final class Flag {
        private(set) var count = 0
        private(set) var recoveryExisted = false
        private(set) var backupExisted = false

        func set(_ folders: Folders) {
            count += 1
            recoveryExisted = folders.exists(folders.recovery)
            backupExisted = folders.exists(folders.backup)
        }
    }

    struct Counts: Equatable {
        var events = 0, templates = 0, profiles = 0
    }

    struct SaveFailure: Error {}

    static let complete = DeleteAllData.Outcome.deleted(healthRemovalIncomplete: false, copiesRemain: false)

    func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    /// Two events (each with a seeded Health sample and a cached link), one template and a profile
    /// with non-default values, all saved so a rollback has a saved state to return to.
    func makeFixture(eventCount: Int = 2, in container: ModelContainer? = nil) throws -> Fixture {
        let container = try container ?? makeContainer()
        let context = ModelContext(container)
        var events: [ConsumptionEvent] = []
        var seed: [UUID: UUID] = [:]
        for _ in 0..<eventCount {
            let event = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
            let sample = UUID()
            seed[event.uuid] = sample
            event.healthKitUUID = sample
            context.insert(event)
            events.append(event)
        }
        let seeded = FakeHealthStore(seed: seed)
        context.insert(DrinkTemplate(name: "Lager", category: .beer, defaultVolumeMl: 500,
                                     abv: 0.05, icon: "🍺"))
        let profile = UserProfile(bodyWeightKg: 95, biologicalSex: .female, guidelineChoice: .us,
                                  weeklyGoalGrams: 250, unitSystem: .imperial, currency: "EUR",
                                  abvPrecisionPermille: 2, alcoholUnit: .grams)
        profile.modifiedDate = Date(timeIntervalSince1970: 1_000)
        context.insert(profile)
        try context.save()
        let folders = Folders()
        try folders.fill()
        return Fixture(container: container, context: context, profile: profile, events: events,
                       store: seeded, service: HealthService(store: seeded), folders: folders)
    }

    /// What a second context sees, so only saved changes count.
    func counts(in container: ModelContainer) throws -> Counts {
        let other = ModelContext(container)
        return Counts(
            events: try other.fetchCount(FetchDescriptor<ConsumptionEvent>()),
            templates: try other.fetchCount(FetchDescriptor<DrinkTemplate>()),
            profiles: try other.fetchCount(FetchDescriptor<UserProfile>())
        )
    }

    // MARK: - Happy path

    @Test func run_returnsDeleted_whenEverythingSucceeds() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        #expect(await fx.run() == Self.complete)
    }

    @Test func run_removesHealthSamples_beforeTheStoreSave() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        var deletesAtSave: Int?

        await fx.run { context in
            deletesAtSave = fx.store.deleteCount
            try context.save()
        }

        #expect(deletesAtSave == fx.events.count)
    }

    @Test func run_commitsTheDelete_visibleToASecondContext() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        await fx.run()

        #expect(try counts(in: fx.container) == Counts())
    }

    /// D-19: no profile with assumed values takes the place of the deleted one.
    @Test func run_deletesEveryProfile() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        fx.context.insert(UserProfile(bodyWeightKg: 60, biologicalSex: .male))
        try fx.context.save()

        await fx.run()

        #expect(try counts(in: fx.container).profiles == 0)
    }

    @Test func run_clearsCopies_backups_andFlag_onlyAfterTheSave() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        let folders = fx.folders
        var existedAtSave: [Bool] = []
        var flagsAtSave: Int?

        await fx.run { context in
            existedAtSave = [folders.recovery, folders.backup].map(folders.exists)
            flagsAtSave = fx.flag.count
            try context.save()
        }

        #expect(existedAtSave == [true, true])
        #expect(flagsAtSave == 0)
        #expect(!folders.exists(folders.recovery))
        #expect(!folders.exists(folders.backup))
        #expect(folders.temporaryNames.isEmpty)
        #expect(fx.flag.count == 1)
    }

    @Test func run_worksWithoutHealthService() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        #expect(await fx.run(withHealth: false) == Self.complete)
        #expect(try counts(in: fx.container).events == 0)
    }

    /// Edge REC-14/empty: a second run, or a run right after setup was left.
    @Test func run_succeeds_withoutAnyData() async throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        let folders = Folders()
        defer { folders.remove() }
        try FileManager.default.createDirectory(at: folders.temp, withIntermediateDirectories: true)
        var flags = 0

        let outcome = await DeleteAllData.run(
            .everything, in: context, healthService: HealthService(store: FakeHealthStore()),
            recoveryRoot: folders.recovery, backupRoot: folders.backup, tempRoot: folders.temp,
            removeOldStore: { true }, suspendRecovery: {}, resetOnboarding: { flags += 1 }
        )

        #expect(outcome == Self.complete)
        #expect(flags == 1)
    }
}
