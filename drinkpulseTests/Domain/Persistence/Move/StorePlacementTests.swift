import Foundation
import Testing
@testable import drinkpulse

/// "How a launch decides" in plan 0059, row by row. The files hold only words here, because nothing is
/// opened; real stores are in `StoreMoveEndToEndTests`. Errors on the way: `StorePlacementTests+Failures`.
@MainActor
struct StorePlacementTests {

    /// What can be at the old place.
    nonisolated enum Old: CaseIterable {
        case none, neverStated, settled
        case opening, rollingBack, failed, unreadable
        /// The same four with the main file away, as in the middle of a rollback.
        case openingWithoutMain, rollingBackWithoutMain, failedWithoutMain, unreadableWithoutMain

        static let settledOnes: [Old] = [.neverStated, .settled]
        static let unsettledOnes: [Old] = allCases.filter { $0 != .none && !settledOnes.contains($0) }

        private var hasMain: Bool {
            switch self {
            case .none, .openingWithoutMain, .rollingBackWithoutMain, .failedWithoutMain, .unreadableWithoutMain: false
            default: true
            }
        }

        @MainActor func write(to fixture: LaunchFixture) throws {
            let url = fixture.location.oldStoreURL
            if hasMain {
                try fixture.write("old main", to: url)
                try fixture.write("old wal", to: StoreFileSet(storeURL: url).url(suffix: "-wal"))
            }
            switch self {
            case .none, .neverStated: break
            case .settled: try fixture.save(StorePlacementTests.settledState, forStore: url)
            case .opening, .openingWithoutMain:
                try fixture.save(StoreState(journal: StorePlacementTests.journal(.opening)), forStore: url)
            case .rollingBack, .rollingBackWithoutMain:
                try fixture.save(StoreState(journal: StorePlacementTests.rollingBack), forStore: url)
            case .failed, .failedWithoutMain:
                try fixture.save(
                    StoreState(failure: StoreOpenCoordinatorTests.failure(.migrationFailed, build: LaunchFixture.build)),
                    forStore: url
                )
            case .unreadable, .unreadableWithoutMain:
                try fixture.write("garbage", to: StoreStateFile.url(forStore: url))
            }
        }
    }

    static let settledState = StoreState(schemaMarker: SchemaMarker(appSchema: "SchemaV7", fileDigest: "made-up"))
    static let rollingBack = journal(.rollingBack(evidenceFolderName: "E"))

    static func journal(_ phase: JournalPhase) -> MigrationJournal {
        MigrationJournal(
            phase: phase, fromSchema: "SchemaV6", fromDigest: nil, build: LaunchFixture.build, backupFolderName: "SchemaV6"
        )
    }

    /// The decision, and that it changed no file.
    static func expect(
        _ expected: (LaunchFixture) -> StorePlacement, unchanged fixture: LaunchFixture,
        hasAppGroup: Bool = true, isFirstOpen: Bool = true, sourceLocation: SourceLocation = #_sourceLocation
    ) async throws {
        let before = try fixture.snapshot()
        let result = await fixture.resolve(hasAppGroup: hasAppGroup, isFirstOpen: isFirstOpen)
        #expect(result == .success(expected(fixture)), sourceLocation: sourceLocation)
        #expect(try fixture.snapshot() == before, sourceLocation: sourceLocation)
    }

    static func inGroup(_ fixture: LaunchFixture) -> StorePlacement { .group(fixture.location.storeURL) }
    static func atTheOldPlace(_ fixture: LaunchFixture) -> StorePlacement { .old(fixture.location.oldStoreURL) }
    static func lost(_ fixture: LaunchFixture) -> StorePlacement { .lost }

    // MARK: - Row 1: the store is in the group

