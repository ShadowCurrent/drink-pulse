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

    /// The wait for the lock can take seconds. The user leaves and comes back meanwhile, and no later change of
    /// the phase would bring the next attempt.
    @Test func storeBusy_reopens_whenTheReturnWasDuringTheOpen() async {
        let script = ScriptedOpen([.storeBusy, nil])
        script.suspendNext = true
        let loader = makeLoader(script)
        loader.scenePhaseDidChange(.active)
        let launch = Task { await loader.loadIfNeeded() }
        await waitUntil { script.isHeld }
        loader.scenePhaseDidChange(.background)
        loader.scenePhaseDidChange(.inactive)
        loader.scenePhaseDidChange(.active)
        script.release()
        await launch.value
        await loader.inFlight?.value
        #expect(script.calls == 2)
        #expect(Self.isReady(loader.state))
        #expect(!loader.screenState.isRetrying)
    }

    /// Every launch goes through "inactive", and a glance at Control Center is no return either.
    @Test func storeBusy_doesNotReopen_withoutTheBackground() async {
        let script = ScriptedOpen([.storeBusy])
        script.suspendNext = true
        let loader = makeLoader(script)
        loader.scenePhaseDidChange(.inactive)
        let launch = Task { await loader.loadIfNeeded() }
        await waitUntil { script.isHeld }
        loader.scenePhaseDidChange(.active)
        loader.scenePhaseDidChange(.inactive)
        loader.scenePhaseDidChange(.active)
        script.release()
        await launch.value
        await loader.inFlight?.value
        #expect(script.calls == 1)
    }

    /// One return gives one attempt. Another error gives none.
    @Test(arguments: [(StoreDiagnosis.storeBusy, 2), (.unknown, 1)])
    func returnDuringTheOpen_isUsedOnce(diagnosis: StoreDiagnosis, calls: Int) async {
        let script = ScriptedOpen([diagnosis])
        script.suspendNext = true
        let loader = makeLoader(script)
        loader.scenePhaseDidChange(.active)
        let launch = Task { await loader.loadIfNeeded() }
        await waitUntil { script.isHeld }
        loader.scenePhaseDidChange(.background)
        loader.scenePhaseDidChange(.active)
        script.release()
        await launch.value
        await loader.inFlight?.value
        for _ in 0..<50 { await Task.yield() }
        #expect(script.calls == calls)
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
