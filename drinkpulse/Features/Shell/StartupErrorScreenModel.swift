import Foundation

/// One control on the blocking screen (Phase 14, D-09, D-12).
nonisolated enum StartupErrorAction: Hashable, Sendable {
    case retry, saveCopy, emailDeveloper, shareDiagnostics, checkForUpdate, copyAddress
}

/// What the blocking screen reports back to `ContainerLoader`.
nonisolated enum StartupErrorEvent: Equatable, Sendable {
    case retry
    case mailHandoff(accepted: Bool)
    case copyAddress
    case exportFinished
    case exportFailed
}

/// Screen feedback owned by the loader, not by the view (D-10, D-12).
nonisolated struct StartupErrorScreenState: Equatable, Sendable {
    var isRetrying = false
    var retryFailedAgain = false
    var mailUnavailable = false
    var exportFailed = false
}

/// Everything the blocking screen shows, decided here so the view only renders it (owner scope
/// change 2026-12-11). Holds the D-09 action table, the D-06 Retry gate, the App Store ID gate
/// and the D-12 mail fallback. Built twice from equal inputs it is equal (no timestamps).
struct StartupErrorScreenModel: Equatable {
    let title: String
    let message: String
    let primaryAction: StartupErrorAction?
    let secondaryActions: [StartupErrorAction]
    let diagnosticsText: String
    let mailURL: URL?
    let updateURL: URL?
    let supportAddressText: String?
    let showsStillCouldntOpen: Bool
    let showsExportFailed: Bool
    let isRetrying: Bool
    let exportItems: [StoreFileCopyItem]

    init(
        error: StartupError,
        links: SupportLinks,
        state: StartupErrorScreenState,
        app: AppInfo,
        exportItems: [StoreFileCopyItem]
    ) {
        let diagnostics = StartupDiagnosticsText.render(error: error, app: app)
        let mailURL = links.mailURL(subject: String(localized: "startup.error.mail.subject"), body: diagnostics)
        let updateURL = links.updateURL
        let copy = Self.copy(for: error.variant)

        var available = Self.actionOrder(for: error.variant).filter { action in
            switch action {
            case .retry: error.allowsManualRetry
            case .saveCopy: !exportItems.isEmpty
            case .emailDeveloper: mailURL != nil
            case .checkForUpdate: updateURL != nil
            case .shareDiagnostics, .copyAddress: true
            }
        }
        let showsAddress = state.mailUnavailable && available.contains(.emailDeveloper)
        if showsAddress { available.append(.copyAddress) }

        self.title = copy.title
        self.message = copy.message
        self.primaryAction = available.first
        self.secondaryActions = Array(available.dropFirst())
        self.diagnosticsText = diagnostics
        self.mailURL = mailURL
        self.updateURL = updateURL
        self.supportAddressText = showsAddress
            ? String(localized: "startup.error.mailUnavailable \(links.supportEmail)")
            : nil
        self.showsStillCouldntOpen = state.retryFailedAgain
        self.showsExportFailed = state.exportFailed
        self.isRetrying = state.isRetrying
        self.exportItems = exportItems
    }

    /// D-09 order per variant, before availability gates; the first available one is primary.
    private static func actionOrder(for variant: StartupErrorVariant) -> [StartupErrorAction] {
        switch variant {
        case .lowSpace, .storeBusy: [.retry, .shareDiagnostics]
        case .cannotOpenWithThisVersion: [.checkForUpdate, .emailDeveloper, .shareDiagnostics, .retry]
        case .corruptFile: [.saveCopy, .emailDeveloper, .shareDiagnostics, .retry]
        case .unknown: [.retry, .emailDeveloper, .checkForUpdate, .shareDiagnostics]
        case .deviceLocked: [.retry]
        }
    }

    private static func copy(for variant: StartupErrorVariant) -> (title: String, message: String) {
        switch variant {
        case .unknown:
            (String(localized: "startup.error.title"), String(localized: "startup.error.body"))
        case .cannotOpenWithThisVersion:
            (String(localized: "startup.error.cannotOpen.title"), String(localized: "startup.error.cannotOpen.body"))
        case .corruptFile:
            (String(localized: "startup.error.corrupt.title"), String(localized: "startup.error.corrupt.body"))
        case .lowSpace(let neededMB):
            (String(localized: "startup.error.lowSpace.title"), String(localized: "startup.error.lowSpace.body \(neededMB)"))
        case .storeBusy:
            (String(localized: "startup.error.busy.title"), String(localized: "startup.error.busy.body"))
        case .deviceLocked:
            (String(localized: "startup.error.locked.title"), String(localized: "startup.error.locked.body"))
        }
    }

    /// Finished only when every store file was saved: a store without its `-wal` is incomplete.
    func exportEvent(for result: Result<[URL], any Error>) -> StartupErrorEvent {
        switch result {
        case .success(let urls) where !urls.isEmpty && urls.count >= exportItems.count: .exportFinished
        case .success, .failure: .exportFailed
        }
    }

    static var stillCouldntOpenText: String { String(localized: "startup.error.stillCouldntOpen") }
    static var exportFailedText: String { String(localized: "startup.error.exportFailed") }
    static var retryInProgressText: String { String(localized: "startup.error.retry.inProgress") }
}

extension StartupErrorAction {
    /// The visible label of the control.
    var title: String {
        switch self {
        case .retry: String(localized: "startup.error.retry")
        case .saveCopy: String(localized: "startup.error.saveCopy")
        case .emailDeveloper: String(localized: "startup.error.email")
        case .shareDiagnostics: String(localized: "startup.error.contact")
        case .checkForUpdate: String(localized: "startup.error.update")
        case .copyAddress: String(localized: "startup.error.copyAddress")
        }
    }

    /// The VoiceOver label of the control.
    var accessibilityLabel: String {
        switch self {
        case .retry: String(localized: "startup.error.retry.accessibilityLabel")
        case .saveCopy: String(localized: "startup.error.saveCopy.accessibilityLabel")
        case .emailDeveloper: String(localized: "startup.error.email.accessibilityLabel")
        case .shareDiagnostics: String(localized: "startup.error.contact.accessibilityLabel")
        case .checkForUpdate: String(localized: "startup.error.update.accessibilityLabel")
        case .copyAddress: String(localized: "startup.error.copyAddress.accessibilityLabel")
        }
    }
}
