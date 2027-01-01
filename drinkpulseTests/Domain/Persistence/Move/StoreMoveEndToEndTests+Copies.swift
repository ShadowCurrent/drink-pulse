import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// The backup, the evidence and the exported copy, with the store in the App Group and everything else in the
/// app container (ADR 0025, decision 2).
extension StoreMoveEndToEndTests {

    @Test func test_backupsAndRecoveredCopies_stayInTheAppContainer() throws {
        let appSupport = URL.applicationSupportDirectory.standardizedFileURL.path
        let group = try #require(StoreLocation.production()).storeFolder.deletingLastPathComponent().standardizedFileURL.path
        for root in [PreMigrationBackup.defaultRoot(), try #require(StoreBootstrap.defaultRecoveryRoot())] {
            #expect(root.deletingLastPathComponent().standardizedFileURL.path == appSupport)
            #expect(!root.standardizedFileURL.path.hasPrefix(group))
        }
    }

    /// A failed migration of the store in the group: the backup is made from there, the failed files go to
    /// the app container, and the next launch brings the backup back to the group.
    @Test func test_failedMigration_keepsItsCopiesInTheAppContainer_andRestoresIntoTheGroup() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.location.storeURL)
            let store = try E2EStore.bytes(of: fixture.location.storeURL, includeShm: false)
            let inTheGroup = ["Store", "store.lock"]

            _ = try await fixture.launch(plan: ThrowingDidMigratePlan.self)
            let backup = fixture.backupRoot.appending(path: try #require(fixture.names(in: fixture.backupRoot).first))
            let evidence = fixture.recoveryRoot.appending(path: try #require(fixture.names(in: fixture.recoveryRoot).first))
            #expect(try E2EStore.bytes(of: backup.appending(path: "default.store"), includeShm: false) == store)
            #expect(RecoveryManifest.read(in: evidence).kind == .evidence)
            #expect(fixture.exists(evidence.appending(path: "default.store")))
            #expect(!fixture.exists(fixture.location.storeURL))
            #expect(try fixture.names(in: fixture.group) == inTheGroup)

            _ = try await fixture.launch()
            #expect(try E2EStore.bytes(of: fixture.location.storeURL, includeShm: false) == store)
            #expect(try fixture.names(in: fixture.group) == inTheGroup)
            #expect(fixture.exists(evidence.appending(path: "default.store")))
        }
    }

    enum Copy: CaseIterable { case none, backup, evidence }

    /// The state file in the group cannot be read and the store is gone. Only the folders in the app
    /// container still say that there was one. `StorePlacement` blocks this earlier, so the coordinator is
    /// asked directly.
    @Test(arguments: Copy.allCases)
    func test_coordinator_findsTheCopiesOfAStoreInTheGroup(copy: Copy) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("damaged", to: StoreStateFile.url(forStore: fixture.location.storeURL))
            switch copy {
            case .none: break
            case .backup: try fixture.write("copy", to: fixture.backupRoot.appending(path: "SchemaV6/default.store"))
            case .evidence: try fixture.write("copy", to: fixture.recoveryRoot.appending(path: "one/default.store"))
            }
            let before = try fixture.snapshot()
            var opens = 0
            let gate = RollbackGate()
            var environment = fixture.pipeline(gate: gate, willOpen: { opens += 1 })
                .makeEnvironment(fixture.location.storeURL, true)
            environment.rollbackGate = gate

            let error: StartupError? = autoreleasepool {
                do {
                    _ = try StoreOpenCoordinator(env: environment).open()
                    return nil
                } catch {
                    return error as? StartupError
                }
            }
            #expect(fixture.waitUntilClosed())
            #expect(opens == (copy == .none ? 1 : 0))
            #expect((error == nil) == (copy == .none))
            if copy != .none { #expect(try fixture.snapshot() == before) }
        }
    }

    // MARK: - Save a Copy to Files

    enum Confirmation: CaseIterable { case confirmed, notCompared, noReceipt }

    /// The user gets the files of the store that could not be opened, and the healthy old one stays as it is.
    @Test(arguments: Confirmation.allCases)
    func test_damagedStoreInTheGroup_canBeExported(confirmation: Confirmation) async throws {
        try await LaunchFixture.with { fixture in
            _ = try await Self.openOnceAtTheOldPlace(fixture)
            _ = try await fixture.launch()
            switch confirmation {
            case .confirmed: #expect(fixture.receipt?.confirmedAt != nil)
            case .notCompared: try fixture.changeReceipt { ($0.comparison, $0.confirmedAt) = (nil, nil) }
            case .noReceipt: try FileManager.default.removeItem(at: fixture.location.receiptURL)
            }
            let store = fixture.location.storeURL
            try fixture.write("damaged main file", to: store)
            try fixture.write("damaged wal", to: StoreFileSet(storeURL: store).url(suffix: "-wal"))
            let old = try fixture.oldDataFiles()

            let launch = try await fixture.launch()
            let error = try #require(launch.error)
            #expect(error.variant == .corruptFile)
            #expect(error.storeURL == store)

            let damaged = try MoveFixture.files(in: fixture.location.storeFolder).filter { !$0.key.hasSuffix(".json") }
            let temp = fixture.root.appending(path: "tmp", directoryHint: .isDirectory)
            let items = StoreCopyExport.items(for: try #require(error.storeURL), tempRoot: temp)
            #expect(StoreCopyExport.prepare(items))
            let folder = try #require(items.first?.exportFolder)
            #expect(try MoveFixture.files(in: folder) == damaged)
            #expect(damaged["default.store"] == Data("damaged main file".utf8))
            #expect(damaged["default.store-wal"] == Data("damaged wal".utf8))
            #expect(try fixture.oldDataFiles() == old)
        }
    }
}