    @Test(arguments: Old.allCases, [true, false])
    func storeInTheGroup_isTheOne(old: Old, hasReceipt: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            try fixture.write("new main", to: fixture.location.storeURL)
            if hasReceipt { try fixture.write("receipt", to: fixture.location.receiptURL) }
            try await Self.expect(Self.inGroup, unchanged: fixture)
        }
    }

    /// Only the app knows these folders, so a widget that reads does not matter.
    @Test func storeInTheGroup_removesLeftoversOfAMove_alsoWhileAWidgetReads() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("new main", to: fixture.location.storeURL)
            let before = try fixture.snapshot()
            try fixture.write("half", to: fixture.incoming.appending(path: "default.store"))
            try await fixture.whileAWidgetReads {
                #expect(await fixture.resolve() == .success(Self.inGroup(fixture)))
            }
            #expect(try fixture.snapshot() == before)
        }
    }

    // MARK: - Row 2: the folder without its main file, with a receipt

    @Test(arguments: Old.allCases)
    func folderWithoutAStore_withAReceipt_isLost(old: Old) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            try fixture.save(Self.settledState, forStoreIn: fixture.location.storeFolder)
            try fixture.write("receipt", to: fixture.location.receiptURL)
            try await Self.expect(Self.lost, unchanged: fixture)
        }
    }

    @Test(arguments: [Old.none, .settled], [true, false])
    func rollbackPendingInTheGroup_staysThere(old: Old, hasReceipt: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            try fixture.save(StoreState(journal: Self.rollingBack), forStore: fixture.location.storeURL)
            try fixture.write("half", to: fixture.incoming.appending(path: "default.store"))
            if hasReceipt { try fixture.write("receipt", to: fixture.location.receiptURL) }
            try await Self.expect(Self.inGroup, unchanged: fixture)
        }
    }

    @Test(arguments: [Old.none, .settled], [true, false])
    func unreadableStateInTheGroup_withoutAStore_isLost(old: Old, hasReceipt: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            try fixture.write("garbage", to: StoreStateFile.url(forStore: fixture.location.storeURL))
            if hasReceipt { try fixture.write("receipt", to: fixture.location.receiptURL) }
            try await Self.expect(Self.lost, unchanged: fixture)
        }
    }

    // MARK: - Row 3: the folder without its main file, no receipt

    @Test func cutOffFirstLaunch_removesTheFolder_andStartsAsNew() async throws {
        try await LaunchFixture.with { fixture in
            try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            #expect(await fixture.resolve() == .success(Self.inGroup(fixture)))
            #expect(try fixture.names(in: fixture.group) == ["store.lock"])
        }
    }

    @Test(arguments: Old.settledOnes)
    func cutOffFirstLaunch_movesAnOldStore(old: Old) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            #expect(await fixture.resolve() == .success(Self.inGroup(fixture)))
            #expect(try String(contentsOf: fixture.location.storeURL, encoding: .utf8) == "old main")
        }
    }

    @Test(arguments: Old.unsettledOnes)
    func cutOffFirstLaunch_withAnUnsettledOldStore_opensTheOldOne(old: Old) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            let before = try fixture.snapshot()
            try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            #expect(await fixture.resolve() == .success(Self.atTheOldPlace(fixture)))
            #expect(try fixture.snapshot() == before)
        }
    }

    // MARK: - Row 4: a settled old store

    @Test(arguments: Old.settledOnes)
    func settledOldStore_moves_andStaysAsItWas(old: Old) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            try StoreReadyMarker(schema: "stale").write(to: fixture.location.markerURL)
            let before = try MoveFixture.files(in: fixture.app)
            #expect(await fixture.resolve() == .success(Self.inGroup(fixture)))
            #expect(try MoveFixture.files(in: fixture.location.storeFolder) == before)
            #expect(try MoveFixture.files(in: fixture.app) == before)
            #expect(try fixture.names(in: fixture.group) == ["Store", "store.lock"], "the marker is gone")
        }
    }

    // MARK: - Row 5: an unsettled old store

    @Test(arguments: Old.unsettledOnes)
    func unsettledOldStore_isOpenedWhereItIs(old: Old) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            try await Self.expect(Self.atTheOldPlace, unchanged: fixture)
        }
    }

    // MARK: - Row 6: no store

    @Test func noStore_isANewInstallationInTheGroup() async throws {
        try await LaunchFixture.with { try await Self.expect(Self.inGroup, unchanged: $0) }
    }

    /// The state file says nothing that is still to be done, and without a store it is only a remainder.
    @Test func settledStateWithoutAStore_isANewInstallation() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.save(Self.settledState, forStore: fixture.location.oldStoreURL)
            try await Self.expect(Self.inGroup, unchanged: fixture)
        }
    }

    /// A new store would let the next cleanup delete the last copy.
    @Test(arguments: [Old.none, .openingWithoutMain, .failedWithoutMain, .unreadableWithoutMain], [
        (hasFolder: false, isFirstOpen: true), (hasFolder: true, isFirstOpen: true), (hasFolder: false, isFirstOpen: false)
    ])
    func interruptedMoveWithTheLastCopy_isLost(
        old: Old, launch: (hasFolder: Bool, isFirstOpen: Bool)
    ) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            try fixture.write("last copy", to: fixture.incoming.appending(path: "default.store"))
            if launch.hasFolder {
                try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            }
            try await Self.expect(Self.lost, unchanged: fixture, isFirstOpen: launch.isFirstOpen)
        }
    }

    /// Here the backup is the last copy, and the coordinator puts it back.
    @Test(arguments: [true, false])
    func interruptedMove_besideAPendingRollback_opensTheOldStore(hasFolder: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try Old.rollingBackWithoutMain.write(to: fixture)
            try fixture.write("older copy", to: fixture.incoming.appending(path: "default.store"))
            let before = try fixture.snapshot()
            if hasFolder {
                try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            }
            #expect(await fixture.resolve() == .success(Self.atTheOldPlace(fixture)))
            #expect(try fixture.snapshot() == before)
        }
    }

    @Test func interruptedMoveWithoutAMainFile_isNoCopy() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("half", to: fixture.incoming.appending(path: "default.store-wal"))
            try await Self.expect(Self.inGroup, unchanged: fixture)
        }
    }

    // MARK: - Row 7: a receipt, and no folder

    @Test(arguments: Old.allCases, [true, false])
    func receiptWithoutAFolder_isLost(old: Old, isFirstOpen: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            try fixture.write("not even JSON", to: fixture.location.receiptURL)
            try await Self.expect(Self.lost, unchanged: fixture, isFirstOpen: isFirstOpen)
        }
    }

    // MARK: - No App Group

    @Test(arguments: Old.allCases, [true, false])
    func noAppGroup_worksAtTheOldPlace_unlessThereIsAReceipt(old: Old, hasReceipt: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            if hasReceipt { try fixture.write("receipt", to: fixture.location.receiptURL) }
            try await Self.expect(hasReceipt ? Self.lost : Self.atTheOldPlace, unchanged: fixture, hasAppGroup: false)
        }
    }

    // MARK: - A second open in the same process

    /// A container of the first open could still have the files open.
    @Test(arguments: Old.allCases, [true, false])
    func secondOpen_movesAndRemovesNothing(old: Old, hasFolder: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            if hasFolder {
                try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            }
            try await Self.expect(old == .none ? Self.inGroup : Self.atTheOldPlace, unchanged: fixture, isFirstOpen: false)
        }
    }

    @Test func secondOpen_withAStoreInTheGroup_keepsLeftovers() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("new main", to: fixture.location.storeURL)
            try fixture.write("half", to: fixture.incoming.appending(path: "default.store"))
            try await Self.expect(Self.inGroup, unchanged: fixture, isFirstOpen: false)
        }
    }
}

private extension LaunchFixture {
    func save(_ state: StoreState, forStoreIn folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try save(state, forStore: folder.appending(path: "default.store"))
    }
}
