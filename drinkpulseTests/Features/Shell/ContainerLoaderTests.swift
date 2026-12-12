import Testing
import Foundation
import SwiftData
import SwiftUI
@testable import drinkpulse

/// Scripted store open: each call takes the next result (the last one repeats) and can be held
/// in flight until `release()`.
@MainActor
final class ScriptedOpen {
    private var results: [StoreDiagnosis?]
    private(set) var calls = 0
    var suspendNext = false
    private var gate: CheckedContinuation<Void, Never>?

    /// `nil` opens an in-memory container; a diagnosis throws that `StartupError`.
    init(_ results: [StoreDiagnosis?]) { self.results = results }

    func open() async throws -> ModelContainer {
        calls += 1
        if suspendNext {
            suspendNext = false
            await withCheckedContinuation { gate = $0 }
        }
        let next = results.count > 1 ? results.removeFirst() : results[0]
        if let diagnosis = next { throw ContainerLoaderTests.error(diagnosis) }
        return try ModelContainer(
            for: DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    var isHeld: Bool { gate != nil }

    func release() {
        gate?.resume()
        gate = nil
    }
}

@MainActor
struct ContainerLoaderTests {

    static let links = SupportLinks(supportEmail: "help@example.invalid", appStoreID: nil)

    nonisolated static func error(_ diagnosis: StoreDiagnosis, storeURL: URL? = nil) -> StartupError {
        StartupError(diagnosis: diagnosis, diagnostics: .empty, storeURL: storeURL)
    }

    let protectedData = FakeProtectedData(available: true)
    let pasteboard = FakePasteboard()
    let announcements = Announcements()

    @MainActor final class Announcements { var texts: [String] = [] }

    func makeLoader(_ script: ScriptedOpen) -> ContainerLoader {
        let announcements = announcements
        return ContainerLoader(
            open: { try await script.open() },
            protectedData: protectedData,
            links: Self.links,
            app: AppInfo(version: "1", build: "1", osVersion: "27.2.0"),
            pasteboard: pasteboard,
            announce: { announcements.texts.append($0) }
        )
    }

    func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<2000 where !condition() { await Task.yield() }
    }

    static func isReady(_ state: ContainerLoadState) -> Bool {
        if case .ready = state { return true } else { return false }
    }

    static func failure(_ state: ContainerLoadState) -> StartupError? {
        if case .failed(let error) = state { return error } else { return nil }
    }

    static func isLoading(_ state: ContainerLoadState) -> Bool {
        if case .loading = state { return true } else { return false }
    }

    // MARK: - Single-flight load (edge REC-01)

    @Test func load_success_becomesReady() async {
        let loader = makeLoader(ScriptedOpen([nil]))
        await loader.loadIfNeeded()
        #expect(Self.isReady(loader.state))
    }

    @Test func overlappingLoads_openOnce() async {
        let script = ScriptedOpen([nil])
        script.suspendNext = true
        let loader = makeLoader(script)
        let first = Task { await loader.loadIfNeeded() }
        await waitUntil { script.isHeld }
        await loader.loadIfNeeded()
        script.release()
        await first.value
        #expect(script.calls == 1)
        #expect(Self.isReady(loader.state))
    }

    // MARK: - Manual retry (D-06, D-10)

    @Test func unknownFailure_retryReopens() async {
        let script = ScriptedOpen([.unknown, nil])
        let loader = makeLoader(script)
        await loader.loadIfNeeded()
        #expect(Self.failure(loader.state)?.variant == .unknown)
        loader.handle(.retry)
        await loader.inFlight?.value
        #expect(script.calls == 2)
        #expect(Self.isReady(loader.state))
    }

    @Test func retryFailingAgain_setsStillCouldntOpen_andAnnouncesOnce() async {
        let script = ScriptedOpen([.unknown])
        let loader = makeLoader(script)
        await loader.loadIfNeeded()
        #expect(!loader.screenState.retryFailedAgain)
        loader.handle(.retry)
        await loader.inFlight?.value
        #expect(loader.screenState.retryFailedAgain)
        #expect(!loader.screenState.isRetrying)
        #expect(announcements.texts == [StartupErrorScreenModel.stillCouldntOpenText])
    }

    @Test(arguments: [StoreDiagnosis.unknown, .cannotOpenWithThisVersion(.unknownDataStoreSchema)])
    func retryWhileRetrying_isIgnored(diagnosis: StoreDiagnosis) async {
        let script = ScriptedOpen([diagnosis])
        let loader = makeLoader(script)
        await loader.loadIfNeeded()
        script.suspendNext = true
        loader.handle(.retry)
        loader.handle(.retry)
        await waitUntil { script.isHeld }
        #expect(loader.screenState.isRetrying)
        loader.handle(.retry)
        script.release()
        await loader.inFlight?.value
        #expect(script.calls == 2)
    }

    @Test func migrationFailed_retryDoesNotOpen() async {
        let script = ScriptedOpen([.cannotOpenWithThisVersion(.migrationFailed)])
        let loader = makeLoader(script)
        await loader.loadIfNeeded()
        loader.handle(.retry)
        await loader.inFlight?.value
        #expect(script.calls == 1)
        #expect(!loader.screenState.isRetrying)
    }

    // MARK: - Locked (D-06, REC-03)

    @Test func locked_sceneNotActive_staysLoading_andReopensOnSignal() async {
        let script = ScriptedOpen([.locked, nil])
        let loader = makeLoader(script)
        await loader.loadIfNeeded()
        #expect(Self.isLoading(loader.state))
        protectedData.signalAvailable()
        await waitUntil { Self.isReady(loader.state) }
        #expect(script.calls == 2)
        #expect(Self.isReady(loader.state))
    }

    @Test func locked_sceneActive_showsUnlock_andSignalStillReopens() async {
        let script = ScriptedOpen([.locked, nil])
        let loader = makeLoader(script)
        loader.scenePhaseDidChange(.active)
        await loader.loadIfNeeded()
        #expect(Self.failure(loader.state)?.variant == .deviceLocked)
        protectedData.signalAvailable()
        await waitUntil { Self.isReady(loader.state) }
        #expect(Self.isReady(loader.state))
    }

    @Test func locked_thenSceneBecomesActive_showsUnlock() async {
        let loader = makeLoader(ScriptedOpen([.locked]))
        await loader.loadIfNeeded()
        loader.scenePhaseDidChange(.active)
        #expect(Self.failure(loader.state)?.variant == .deviceLocked)
    }

    @Test func locked_manualRetry_cancelsWaiter_laterSignalDoesNotOpen() async {
        let script = ScriptedOpen([.locked, .unknown])
        let loader = makeLoader(script)
        loader.scenePhaseDidChange(.active)
        await loader.loadIfNeeded()
        loader.handle(.retry)
        await loader.inFlight?.value
        #expect(script.calls == 2)
        protectedData.signalAvailable()
        for _ in 0..<200 { await Task.yield() }
        #expect(script.calls == 2)
    }

    // MARK: - Low space (D-06)

    @Test func lowSpace_reopensOnlyOnReturnToActive() async {
        let script = ScriptedOpen([.lowSpace(neededMB: 60), nil])
        let loader = makeLoader(script)
        await loader.loadIfNeeded()
        loader.scenePhaseDidChange(.background)
        loader.scenePhaseDidChange(.inactive)
        await loader.inFlight?.value
        #expect(script.calls == 1)
        loader.scenePhaseDidChange(.active)
        await loader.inFlight?.value
        #expect(script.calls == 2)
        #expect(Self.isReady(loader.state))
    }

    // MARK: - Re-fired launch modifiers (final review, Important 1)

    @Test func locked_backgroundThenLoadIfNeeded_doesNotReopen() async {
        let script = ScriptedOpen([.locked])
        let loader = makeLoader(script)
        loader.scenePhaseDidChange(.active)
        await loader.loadIfNeeded()
        loader.scenePhaseDidChange(.background)
        #expect(Self.isLoading(loader.state))
        await loader.loadIfNeeded()
        #expect(script.calls == 1)
    }

    @Test func lowSpace_samePhaseReported_doesNotReopen() async {
        let script = ScriptedOpen([.lowSpace(neededMB: 60)])
        let loader = makeLoader(script)
        loader.scenePhaseDidChange(.active)
        await loader.loadIfNeeded()
        loader.scenePhaseDidChange(.active)
        await loader.inFlight?.value
        #expect(script.calls == 1)
    }

    // MARK: - Automatic attempt disables Retry (final review, Important 2)

    @Test func automaticAttempt_marksRetrying_andIgnoresManualRetry() async {
        let script = ScriptedOpen([.lowSpace(neededMB: 60)])
        let loader = makeLoader(script)
        await loader.loadIfNeeded()
        loader.scenePhaseDidChange(.background)
        script.suspendNext = true
        loader.scenePhaseDidChange(.active)
        await waitUntil { script.isHeld }
        #expect(loader.screenState.isRetrying)
        loader.handle(.retry)
        script.release()
        await loader.inFlight?.value
        #expect(script.calls == 2)
        #expect(!loader.screenState.isRetrying)
    }

    @Test func unknown_returnToActive_doesNotReopen() async {
        let script = ScriptedOpen([.unknown])
        let loader = makeLoader(script)
        await loader.loadIfNeeded()
        loader.scenePhaseDidChange(.active)
        await loader.inFlight?.value
        #expect(script.calls == 1)
    }

    // MARK: - Screen events

    @Test func mailHandoffRefused_setsMailUnavailable() async {
        let loader = makeLoader(ScriptedOpen([.unknown]))
        await loader.loadIfNeeded()
        loader.handle(.mailHandoff(accepted: false))
        #expect(loader.screenState.mailUnavailable)
    }

    @Test func copyAddress_writesSupportAddressToPasteboard() async {
        let loader = makeLoader(ScriptedOpen([.unknown]))
        await loader.loadIfNeeded()
        loader.handle(.copyAddress)
        #expect(pasteboard.copies == ["help@example.invalid"])
    }

    @Test func exportFinished_removesTheExportFolder() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("LoaderExport-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = dir.appendingPathComponent("default.store")
        try Data([1, 2, 3]).write(to: store)
        let error = Self.error(.corrupt(.badHeader), storeURL: store)
        let loader = makeLoader(ScriptedOpen([.unknown]))
        let model = loader.screenModel(for: error)
        let item = try #require(model.exportItems.first)
        _ = try item.makeCopy()
        #expect(FileManager.default.fileExists(atPath: item.exportFolder.path))
        loader.handle(.exportFinished)
        #expect(!FileManager.default.fileExists(atPath: item.exportFolder.path))
    }

    @Test func screenModel_isCachedPerError_forExportItems() async throws {
        let store = FileManager.default.temporaryDirectory.appendingPathComponent("cache-\(UUID().uuidString).store")
        try Data([1]).write(to: store)
        defer { try? FileManager.default.removeItem(at: store) }
        let error = Self.error(.corrupt(.badHeader), storeURL: store)
        let loader = makeLoader(ScriptedOpen([.unknown]))
        let first = loader.screenModel(for: error)
        #expect(!first.exportItems.isEmpty)
        #expect(first == loader.screenModel(for: error))
    }

    @Test func screenModel_nonCorrupt_hasNoExportItems() {
        let loader = makeLoader(ScriptedOpen([.unknown]))
        let error = Self.error(.unknown, storeURL: URL(fileURLWithPath: "/tmp/x.store"))
        #expect(loader.screenModel(for: error).exportItems.isEmpty)
    }
}
