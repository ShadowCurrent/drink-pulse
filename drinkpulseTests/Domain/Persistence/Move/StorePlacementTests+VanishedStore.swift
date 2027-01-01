import Foundation
import Testing
@testable import drinkpulse

/// The `Store` folder has a state file and no main file. The app writes a state file only for a store that
/// existed, so this is no cut-off first launch.
extension StorePlacementTests {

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
}
