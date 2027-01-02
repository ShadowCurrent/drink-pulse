import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Whole launches through `StoreOpenPipeline`, with the production environment and real stores.
extension LaunchFixture {

    struct Launch {
        var error: StartupError?
        /// The store that the container has open; nil when the launch failed.
        var storeURL: URL?
        var records: StoreRecords?
        var openCalls = 0
        /// Whether a widget could have read the store while the container opened.
        var wasLockFreeDuringOpen: Bool?

        var diagnosis: StoreDiagnosis? { error?.diagnostics.diagnosis }
        var blockedStep: StartupDiagnostics.BlockedStep? { error?.diagnostics.blockedStep }
        var drinks: Int? { records?.snapshot.eventCount }
    }

    /// One app process. `onOpened` runs with the open container; afterwards the process ends, so its files
    /// are closed when this returns.
    func launch(
        plan: any SchemaMigrationPlan.Type = MigrationPlan.self, build: BuildIdentity = LaunchFixture.build,
        hasAppGroup: Bool = true, gate: RollbackGate = RollbackGate(),
        onOpened: (ModelContainer) async throws -> Void = { _ in }
    ) async throws -> Launch {
        var launch = Launch()
        do {
            let container = try await pipeline(
                plan: plan, build: build, hasAppGroup: hasAppGroup, gate: gate, willOpen: { [self] in
                    launch.openCalls += 1
                    // The probe would create a missing lock file, and then the test would change the group.
                    launch.wasLockFreeDuringOpen = !exists(location.lockURL) || isLockFree()
                }
            ).open()
            launch.storeURL = container.configurations.first?.url
            try await onOpened(container)
            launch.records = try .take(from: container.mainContext)
        } catch let error as StartupError {
            launch.error = error
        }
        #expect(waitUntilClosed())
        return launch
    }

    func pipeline(
        plan: any SchemaMigrationPlan.Type = MigrationPlan.self, build: BuildIdentity = LaunchFixture.build,
        hasAppGroup: Bool = true, gate: RollbackGate, willOpen: @escaping () -> Void
    ) -> StoreOpenPipeline {
        StoreOpenPipeline(
            location: hasAppGroup ? location : nil, oldStoreURL: location.oldStoreURL,
            placement: placementEnvironment(gate: gate),
            makeEnvironment: { [self] url, holdsExclusiveAccess in
                let schema = MigrationFixtures.liveSchema()
                let configuration = ModelConfiguration(schema: schema, url: url)
                var environment = StoreOpenEnvironment.production(
                    schema: schema, configuration: configuration, protectedData: protectedData,
                    backupRoot: backupRoot, recoveryRoot: recoveryRoot, holdsExclusiveAccess: holdsExclusiveAccess
                )
                environment.build = build
                environment.ops = ops
                environment.backup = PreMigrationBackup(
                    root: backupRoot, ops: ops, verifyCopy: environment.backup.verifyCopy
                )
                environment.capacity = capacity
                environment.now = now
                environment.writeState = write
                environment.lastStageIsCustom = MigrationPlan.isCustom(plan.stages.last)
                environment.open = {
                    willOpen()
                    return try self.aroundOpen {
                        try ModelContainer(for: schema, migrationPlan: plan, configurations: [configuration])
                    }
                }
                return environment
            },
            flush: flush, readClass: readClass, setClass: setClass, backgroundTasks: backgroundTasks
        )
    }

    func addDrink(_ container: ModelContainer) throws {
        container.mainContext.insert(ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺"))
        try container.mainContext.save()
    }

    /// Writes a store with `seed` and waits until its files are closed.
    func seed(_ seed: RecoveredCopyFixture.Seed, at url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try autoreleasepool { try seed.write(to: url) }
        #expect(waitUntilClosed())
    }

    /// The lock file does not count: a widget of the test or the launch itself may hold it.
    func waitUntilClosed() -> Bool {
        let deadline = ContinuousClock.now + .seconds(10)
        while StoreHandles.openFiles(under: root).contains(where: { !$0.hasSuffix("/store.lock") }) {
            guard ContinuousClock.now < deadline else { return false }
            usleep(1_000)
        }
        return true
    }

    var marker: StoreReadyMarker? { StoreReadyMarker.read(at: location.markerURL) }
}
