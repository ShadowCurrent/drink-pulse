import Foundation
import Testing
@testable import drinkpulse

/// What can go wrong on the way to a decision: a locked iPhone, a widget that reads, and file operations
/// that fail. A move that cannot be done means the old store, never a blocking screen.
extension StorePlacementTests {

    private struct Injected: Error {}

    private static func diagnostics(_ result: Result<StorePlacement, StartupError>) -> StartupDiagnostics? {
        if case .failure(let error) = result { return error.diagnostics }
        return nil
    }

    private static func diagnosis(_ result: Result<StorePlacement, StartupError>) -> StoreDiagnosis? {
        diagnostics(result)?.diagnosis
    }

    private static func expect(
        _ expected: StoreDiagnosis, step: StartupDiagnostics.BlockedStep? = nil, unchanged fixture: LaunchFixture,
        sourceLocation: SourceLocation = #_sourceLocation
    ) async throws {
        let before = try fixture.snapshot()
        let expectedDiagnostics = StartupDiagnostics(diagnosis: expected, blockedStep: step)
        #expect(await diagnostics(fixture.resolve()) == expectedDiagnostics, sourceLocation: sourceLocation)
        #expect(try fixture.snapshot() == before, sourceLocation: sourceLocation)
    }

    private static func makeFolder(_ fixture: LaunchFixture) throws {
        try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
    }

    // MARK: - Protected data

