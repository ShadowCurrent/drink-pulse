import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
struct StoreBootstrapTests {

    func makeTempStoreURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("sqlite")
    }

    /// A private recovery root per test, so tests never share (or pollute) the real
    /// `Application Support/RecoveredStores` folder and cannot race each other.
    func makeTempRecoveryRoot() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("RecoveredStores-\(UUID().uuidString)", isDirectory: true)
    }

    // MARK: - Happy path

    @Test func makeContainer_opensCleanStore() throws {
        let url = makeTempStoreURL()
        let schema = Schema([ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self])
        let config = ModelConfiguration(schema: schema, url: url)

        let container = try StoreBootstrap.makeTestContainer(schema: schema, configuration: config)
        _ = container.mainContext
    }

    // MARK: - Open failure (Phase 14, D-14)

    /// G3. The unreadable store comes from `StoreFailureFixture.with(.unreadable)`, which also
    /// restores permissions and removes the store afterwards. Since Phase 14 an open failure is
    /// reported, never moved aside.
    @Test func makeContainer_unreadableStore_throwsUnknown_andLeavesFilesInPlace() throws {
        try StoreFailureFixture.with(.unreadable) { fixture in
            let rootCount = StoreOpenFailureTests.recoveryRootEntryCount()
            let schema = MigrationFixtures.liveSchema()
            let error = #expect(throws: StartupError.self) {
                try StoreBootstrap.makeTestContainer(
                    schema: schema,
                    configuration: ModelConfiguration(schema: schema, url: fixture.storeURL),
                    protectedData: FakeProtectedData(available: true)
                )
            }
            #expect(error?.variant == .unknown)
            #expect(FileManager.default.fileExists(atPath: fixture.storeURL.path))
            #expect(StoreOpenFailureTests.recoveryRootEntryCount() == rootCount)
        }
    }

    // MARK: - Recovery: original files are NOT deleted

    @Test func recoverStore_movesFilesNotDeletes() throws {
        let url = makeTempStoreURL()
        let recoveryRoot = makeTempRecoveryRoot()
        let fm = FileManager.default
        defer { try? fm.removeItem(at: recoveryRoot) }

        try "fake store data".write(to: url, atomically: true, encoding: .utf8)
        #expect(fm.fileExists(atPath: url.path))

        try StoreBootstrap.recoverStore(at: url, recoveryRoot: recoveryRoot)

        #expect(!fm.fileExists(atPath: url.path))
    }

    @Test func recoverStore_filesArePresentInRecoveredFolder() throws {
        let url = makeTempStoreURL()
        let recoveryRoot = makeTempRecoveryRoot()
        let fm = FileManager.default
        defer { try? fm.removeItem(at: recoveryRoot) }

        try "fake store data".write(to: url, atomically: true, encoding: .utf8)
        try StoreBootstrap.recoverStore(at: url, recoveryRoot: recoveryRoot)

        let snapshots = try fm.contentsOfDirectory(atPath: recoveryRoot.path)
        #expect(snapshots.count == 1)
        let snapshot = recoveryRoot.appendingPathComponent(try #require(snapshots.first))
        #expect(fm.fileExists(atPath: snapshot.appendingPathComponent(url.lastPathComponent).path))
    }

    @Test func recoverStore_twoRecoveriesInTheSameSecond_keepSeparateSnapshots() throws {
        let url = makeTempStoreURL()
        let recoveryRoot = makeTempRecoveryRoot()
        let fm = FileManager.default
        defer { try? fm.removeItem(at: recoveryRoot) }

        try "first".write(to: url, atomically: true, encoding: .utf8)
        try StoreBootstrap.recoverStore(at: url, recoveryRoot: recoveryRoot)
        try "second".write(to: url, atomically: true, encoding: .utf8)
        try StoreBootstrap.recoverStore(at: url, recoveryRoot: recoveryRoot)

        #expect(try fm.contentsOfDirectory(atPath: recoveryRoot.path).count == 2)
        #expect(!fm.fileExists(atPath: url.path))
    }

    // MARK: - No count-based trim (REC-11, D-17)

    @Test func recoverStore_neverDeletesOlderFolders() throws {
        let fm = FileManager.default
        let recoveryRoot = makeTempRecoveryRoot()
        defer { try? fm.removeItem(at: recoveryRoot) }

        var created: [URL] = []
        for _ in 0..<4 {
            let url = makeTempStoreURL()
            try "fake".write(to: url, atomically: true, encoding: .utf8)
            created.append(try StoreBootstrap.recoverStore(at: url, recoveryRoot: recoveryRoot))
        }

        #expect(try fm.contentsOfDirectory(atPath: recoveryRoot.path).count == 4)
        #expect(created.allSatisfy { fm.fileExists(atPath: $0.path) })
    }

    // MARK: - Clear (Delete All Data, REC-14)

    enum Clear: CaseIterable, Sendable {
        case recoveredStores, preMigrationBackups

        var folderName: String { self == .recoveredStores ? "RecoveredStores" : "PreMigrationBackups" }

        func callAsFunction(_ root: URL?) -> Bool {
            switch self {
            case .recoveredStores: StoreBootstrap.clearRecoveredStores(root: root)
            case .preMigrationBackups: StoreBootstrap.clearPreMigrationBackups(root: root)
            }
        }
    }

    /// `Application Support` in small: the live store, its state file, and the folder to clear.
    private func withStoreFolder(_ clear: Clear, _ body: (_ directory: URL, _ root: URL) throws -> Void) throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let root = directory.appendingPathComponent(clear.folderName, isDirectory: true)
            try FileManager.default.createDirectory(
                at: root.appendingPathComponent("copy", isDirectory: true), withIntermediateDirectories: true
            )
            for file in ["default.store", "default.store.state.json", "\(clear.folderName)/copy/default.store"] {
                try Data(file.utf8).write(to: directory.appendingPathComponent(file))
            }
            try body(directory, root)
        }
    }

    @Test(arguments: Clear.allCases)
    func clear_removesTheFolder(_ clear: Clear) throws {
        try withStoreFolder(clear) { _, root in
            #expect(clear(root))
            #expect(!FileManager.default.fileExists(atPath: root.path))
        }
    }

    @Test(arguments: Clear.allCases)
    func clear_neverTouchesTheParentFolder(_ clear: Clear) throws {
        try withStoreFolder(clear) { directory, root in
            _ = clear(root)
            let names = try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted()
            #expect(names == ["default.store", "default.store.state.json"])
        }
    }

    @Test(arguments: Clear.allCases)
    func clear_isSuccess_forAMissingFolder(_ clear: Clear) throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            #expect(clear(directory.appendingPathComponent(clear.folderName)))
            #expect(FileManager.default.fileExists(atPath: directory.path))
        }
    }

    @Test(arguments: Clear.allCases)
    func clear_reportsFailure_whenAFileCannotBeRemoved(_ clear: Clear) throws {
        try withStoreFolder(clear) { _, root in
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o555], ofItemAtPath: root.appendingPathComponent("copy").path
            )
            #expect(!clear(root))
            #expect(FileManager.default.fileExists(atPath: root.path))
        }
    }

    /// Without a known location nothing was removed, so nobody may say that it was.
    @Test(arguments: Clear.allCases)
    func clear_reportsFailure_withoutALocation(_ clear: Clear) {
        #expect(!clear(nil))
    }
}
