import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// The app container and the App Group of one test in a temporary folder, and launches of the app over
/// them. Each launch is a new process: a new `RollbackGate`, unless the test passes one.
@MainActor
final class LaunchFixture {
    static let build = BuildIdentity(bundleVersion: "41", executableModifiedMillis: 1_000)
    static let nextBuild = BuildIdentity(bundleVersion: "42", executableModifiedMillis: 2_000)

    let root: URL
    let location: StoreLocation
    var protectedData = FakeProtectedData(available: true)
    var ops: StoreFileOps = .live
    var capacity: any StorageCapacityProviding = MutableCapacity(100_000_000_000)
    var moveLockTimeout: Duration = .milliseconds(60)
    var openLockTimeout: Duration = .milliseconds(60)
    var now: () -> Date = { Date() }
    /// Writes the state file and the receipt.
    var write: (Data, URL) throws -> Void = { try $0.write(to: $1, options: .atomic) }
    var flush: (URL) throws -> Void = StoreMover.flushToDisk
    var setClass: (URL) -> Void = { _ in }
    var readClass: (URL) -> FileProtectionType? = { _ in nil }
    var backgroundTasks = FakeBackgroundTasks()
    /// Runs around `ModelContainer.init`, as in `E2EStore`.
    var aroundOpen: (() throws -> ModelContainer) throws -> ModelContainer = { try $0() }

    var app: URL { root.appending(path: "App", directoryHint: .isDirectory) }
    var group: URL { root.appending(path: "Group", directoryHint: .isDirectory) }
    var backupRoot: URL { app.appending(path: "PreMigrationBackups", directoryHint: .isDirectory) }
    var recoveryRoot: URL { app.appending(path: "RecoveredStores", directoryHint: .isDirectory) }

    private init(root: URL) {
        self.root = root
        location = StoreLocation(
            groupRoot: root.appending(path: "Group", directoryHint: .isDirectory),
            appSupport: root.appending(path: "App", directoryHint: .isDirectory)
        )
    }

    static func with(
        in parent: URL = FileManager.default.temporaryDirectory, _ body: (LaunchFixture) async throws -> Void
    ) async throws {
        let root = parent.appending(
            path: "launch-\(UUID().uuidString)", directoryHint: .isDirectory
        )
        let fixture = LaunchFixture(root: root)
        defer {
            // `try?`: most tests have no marker here, and a flag that stays shows in the check below.
            try? fixture.letTheMarkerGo()
            StoreFailureFixture.restorePermissionsThenRemove(root)
            #expect(!fixture.exists(root), "the temporary folder stayed")
        }
        for folder in [fixture.app, fixture.group] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        try await body(fixture)
    }

    // MARK: - Files

    func write(_ text: String, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    func save(_ state: StoreState, forStore url: URL) throws {
        try StoreStateFile.save(state, at: StoreStateFile.url(forStore: url), protectionFrom: nil)
    }

    func state(ofStore url: URL) -> StoreState? {
        if case .loaded(let state) = StoreStateFile.load(at: StoreStateFile.url(forStore: url)) { return state }
        return nil
    }

    /// What an interrupted move leaves behind.
    var incoming: URL { group.appending(path: "Store.incoming-0123abcd", directoryHint: .isDirectory) }

    func names(in folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    /// Every file and folder with its bytes, by path. Without the lock file, which holds nothing.
    func snapshot() throws -> [String: Data] {
        var result: [String: Data] = [:]
        for path in try FileManager.default.subpathsOfDirectory(atPath: root.path) where path != "Group/store.lock" {
            let url = root.appending(path: path)
            var isFolder: ObjCBool = false
            _ = FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder)
            result[path] = isFolder.boolValue ? Data() : try Data(contentsOf: url)
        }
        return result
    }

    // MARK: - The widget

    /// Holds the shared lock during `body`, as a widget that reads.
    func whileAWidgetReads(_ body: () async throws -> Void) async throws {
        let lock = try StoreLock.tryAcquire(.shared, at: location.lockURL, creating: true)
        defer { lock.release() }
        try await body()
    }

    /// True when a widget could read now.
    func isLockFree() -> Bool {
        // `try?`: any error means that the lock cannot be taken, which is the answer.
        guard let lock = try? StoreLock.tryAcquire(.exclusive, at: location.lockURL, creating: true) else { return false }
        lock.release()
        return true
    }

    /// A link into a missing folder cannot be opened, which is another error than "in use".
    func makeTheLockFail() throws {
        try FileManager.default.createSymbolicLink(
            at: location.lockURL, withDestinationURL: root.appending(path: "missing/store.lock")
        )
    }

    /// Writes a marker that the app cannot remove. Everything else in the group can change, so that only the
    /// marker can stop a move.
    func makeTheMarkerStay() throws {
        try StoreReadyMarker(schema: "SchemaV6").write(to: location.markerURL)
        try FileManager.default.setAttributes([.immutable: true], ofItemAtPath: location.markerURL.path)
    }

    func letTheMarkerGo() throws {
        try FileManager.default.setAttributes([.immutable: false], ofItemAtPath: location.markerURL.path)
    }

    // MARK: - Placement

    func placementEnvironment(gate: RollbackGate) -> StorePlacement.Environment {
        StorePlacement.Environment(
            isProtectedDataAvailable: { [protectedData] in protectedData.isAvailable },
            rollbackGate: gate, ops: ops, capacity: capacity,
            moveLockTimeout: moveLockTimeout, openLockTimeout: openLockTimeout
        )
    }

    /// The decision of one launch, without the open after it.
    func resolve(
        hasAppGroup: Bool = true, isFirstOpen: Bool = true
    ) async -> Result<StorePlacement, StartupError> {
        let gate = RollbackGate()
        gate.didAttemptOpen = !isFirstOpen
        let access = ExclusiveStoreAccess()
        defer { access.release() }
        do {
            return .success(try await StorePlacement.resolve(
                hasAppGroup ? location : nil, oldStoreURL: location.oldStoreURL, access: access,
                environment: placementEnvironment(gate: gate)
            ))
        } catch {
            return .failure(error)
        }
    }
}