    @Test(arguments: [Old.none, .settled, .rollingBack], [true, false])
    func protectedDataUnavailable_decidesNothing(old: Old, hasAppGroup: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            fixture.protectedData = FakeProtectedData(available: false)
            let before = try fixture.snapshot()
            #expect(await Self.diagnosis(fixture.resolve(hasAppGroup: hasAppGroup)) == .locked)
            #expect(try fixture.snapshot() == before)
            #expect(fixture.protectedData.readCount == 1)
            #expect(!fixture.exists(fixture.location.lockURL))
        }
    }

    /// The iPhone is locked while the app waits for the lock. The files may be unreadable from then on.
    @Test(arguments: [true, false])
    func protectedDataLostDuringTheWait_changesNothing(hasFolder: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            if hasFolder { try Self.makeFolder(fixture) }
            fixture.protectedData = FakeProtectedData(readings: [true, false])
            try await Self.expect(.locked, unchanged: fixture)
        }
    }

    /// An answer that was read while the iPhone was being locked counts for nothing.
    @Test func protectedDataLostDuringTheDecision_isLocked_andNotTheAnswer() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("garbage", to: StoreStateFile.url(forStore: fixture.location.storeURL))
            fixture.protectedData = FakeProtectedData(readings: [true, false])
            try await Self.expect(.locked, unchanged: fixture)
        }
    }

    // MARK: - The lock

    @Test(arguments: [true, false])
    func lockBusy_opensTheOldStore(hasFolder: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            if hasFolder { try Self.makeFolder(fixture) }
            try StoreReadyMarker(schema: "SchemaV7").write(to: fixture.location.markerURL)
            try await fixture.whileAWidgetReads {
                try await Self.expect(Self.atTheOldPlace, unchanged: fixture)
            }
        }
    }

    @Test(arguments: [true, false])
    func lockFails_opensTheOldStore(hasFolder: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            if hasFolder { try Self.makeFolder(fixture) }
            try fixture.makeTheLockFail()
            try await Self.expect(Self.atTheOldPlace, unchanged: fixture)
        }
    }

    @Test func lockBusy_withOnlyAnEmptyFolder_isStoreBusy() async throws {
        try await LaunchFixture.with { fixture in
            try Self.makeFolder(fixture)
            try await fixture.whileAWidgetReads { try await Self.expect(.storeBusy, unchanged: fixture) }
        }
    }

    /// Without an old store the app has nothing else to open, so it waits as long as for a migration.
    @Test func lockBusy_withOnlyAnEmptyFolder_waitsAsLongAsTheOpen() async throws {
        try await LaunchFixture.with { fixture in
            try Self.makeFolder(fixture)
            fixture.moveLockTimeout = .milliseconds(1)
            fixture.openLockTimeout = .seconds(30)
            let widget = try StoreLock.tryAcquire(.shared, at: fixture.location.lockURL, creating: true)
            let reading = Task {
                try await Task.sleep(for: .milliseconds(200))
                widget.release()
            }
            #expect(await fixture.resolve() == .success(Self.inGroup(fixture)))
            try await reading.value
            #expect(!fixture.exists(fixture.location.storeFolder))
        }
    }

    @Test(arguments: [true, false])
    func lockBusy_withAnOldStore_waitsOnlyAsLongAsTheMove(hasFolder: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            if hasFolder { try Self.makeFolder(fixture) }
            fixture.moveLockTimeout = .milliseconds(1)
            fixture.openLockTimeout = .seconds(30)
            try await fixture.whileAWidgetReads {
                let duration = try await ContinuousClock().measure {
                    try await Self.expect(Self.atTheOldPlace, unchanged: fixture)
                }
                #expect(duration < .seconds(15))
            }
        }
    }

    @Test func lockFails_withOnlyAnEmptyFolder_isUnknown() async throws {
        try await LaunchFixture.with { fixture in
            try Self.makeFolder(fixture)
            try fixture.makeTheLockFail()
            try await Self.expect(.unknown, step: .lockFailed, unchanged: fixture)
        }
    }

    // MARK: - The marker

    /// A move that cannot be done never blocks (ADR 0025, decision 6).
    @Test(arguments: [(Old.settled, false), (.settled, true), (.failed, true), (.rollingBackWithoutMain, true)])
    func markerNotRemoved_opensTheOldStore_andChangesNothing(old: Old, hasFolder: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            if hasFolder { try Self.makeFolder(fixture) }
            try fixture.makeTheMarkerStay()
            try await Self.expect(Self.atTheOldPlace, unchanged: fixture)
        }
    }

    @Test func markerNotRemoved_withOnlyAnEmptyFolder_isUnknown() async throws {
        try await LaunchFixture.with { fixture in
            try Self.makeFolder(fixture)
            try fixture.makeTheMarkerStay()
            try await Self.expect(.unknown, step: .markerNotRemoved, unchanged: fixture)
        }
    }

    @Test func marker_isRemovedBeforeTheFirstCopy() async throws {
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            try StoreReadyMarker(schema: "SchemaV7").write(to: fixture.location.markerURL)
            let marker = fixture.location.markerURL
            fixture.ops.makeDirectory = { url in
                #expect(!FileManager.default.fileExists(atPath: marker.path))
                try StoreFileOps.live.makeDirectory(url)
            }
            #expect(await fixture.resolve() == .success(Self.inGroup(fixture)))
        }
    }

    // MARK: - The empty folder stays

    @Test func folderNotRemoved_opensTheOldStore() async throws {
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            try Self.makeFolder(fixture)
            fixture.ops.remove = { _ in throw Injected() }
            try await Self.expect(Self.atTheOldPlace, unchanged: fixture)
        }
    }

    @Test func folderNotRemoved_withoutAnOldStore_isUnknown() async throws {
        try await LaunchFixture.with { fixture in
            try Self.makeFolder(fixture)
            fixture.ops.remove = { _ in throw Injected() }
            try await Self.expect(.unknown, step: .emptyFolderNotRemoved, unchanged: fixture)
        }
    }

    // MARK: - The move

    @Test func moveFails_opensTheOldStore() async throws {
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            fixture.ops.copy = { _, _ in throw Injected() }
            try await Self.expect(Self.atTheOldPlace, unchanged: fixture)
        }
    }

    @Test func noSpace_opensTheOldStore() async throws {
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            fixture.capacity = MutableCapacity(1_000)
            try await Self.expect(Self.atTheOldPlace, unchanged: fixture)
        }
    }

    /// The space of an interrupted move counts as free.
    @Test func leftovers_areRemovedBeforeTheSpaceIsMeasured() async throws {
        struct Capacity: StorageCapacityProviding {
            let leftover: URL
            func availableForImportantUsage(at url: URL) -> Int64? {
                FileManager.default.fileExists(atPath: leftover.path) ? 1_000 : 100_000_000_000
            }
        }
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            try fixture.write("half", to: fixture.incoming.appending(path: "default.store"))
            fixture.capacity = Capacity(leftover: fixture.incoming)
            #expect(await fixture.resolve() == .success(Self.inGroup(fixture)))
            #expect(!fixture.exists(fixture.incoming))
        }
    }

    /// The files decide, not the error of the move.
    @Test func moveFails_butTheGroupHasAStore_opensTheGroup() async throws {
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            let folder = fixture.location.storeFolder
            let store = fixture.location.storeURL
            fixture.ops.copy = { _, _ in
                try StoreFileOps.live.makeDirectory(folder)
                try Data("main".utf8).write(to: store)
                throw Injected()
            }
            #expect(await fixture.resolve() == .success(Self.inGroup(fixture)))
        }
    }

    /// The old store vanishes during the copy, so the incoming folder is the last copy. Neither place may
    /// get an empty store now.
    @Test func moveFails_becauseTheOldStoreVanished_isLost() async throws {
        try await LaunchFixture.with { fixture in
            try Old.settled.write(to: fixture)
            let old = fixture.location.oldStoreURL
            fixture.ops.copy = { source, copy in
                try StoreFileOps.live.copy(source, copy)
                if copy.lastPathComponent.hasSuffix(".state.json") { try StoreFileOps.live.remove(old) }
            }
            #expect(await fixture.resolve() == .success(.lost))
            let name = try #require(try fixture.names(in: fixture.group).first { $0.hasPrefix("Store.incoming-") })
            #expect(fixture.exists(fixture.group.appending(path: name).appending(path: "default.store")))
        }
    }

    /// Nobody can tell whether the group holds the last copy.
    @Test func groupCannotBeListed_withoutAStore_isLost() async throws {
        try await LaunchFixture.with { fixture in
            fixture.ops.listDirectory = { _ in throw Injected() }
            try await Self.expect(Self.lost, unchanged: fixture)
        }
    }
}
