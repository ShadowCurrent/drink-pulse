import SwiftUI
import SwiftData

/// Opens the store and runs the per-class retry policy (Phase 14, D-06, D-10, REC-03, REC-16).
/// Single-flight: at most one open attempt runs at any time (pitfall L1-i). The loader never
/// touches store files; file decisions stay in `StoreBootstrap` and the recovery coordinator.
@Observable @MainActor
final class ContainerLoader {
    private(set) var state: ContainerLoadState = .loading
    private(set) var screenState = StartupErrorScreenState()

    /// The open attempt started by a retry or an automatic trigger; tests await it.
    @ObservationIgnored private(set) var inFlight: Task<Void, Never>?

    @ObservationIgnored private let open: @MainActor () async throws -> ModelContainer
    @ObservationIgnored private let protectedData: any ProtectedDataProviding
    @ObservationIgnored private let links: SupportLinks
    @ObservationIgnored private let app: AppInfo
    @ObservationIgnored private let pasteboard: (any PasteboardWriting)?
    @ObservationIgnored private let announce: @MainActor (String) -> Void

    @ObservationIgnored private var isOpening = false
    @ObservationIgnored private var didStartInitialLoad = false
    @ObservationIgnored private var lockedError: StartupError?
    @ObservationIgnored private var lockedWaiter: Task<Void, Never>?
    @ObservationIgnored private var scenePhase: ScenePhase?
    @ObservationIgnored private var wasInBackground = false
    /// The app came back from the background while an open was running, for example while it waited for the lock.
    @ObservationIgnored private var didReturnDuringOpen = false
    @ObservationIgnored private var exportCache: (error: StartupError, items: [StoreFileCopyItem])?

    init(
        open: @escaping @MainActor () async throws -> ModelContainer,
        protectedData: any ProtectedDataProviding,
        links: SupportLinks,
        app: AppInfo,
        pasteboard: (any PasteboardWriting)?,
        announce: @escaping @MainActor (String) -> Void
    ) {
        self.open = open
        self.protectedData = protectedData
        self.links = links
        self.app = app
        self.pasteboard = pasteboard
        self.announce = announce
    }

    /// First open at launch, run once: SwiftUI may re-run `.task` when the shown branch
    /// changes, and a locked store must not be re-opened before the protected-data signal.
    /// The open gets a task of its own, because SwiftUI can also cancel `.task`: a cancelled wait for
    /// the store lock looks like a store in use, and that screen would stay.
    func loadIfNeeded() async {
        guard !didStartInitialLoad, !isOpening else { return }
        didStartInitialLoad = true
        isOpening = true
        await Task { await runOpen(manual: false) }.value
    }

    func handle(_ event: StartupErrorEvent) {
        switch event {
        case .retry: retry()
        case .mailHandoff(let accepted): screenState.mailUnavailable = !accepted
        case .copyAddress: pasteboard?.copy(links.supportEmail)
        case .exportFinished: endExport(failed: false)
        case .exportFailed: endExport(failed: true)
        }
    }

    /// Locked: shows the Unlock variant only while active. Low space, or a history in use by a
    /// widget: re-opens on return to the foreground, no polling (D-06, ADR 0025).
    /// A repeated report of the same phase (a re-fired `onChange(initial:)`) is ignored.
    func scenePhaseDidChange(_ phase: ScenePhase) {
        guard phase != scenePhase else { return }
        scenePhase = phase
        let isReturn = phase == .active && wasInBackground
        if phase != .inactive { wasInBackground = phase == .background }
        guard !isOpening else {
            if isReturn { didReturnDuringOpen = true }
            return
        }
        if let lockedError {
            state = phase == .active ? .failed(lockedError) : .loading
            return
        }
        guard phase == .active, case .failed(let error) = state,
              error.autoRetryTrigger == .returnToForeground else { return }
        startAttempt(manual: false)
    }

    /// The screen model for `error`; store-copy export items only for a corrupt file, cached
    /// per error so the view sees one export folder.
    func screenModel(for error: StartupError) -> StartupErrorScreenModel {
        StartupErrorScreenModel(
            error: error, links: links, state: screenState, app: app, exportItems: exportItems(for: error)
        )
    }

    // MARK: - Private

    /// Removes the temporary copies; a failed save is shown and announced, never silent.
    private func endExport(failed: Bool) {
        if let items = exportCache?.items { StoreCopyExport.cleanUp(items) }
        screenState.exportFailed = failed
        if failed { announce(StartupErrorScreenModel.exportFailedText) }
    }

    private func exportItems(for error: StartupError) -> [StoreFileCopyItem] {
        guard error.variant == .corruptFile, let storeURL = error.storeURL else { return [] }
        if let exportCache, exportCache.error == error { return exportCache.items }
        let items = StoreCopyExport.items(for: storeURL)
        exportCache = (error, items)
        return items
    }

    private func retry() {
        guard !isOpening, case .failed(let error) = state, error.allowsManualRetry else { return }
        lockedWaiter?.cancel()
        lockedWaiter = nil
        startAttempt(manual: true)
    }

    /// Any attempt started from the blocking screen disables Retry until it ends.
    private func startAttempt(manual: Bool) {
        isOpening = true
        screenState.isRetrying = true
        inFlight = Task {
            await runOpen(manual: manual)
        }
    }

    /// Runs one open; the caller has already set `isOpening`. A return to the foreground during it gives one
    /// more attempt, because no later change of the phase would.
    private func runOpen(manual: Bool) async {
        await openOnce(manual: manual)
        let didReturn = didReturnDuringOpen
        didReturnDuringOpen = false
        guard didReturn, scenePhase == .active, case .failed(let error) = state,
              error.autoRetryTrigger == .returnToForeground else { return }
        startAttempt(manual: false)
    }

    private func openOnce(manual: Bool) async {
        defer {
            isOpening = false
            screenState.isRetrying = false
        }
        do {
            let container = try await open()
            lockedError = nil
            lockedWaiter?.cancel()
            lockedWaiter = nil
            state = .ready(container)
        } catch {
            fail(StartupError(underlying: error), manual: manual)
        }
    }

    private func fail(_ error: StartupError, manual: Bool) {
        if error.variant == .deviceLocked {
            lockedError = error
            waitForProtectedData()
            state = scenePhase == .active ? .failed(error) : .loading
        } else {
            lockedError = nil
            state = .failed(error)
        }
        if manual {
            screenState.retryFailedAgain = true
            announce(StartupErrorScreenModel.stillCouldntOpenText)
        }
    }

    /// One waiter re-opens on the first "protected data became available" signal (D-06).
    private func waitForProtectedData() {
        guard lockedWaiter == nil else { return }
        let signals = protectedData.becameAvailable()
        lockedWaiter = Task { [weak self] in
            for await _ in signals {
                guard let self, !Task.isCancelled else { return }
                self.lockedWaiter = nil
                guard !self.isOpening else { return }
                self.startAttempt(manual: false)
                return
            }
        }
    }
}
