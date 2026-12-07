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

        let container = try StoreBootstrap.makeContainer(schema: schema, configuration: config)
        _ = container.mainContext
    }

    // MARK: - Recovery path

    /// G3. The unreadable store comes from `StoreFailureFixture.with(.unreadable)`, which also
    /// restores permissions and removes the store afterwards. Phase 14 (D-14) rewrites the
    /// asserted behaviour; this keeps today's assertions.
    @Test func makeContainer_unreadableStore_recoversAndReturnsFreshContainer() throws {
        let recoveryRoot = makeTempRecoveryRoot()
        // Ignorable: a leftover temp recovery folder holds only synthetic fixture data.
        defer { try? FileManager.default.removeItem(at: recoveryRoot) }

        try StoreFailureFixture.with(.unreadable) { fixture in
            let schema = MigrationFixtures.liveSchema()
            let recovered = try StoreBootstrap.makeContainerReportingRecovery(
                schema: schema,
                configuration: ModelConfiguration(schema: schema, url: fixture.storeURL),
                recoveryRoot: recoveryRoot
            )
            #expect(recovered.didRecover)
            _ = recovered.container.mainContext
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

    // MARK: - Trimming

    @Test func recoverStore_keepsAtMostMaxSnapshots() throws {
        let fm = FileManager.default
        let recoveryRoot = makeTempRecoveryRoot()
        defer { try? fm.removeItem(at: recoveryRoot) }

        let overLimit = StoreBootstrap.maxRecoveredStores + 2
        var seededNames: [String] = []
        for i in 0..<overLimit {
            let name = "2020-01-0\(i)T00-00-00Z"
            seededNames.append(name)
            let snapDir = recoveryRoot.appendingPathComponent(name, isDirectory: true)
            try fm.createDirectory(at: snapDir, withIntermediateDirectories: true)
            try "x".write(to: snapDir.appendingPathComponent("store.sqlite"),
                          atomically: true, encoding: .utf8)
            Thread.sleep(forTimeInterval: 0.01)
        }

        let url = makeTempStoreURL()
        try "fake".write(to: url, atomically: true, encoding: .utf8)
        try StoreBootstrap.recoverStore(at: url, recoveryRoot: recoveryRoot)

        let afterContents = try fm.contentsOfDirectory(atPath: recoveryRoot.path)
        #expect(afterContents.count == StoreBootstrap.maxRecoveredStores)

        // The snapshot just created (the one entry that was not seeded) must survive, and the
        // oldest seeded snapshots are the ones trimmed. Its name is random, so it is found by
        // elimination rather than by name.
        let newSnapshots = afterContents.filter { !seededNames.contains($0) }
        #expect(newSnapshots.count == 1)
        let keptSeeded = Set(afterContents).intersection(seededNames)
        let expectedKept = Set(seededNames.suffix(StoreBootstrap.maxRecoveredStores - 1))
        #expect(keptSeeded == expectedKept)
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
