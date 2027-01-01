import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// What Delete Data removes of the move, over real files. The delete itself is in
/// `DeleteAllDataTests+OldStore`.
@MainActor
struct OldStoreRemovalTests {
    struct Injected: Error {}

    nonisolated static let oldNames = ["default.store", "default.store-wal", "default.store-shm", "default.store.state.json"]

    /// How far the move has come when the user deletes the data.
    enum Progress: CaseIterable {
        case confirmed
        /// The two stores had different numbers, so the app itself would never remove the old one.
        case different
        /// Not the store that moved: the next launch would make a recovered copy of it.
        case changed
        /// A launch ended while it made that copy.
        case copyStarted
        case noReceipt

        @MainActor func prepare(_ fixture: LaunchFixture) throws {
            try fixture.makeMovedStore()
            guard self != .noReceipt else { return }
            fixture.followUp()
            switch self {
            case .confirmed, .noReceipt: break
            case .different: try fixture.changeReceipt { ($0.comparison, $0.confirmedAt) = (.different, nil) }
            case .changed: try StoreMoveFollowUpTests.append("x", to: fixture.app.appending(path: "default.store-wal"))
            case .copyStarted: try fixture.changeReceipt { $0.copyFolderName = "started" }
            }
        }
    }

    /// A move that stopped, and the files in the group that no delete may remove.
    private static func addTheRest(_ fixture: LaunchFixture) throws {
        try fixture.write("half", to: fixture.incoming.appending(path: "default.store"))
        try fixture.write("half", to: fixture.group.appending(path: "Store.incoming-empty0/default.store-wal"))
        try StoreReadyMarker(schema: "SchemaV7").write(to: fixture.location.markerURL)
        try fixture.write("", to: fixture.location.lockURL)
    }

    private static func groupFiles(_ fixture: LaunchFixture) throws -> [String: Data] {
        try fixture.snapshot().filter { $0.key.hasPrefix("Group/") && !$0.key.contains(".incoming-") }
    }

    // MARK: - The live store in the group

    @Test(arguments: Progress.allCases)
    func test_liveInTheGroup_removesTheOldStoreAndTheLeftovers(progress: Progress) async throws {
        try await LaunchFixture.with { fixture in
            try progress.prepare(fixture)
            try Self.addTheRest(fixture)
            #expect(try fixture.oldFiles().count == 4)
            let group = try Self.groupFiles(fixture)

            #expect(fixture.removal(live: fixture.location.storeURL).run())

            #expect(try fixture.oldFiles().isEmpty)
            #expect(try fixture.names(in: fixture.group) == ["Store", "store-ready.json", "store.lock"])
            #expect(try Self.groupFiles(fixture) == group, "the store, its folder and the marker stay")
            let receipt = try #require(fixture.receipt)
            #expect(receipt.origin == .moved)
            #expect(receipt.oldStoreRemovedAt == LaunchFixture.movedAt)
            #expect(receipt.removalStartedAt == nil && receipt.copyFolderName == nil)
        }
    }

    /// Nobody looks for the old store any more, and nobody takes it for changed.
    @Test(arguments: Progress.allCases)
    func test_liveInTheGroup_leavesNothingToDoForLaterLaunches(progress: Progress) async throws {
        try await LaunchFixture.with { fixture in
            try progress.prepare(fixture)
            #expect(fixture.removal(live: fixture.location.storeURL).run())
            fixture.setTime(LaunchFixture.threeDays)
            fixture.followUp()
            let after = try fixture.snapshot()
            fixture.followUp()
            #expect(try fixture.snapshot() == after)
            #expect(!fixture.exists(fixture.recoveryRoot))
            #expect(try fixture.oldFiles().isEmpty)
        }
    }

