import Foundation
import SwiftData
@testable import drinkpulse

/// A thrown open error that is not a SwiftData version error (classified `other`).
struct InjectedOpenError: Error {}

/// A temp store directory with private backup and recovery roots and scripted seams for
/// `StoreOpenCoordinator` (plan 14-04). Never touches the host app's Application Support.
@MainActor
final class StoreOpenHarness {
    enum OpenBehavior {
        /// The production open call on the fixture store.
        case real
        /// Throws `InjectedOpenError` without touching a file.
        case fail
        /// Appends bytes to the live main file (a half-applied migration), then throws.
        case mutateThenFail
    }

    let directory: URL
    let storeURL: URL
    let backupRoot: URL
    let recoveryRoot: URL
    var build = BuildIdentity(bundleVersion: "7", executableModifiedMillis: 1_000)
    /// Free space the capacity seam reports; read at every call.
    var available: Int64? {
        get { capacity.value }
        set { capacity.value = newValue }
    }
    /// When set, the open closure switches `available` to this value before it returns or throws.
    var availableAfterOpen: Int64?
    let capacity = MutableCapacity(100_000_000_000)
    /// Protected-data readings in order; the last one repeats.
    var protectedData: [Bool] = [true]
    var openBehavior: OpenBehavior = .real
    var currentDigest: String?
    var failStateWrites = false
    var ops: StoreFileOps = .live
    var verifyCopy: @Sendable (URL) -> Bool = { QuiescentStoreReader.quickCheck($0) == .ok }
    var gate = RollbackGate()
    var lastStageIsCustom = false
    var holdsExclusiveAccess = true
    private(set) var openCalls = 0
    private(set) var stateSeenByOpen: [StoreState?] = []
    private(set) var stateWrites = 0

    init(directory: URL) {
        self.directory = directory
        self.storeURL = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
        self.backupRoot = directory.appendingPathComponent("PreMigrationBackups", isDirectory: true)
        self.recoveryRoot = directory.appendingPathComponent("RecoveredStores", isDirectory: true)
    }

    static func with(_ body: (StoreOpenHarness) throws -> Void) throws {
        try StoreFailureFixture.withTemporaryDirectory { try body(StoreOpenHarness(directory: $0)) }
    }

    var set: StoreFileSet { StoreFileSet(storeURL: storeURL) }
    var stateURL: URL { StoreStateFile.url(forStore: storeURL) }

    func seed(events: Int = 5) throws {
        try StoreFailureFixture.seedValidStore(at: storeURL, events: events)
    }

    func loadState() -> StoreState? {
        if case .loaded(let state) = StoreStateFile.load(at: stateURL) { return state }
        return nil
    }

    func saveState(_ state: StoreState) throws {
        try StoreStateFile.save(state, at: stateURL, protectionFrom: nil)
    }

    func environment() -> StoreOpenEnvironment {
        StoreOpenEnvironment(
            storeURL: storeURL,
            currentAppSchema: "SchemaV7",
            build: build,
            backup: PreMigrationBackup(root: backupRoot, ops: ops, verifyCopy: verifyCopy),
            recoveryRoot: recoveryRoot,
            ops: ops,
            capacity: capacity,
            isProtectedDataAvailable: { [unowned self] in nextProtectedReading() },
            probe: { StoreProbe.run(storeURL: $0) },
            readDigest: { QuiescentStoreReader.digest(at: $0) },
            currentSchemaDigest: { [unowned self] in currentDigest },
            open: { [unowned self] in try performOpen() },
            writeState: { [unowned self] data, url in
                stateWrites += 1
                if failStateWrites { throw InjectedOpenError() }
                try data.write(to: url, options: .atomic)
            },
            now: { Date(timeIntervalSince1970: 1_800_000_000) },
            rollbackGate: gate,
            lastStageIsCustom: lastStageIsCustom,
            holdsExclusiveAccess: holdsExclusiveAccess
        )
    }

    /// One app launch: a fresh coordinator over the same directory.
    func launch() -> Result<ModelContainer, StartupError> {
        do {
            return .success(try StoreOpenCoordinator(env: environment()).open())
        } catch {
            return .failure(error)
        }
    }

    func launchError() -> StartupError? {
        if case .failure(let error) = launch() { return error }
        return nil
    }

    /// Every file under the harness directory, keyed by relative path, with its bytes.
    func snapshot() -> [String: Data] {
        var result: [String: Data] = [:]
        let base = directory.standardizedFileURL.path
        guard let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil) else {
            return result
        }
        for case let url as URL in enumerator {
            var isDirectory: ObjCBool = false
            FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
            let key = String(url.standardizedFileURL.path.dropFirst(base.count))
            result[key] = isDirectory.boolValue ? Data() : (try? Data(contentsOf: url)) ?? Data()
        }
        return result
    }

    func folders(in root: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []).sorted()
    }

    func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    // MARK: - Seams

    private func nextProtectedReading() -> Bool {
        protectedData.count > 1 ? protectedData.removeFirst() : protectedData[0]
    }

    private func performOpen() throws -> ModelContainer {
        openCalls += 1
        stateSeenByOpen.append(loadState())
        if let availableAfterOpen { available = availableAfterOpen }
        switch openBehavior {
        case .real:
            let schema = MigrationFixtures.liveSchema()
            return try ModelContainer(
                for: schema, migrationPlan: MigrationPlan.self,
                configurations: [ModelConfiguration(schema: schema, url: storeURL)]
            )
        case .fail:
            throw InjectedOpenError()
        case .mutateThenFail:
            let handle = try FileHandle(forWritingTo: storeURL)
            try handle.seekToEnd()
            try handle.write(contentsOf: Data(repeating: 0x5A, count: 4096))
            try handle.close()
            throw InjectedOpenError()
        }
    }
}

/// A free-space reading tests can change between pipeline steps.
final class MutableCapacity: StorageCapacityProviding, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: Int64?

    init(_ value: Int64?) { stored = value }

    var value: Int64? {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }

    func availableForImportantUsage(at url: URL) -> Int64? { value }
}
