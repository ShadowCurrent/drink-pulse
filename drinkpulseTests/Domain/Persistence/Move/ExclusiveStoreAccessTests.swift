import Foundation
import Testing
@testable import drinkpulse

/// `isHeld` has to mean "the lock is taken and the marker is gone". The launches are in
/// `StoreMoveEndToEndTests+Lock`.
@MainActor
struct ExclusiveStoreAccessTests {

    private static func begin(
        _ access: ExclusiveStoreAccess, _ fixture: LaunchFixture, isProtectedDataAvailable: Bool = true
    ) async -> ExclusiveStoreAccess.Failure? {
        do {
            try await access.begin(
                at: fixture.location, timeout: fixture.openLockTimeout,
                isProtectedDataAvailable: { isProtectedDataAvailable }
            )
            return nil
        } catch {
            return error
        }
    }

    @Test func begin_holdsTheLock_untilTheRelease() async throws {
        try await LaunchFixture.with { fixture in
            try StoreReadyMarker(schema: "SchemaV7").write(to: fixture.location.markerURL)
            let access = ExclusiveStoreAccess()
            #expect(await Self.begin(access, fixture) == nil)
            #expect(access.isHeld)
            #expect(fixture.marker == nil)
            #expect(!fixture.isLockFree())
            access.release()
            #expect(!access.isHeld)
            #expect(fixture.isLockFree())
        }
    }

    @Test func markerNotRemoved_holdsNothing() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeTheMarkerStay()
            let access = ExclusiveStoreAccess()
            #expect(await Self.begin(access, fixture) == .markerNotRemoved)
            #expect(!access.isHeld)
            #expect(fixture.isLockFree())
        }
    }

    @Test func deviceLocked_holdsNothing_andKeepsTheMarker() async throws {
        try await LaunchFixture.with { fixture in
            try StoreReadyMarker(schema: "SchemaV7").write(to: fixture.location.markerURL)
            let access = ExclusiveStoreAccess()
            #expect(await Self.begin(access, fixture, isProtectedDataAvailable: false) == .deviceLocked)
            #expect(!access.isHeld)
            #expect(fixture.isLockFree())
            #expect(fixture.marker != nil)
        }
    }

    /// The removal of a cut-off folder and the move after it. A second lock would wait for the first one.
    @Test func secondBegin_keepsTheHold_alsoWhenItFails() async throws {
        try await LaunchFixture.with { fixture in
            let access = ExclusiveStoreAccess()
            #expect(await Self.begin(access, fixture) == nil)
            #expect(await Self.begin(access, fixture) == nil)
            #expect(await Self.begin(access, fixture, isProtectedDataAvailable: false) == .deviceLocked)
            #expect(access.isHeld)
            #expect(!fixture.isLockFree())
            access.release()
            #expect(fixture.isLockFree())
        }
    }

    /// Also a wait that ended without the lock: that one is the longest.
    @Test(arguments: [true, false])
    func begin_remembersTheWait(isInUse: Bool) async throws {
        try await LaunchFixture.with { fixture in
            fixture.openLockTimeout = .milliseconds(120)
            let access = ExclusiveStoreAccess()
            defer { access.release() }
            let widget = isInUse
                ? try StoreLock.tryAcquire(.shared, at: fixture.location.lockURL, creating: true) : nil
            defer { widget?.release() }
            let failure = await Self.begin(access, fixture)
            // Nothing runs on the main actor between the end of `begin` and this line.
            let wait = try #require(ExclusiveStoreAccess.lastWait)
            #expect(failure == (isInUse ? .lock(.busy) : nil))
            #expect((wait >= .milliseconds(120)) == isInUse)
        }
    }
}