    @Test func test_secondRun_changesNothing() async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            #expect(fixture.removal(live: fixture.location.storeURL).run())
            let after = try fixture.snapshot()
            fixture.setTime(1)
            #expect(fixture.removal(live: fixture.location.storeURL).run())
            #expect(try fixture.snapshot() == after)
        }
    }

    /// First the intent, so that a kill does not turn the rest into a recovered copy. The main file goes
    /// first, because it is what an app can open.
    @Test func test_removal_isInTheRightOrder() async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            let recorder = MoveRecorder()
            fixture.write = recorder.write
            fixture.flush = recorder.sync
            #expect(fixture.removal(live: fixture.location.storeURL, ops: recorder.ops).run())
            #expect(recorder.operations.filter { $0.kind != .list }.map(\.description) == [
                "write store-move.json", "sync store-move.json", "sync App",
                "remove default.store", "remove default.store-wal", "remove default.store-shm",
                "remove default.store.state.json",
                "sync App", "write store-move.json", "sync store-move.json", "sync App"
            ])
        }
    }

    /// A receipt without its store would block the app, so the store reaches the disk first.
    @Test func test_removal_withoutAReceipt_writesOneAfterTheStoreIsOnDisk() async throws {
        try await LaunchFixture.with { fixture in
            try Progress.noReceipt.prepare(fixture)
            let recorder = MoveRecorder()
            fixture.write = recorder.write
            fixture.flush = recorder.sync
            #expect(fixture.removal(live: fixture.location.storeURL, ops: recorder.ops).run())
            #expect(recorder.operations.filter { $0.kind != .list }.map(\.description).prefix(5) == [
                "sync Group", "write store-move.json", "sync store-move.json", "sync App", "remove default.store"
            ])
        }
    }

    /// The process can end at any point. The next launch finishes the removal, and the deleted drinks do not
    /// come back as a recovered copy.
    @Test(arguments: Progress.allCases)
    func test_kill_neverLeadsToARecoveredCopy(progress: Progress) async throws {
        let complete = MoveRecorder()
        try await LaunchFixture.with { fixture in
            try progress.prepare(fixture)
            fixture.write = complete.write
            fixture.flush = complete.sync
            #expect(fixture.removal(live: fixture.location.storeURL, ops: complete.ops).run())
        }
        // Before the intent is written nothing has happened, and the launch does what it would have done.
        let first = try #require(complete.operations.firstIndex { $0.kind == .write })
        let stops = complete.possibleStops.filter { $0.index > first || ($0.index == first && $0.moment == .after) }
        #expect(stops.count > 10)
        for stop in stops {
            try await LaunchFixture.with { fixture in
                try progress.prepare(fixture)
                let recorder = MoveRecorder(stop: stop)
                fixture.write = recorder.write
                fixture.flush = recorder.sync
                _ = fixture.removal(live: fixture.location.storeURL, ops: recorder.ops).run()
                #expect(recorder.isStopped)

                fixture.write = { try $0.write(to: $1, options: .atomic) }
                fixture.flush = { _ in }
                fixture.followUp()
                #expect(!fixture.exists(fixture.recoveryRoot), "\(stop)")
                #expect(try fixture.oldFiles().isEmpty, "\(stop)")
                #expect(fixture.removal(live: fixture.location.storeURL).run(), "\(stop)")
                #expect(fixture.receipt?.oldStoreRemovedAt != nil, "\(stop)")
            }
        }
    }

    // MARK: - The live store somewhere else

    /// The worst case: these are the files that the app has open.
    @Test(arguments: [true, false])
    func test_liveAtTheOldPlace_removesOnlyTheLeftovers(hasStoreInTheGroup: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            if !hasStoreInTheGroup { try FileManager.default.removeItem(at: fixture.location.storeFolder) }
            try Self.addTheRest(fixture)
            let before = try fixture.snapshot().filter { !$0.key.contains(".incoming-") }
            #expect(try fixture.oldFiles().count == 4)

            let isComplete = fixture.removal(live: fixture.location.oldStoreURL).run()
            #expect(isComplete != hasStoreInTheGroup, "a store in the group that is not open is a copy too")
            #expect(try fixture.snapshot() == before, "the state file and the receipt stay too")
        }
    }

    /// In doubt nothing is removed, and a copy that stays is not called "deleted".
    @Test(arguments: [nil, "/dev/null", "/somewhere/Store/default.store"])
    func test_liveStoreUnknown_keepsTheOldStore_andSaysSo(path: String?) async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            let before = try fixture.snapshot()
            #expect(!fixture.removal(live: path.map { URL(filePath: $0) }).run())
            #expect(try fixture.snapshot() == before)
        }
    }

    enum Spelling: CaseIterable {
        case dots, percentEncoded, directoryHint, otherPrivate

        func url(_ store: URL) throws -> URL {
            switch self {
            case .dots:
                let folder = store.deletingLastPathComponent()
                return URL(filePath: folder.path + "/./../\(folder.lastPathComponent)/default.store")
            case .percentEncoded:
                // Every letter of the name, which no API does by itself.
                let name = store.lastPathComponent.utf8.map { "%" + String($0, radix: 16) }.joined()
                return try #require(URL(string: store.deletingLastPathComponent().absoluteString + name))
            case .directoryHint:
                return URL(filePath: store.path, directoryHint: .isDirectory)
            case .otherPrivate:
                let path = store.path
                return URL(filePath: path.hasPrefix("/private/") ? String(path.dropFirst(8)) : "/private" + path)
            }
        }
    }

    /// The same place, written in another way. In `/var/tmp`, because only there the path has a form with
    /// `/private`, as on an iPhone.
    @Test(arguments: Spelling.allCases, ["/var/tmp", "/private/var/tmp"])
    func test_liveInTheGroup_isFound_whenTheURLLooksDifferent(spelling: Spelling, parent: String) async throws {
        try await LaunchFixture.with(in: URL(filePath: parent, directoryHint: .isDirectory)) { fixture in
            try Progress.confirmed.prepare(fixture)
            let live = try spelling.url(fixture.location.storeURL)
            #expect(live != fixture.location.storeURL)
            #expect(fixture.removal(live: live).run())
            #expect(try fixture.oldFiles().isEmpty)
        }
    }

    @Test func test_noAppGroup_isNoFailure() async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            let before = try fixture.snapshot()
            #expect(fixture.removal(live: fixture.location.oldStoreURL, hasAppGroup: false).run())
            #expect(try fixture.snapshot() == before)
        }
    }

    // MARK: - Production

    /// Only the values: this test never runs a removal in the containers of the app.
    @Test func test_production_usesTheOpenStoreAndTheAppContainers() throws {
        let url = URL(filePath: "/dev/null")
        let container = try ModelContainer(
            for: MigrationFixtures.liveSchema(), configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let removal = OldStoreRemoval.production(container: container)
        #expect(removal.liveStoreURL == url)
        #expect(removal.location?.storeURL == StoreLocation.production()?.storeURL)
        #expect(removal.location?.oldStoreURL == StoreLocation.production()?.oldStoreURL)
        #expect(abs(removal.now().timeIntervalSinceNow) < 60)
    }

    @Test func test_onlyStoreURL_isNil_withTwoStores() throws {
        let drinks = Schema([ConsumptionEvent.self, DrinkTemplate.self]), profiles = Schema([UserProfile.self])
        let container = try ModelContainer(
            for: MigrationFixtures.liveSchema(), configurations: [
                ModelConfiguration("drinks", schema: drinks, isStoredInMemoryOnly: true),
                ModelConfiguration("profiles", schema: profiles, isStoredInMemoryOnly: true),
            ]
        )
        #expect(container.onlyStoreURL == nil)
    }
}
