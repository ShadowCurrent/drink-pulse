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

    // MARK: - Clear

    @Test func clearRecoveredStores_removesFolder() throws {
        let fm = FileManager.default
        let recoveryRoot = makeTempRecoveryRoot()
        try fm.createDirectory(at: recoveryRoot, withIntermediateDirectories: true)
        try "x".write(to: recoveryRoot.appendingPathComponent("dummy.txt"),
                      atomically: true, encoding: .utf8)

        StoreBootstrap.clearRecoveredStores(root: recoveryRoot)
        #expect(!fm.fileExists(atPath: recoveryRoot.path))
    }
}
