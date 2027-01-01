import Foundation
import SwiftData
@testable import drinkpulse

/// A temp store directory with private backup and recovery roots, opened through the
/// production `StoreOpenEnvironment` with a chosen migration plan and build identity
/// (plan 14-05). Never touches the host app's Application Support.
@MainActor
final class E2EStore {

    struct LaunchResult {
        var error: StartupError?
        /// `ConsumptionEvent` count in the opened container; nil when the launch failed.
        var eventCount: Int?
        var openCalls = 0
        /// The raw error the open closure threw, if any.
        var openError: (any Error)?
        /// The error `onOpened` threw, if any.
        var hookError: (any Error)?
    }

    let directory: URL
    let storeURL: URL
    let backupRoot: URL
    let recoveryRoot: URL
    /// Wraps each file operation; the disk-usage tests sample after every call.
    var ops: StoreFileOps = .live
    /// Runs around `ModelContainer.init`; the disk-usage tests start and stop a sampler.
    var aroundOpen: (() throws -> ModelContainer) throws -> ModelContainer = { try $0() }
    /// Runs with the container of a successful launch, before the "process" ends.
    var onOpened: (ModelContainer) throws -> Void = { _ in }

    /// Set to run two launches in one process; otherwise each launch gets a fresh gate.
    var sharedGate: RollbackGate?

    init(directory: URL) {
        self.directory = directory
        self.storeURL = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
        self.backupRoot = directory.appendingPathComponent("PreMigrationBackups", isDirectory: true)
        self.recoveryRoot = directory.appendingPathComponent("RecoveredStores", isDirectory: true)
    }

    static func with(_ body: (E2EStore) throws -> Void) throws {
        try StoreFailureFixture.withTemporaryDirectory { try body(E2EStore(directory: $0)) }
    }

    /// The main file of the single-latest backup (the folder is named after the source schema).
    var backupMain: URL {
        let folder = folders(in: backupRoot).first ?? "missing"
        return backupRoot.appendingPathComponent(folder, isDirectory: true)
            .appendingPathComponent(storeURL.lastPathComponent)
    }

    /// One app process: a fresh coordinator and a fresh rollback gate over the same directory.
    func launch(plan: any SchemaMigrationPlan.Type, build: BuildIdentity) -> LaunchResult {
        var result = LaunchResult()
        let schema = MigrationFixtures.liveSchema()
        let configuration = ModelConfiguration(schema: schema, url: storeURL)
        var env = StoreOpenEnvironment.production(
            schema: schema, configuration: configuration, protectedData: SystemProtectedData(),
            backupRoot: backupRoot, recoveryRoot: recoveryRoot, holdsExclusiveAccess: true
        )
        env.build = build
        env.ops = ops
        env.backup = PreMigrationBackup(
            root: backupRoot, ops: ops, verifyCopy: { QuiescentStoreReader.quickCheck($0) == .ok }
        )
        env.rollbackGate = sharedGate ?? RollbackGate()
        env.lastStageIsCustom = MigrationPlan.isCustom(plan.stages.last)
        let around = aroundOpen
        env.open = {
            result.openCalls += 1
            do {
                return try around {
                    try ModelContainer(for: schema, migrationPlan: plan, configurations: [configuration])
                }
            } catch {
                result.openError = error
                throw error
            }
        }
        do {
            let container = try StoreOpenCoordinator(env: env).open()
            result.eventCount = try? container.mainContext.fetchCount(FetchDescriptor<ConsumptionEvent>())
            do { try onOpened(container) } catch { result.hookError = error }
        } catch {
            result.error = error
        }
        return result
    }

    func loadState() -> StoreState? {
        if case .loaded(let state) = StoreStateFile.load(at: StoreStateFile.url(forStore: storeURL)) { return state }
        return nil
    }

    func saveState(_ state: StoreState) throws {
        try StoreStateFile.save(state, at: StoreStateFile.url(forStore: storeURL), protectionFrom: nil)
    }

    func folders(in root: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []).filter { !$0.hasPrefix(".") }.sorted()
    }

    /// Main file and `-wal` by bytes; `-shm` by size only (SQLite rewrites its index on any open,
    /// 14-01 deviation 1), or left out. Missing files are absent keys.
    static func bytes(of storeURL: URL, includeShm: Bool = true) throws -> [String: Data] {
        var result: [String: Data] = [:]
        for suffix in ["", "-wal", "-shm"] where includeShm || suffix != "-shm" {
            let url = URL(fileURLWithPath: storeURL.path + suffix)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            if suffix == "-shm" {
                let size = try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int ?? -1
                result[suffix] = Data("size:\(size)".utf8)
            } else {
                result[suffix] = try Data(contentsOf: url)
            }
        }
        return result
    }
}

extension E2EStore.LaunchResult {
    var diagnosis: StoreDiagnosis? { error?.diagnostics.diagnosis }
}
