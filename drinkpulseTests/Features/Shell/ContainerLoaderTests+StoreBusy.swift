import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import drinkpulse

/// The store is in use by a widget (ADR 0025), and an open that waits for it.
extension ContainerLoaderTests {

    @Test func storeBusy_reopensOnReturnToActive() async {
        let script = ScriptedOpen([.storeBusy, nil])
        let loader = makeLoader(script)
        loader.scenePhaseDidChange(.active)
        await loader.loadIfNeeded()
        #expect(Self.failure(loader.state)?.variant == .storeBusy)
        loader.scenePhaseDidChange(.background)
        await loader.inFlight?.value
        #expect(script.calls == 1)

        loader.scenePhaseDidChange(.active)
        await loader.inFlight?.value
        #expect(script.calls == 2)
        #expect(Self.isReady(loader.state))
    }

    @Test func storeBusy_manualRetryReopens() async {
        let script = ScriptedOpen([.storeBusy, nil])
        let loader = makeLoader(script)
        await loader.loadIfNeeded()
        loader.handle(.retry)
        await loader.inFlight?.value
        #expect(script.calls == 2)
        #expect(Self.isReady(loader.state))
    }

    /// SwiftUI can cancel the `.task` of the first load. A wait for the lock would then end as "in use" and
    /// the screen would stay, although nobody holds the lock.
    @Test func cancelledLaunch_doesNotCancelTheOpen() async {
        var wasCancelled: Bool?
        let script = ScriptedOpen([nil])
        script.suspendNext = true
        let loader = ContainerLoader(
            open: {
                let container = try await script.open()
                wasCancelled = Task.isCancelled
                return container
            },
            protectedData: protectedData, links: Self.links, app: AppInfo(version: "1", build: "1", osVersion: "27.2.0"),
            pasteboard: pasteboard, announce: { _ in }
        )
        let launch = Task { await loader.loadIfNeeded() }
        await waitUntil { script.isHeld }
        launch.cancel()
        script.release()
        await launch.value
        await waitUntil { Self.isReady(loader.state) }
        #expect(wasCancelled == false)
        #expect(Self.isReady(loader.state))
    }
}
