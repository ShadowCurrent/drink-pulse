import Foundation
import Testing
@testable import drinkpulse

/// A store existed, and its main file is gone. The app writes a state file only for a store that existed, so
/// this is neither a new installation nor a cut-off first launch.
extension StorePlacementTests {

    // MARK: - In the group

    /// What the state file in the group says. A journal is another case: the coordinator goes on with it.
    nonisolated enum GroupState: CaseIterable {
        case unreadable, schemaMarker, failureMarker, nothing

        @MainActor func write(to fixture: LaunchFixture) throws {
            let store = fixture.location.storeURL
            try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            switch self {
            case .unreadable: try fixture.write("garbage", to: StoreStateFile.url(forStore: store))
            case .schemaMarker: try fixture.save(StorePlacementTests.settledState, forStore: store)
            case .failureMarker:
                let failure = StoreOpenCoordinatorTests.failure(.migrationFailed, build: LaunchFixture.build)
                try fixture.save(StoreState(failure: failure), forStore: store)
            case .nothing: try fixture.save(StoreState(), forStore: store)
            }
        }
    }

    @Test(arguments: Old.allCases, GroupState.allCases)
    func stateFileWithoutAStore_isLost(old: Old, state: GroupState) async throws {
        for hasReceipt in [false, true] {
            for isFirstOpen in [true, false] {
                try await LaunchFixture.with { fixture in
                    try old.write(to: fixture)
                    try state.write(to: fixture)
                    if hasReceipt { try fixture.write("receipt", to: fixture.location.receiptURL) }
                    try await Self.expect(Self.lost, unchanged: fixture, isFirstOpen: isFirstOpen)
                }
            }
        }
    }

    /// Not one of the three known files has to be there: nobody knows what else the folder holds.
    @Test(arguments: Old.allCases, ["default.store-wal", "something"])
    func folderWithAnyFile_isLost(old: Old, name: String) async throws {
        for isFirstOpen in [true, false] {
            try await LaunchFixture.with { fixture in
                try old.write(to: fixture)
                try fixture.write("drinks", to: fixture.location.storeFolder.appending(path: name))
                try await Self.expect(Self.lost, unchanged: fixture, isFirstOpen: isFirstOpen)
            }
        }
    }

    @Test(arguments: [Old.none, .settled])
    func folderThatCannotBeListed_isLost(old: Old) async throws {
        struct Injected: Error {}
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            let folder = fixture.location.storeFolder
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            fixture.ops.listDirectory = { url in
                guard url.lastPathComponent != folder.lastPathComponent else { throw Injected() }
                return try StoreFileOps.live.listDirectory(url)
            }
            try await Self.expect(Self.lost, unchanged: fixture)
        }
    }

    // MARK: - At the old place

    @Test(arguments: Old.vanishedOnes, [true, false])
    func oldStateFileWithoutAStore_isLost(old: Old, hasFolder: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            if hasFolder {
                try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            }
            try await Self.expect(Self.lost, unchanged: fixture)
        }
    }
}
