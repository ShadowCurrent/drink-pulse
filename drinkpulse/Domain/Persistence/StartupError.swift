import Foundation

/// The user-facing category of a startup failure; each case selects one screen message.
nonisolated enum StartupErrorVariant: Equatable, Sendable {
    case deviceLocked
    case lowSpace(neededMB: Int)
    case cannotOpenWithThisVersion
    case corruptFile
    case storeBusy
    case unknown

    var caseName: String {
        switch self {
        case .deviceLocked: "device-locked"
        case .lowSpace: "low-space"
        case .cannotOpenWithThisVersion: "cannot-open-with-this-version"
        case .corruptFile: "corrupt-file"
        case .storeBusy: "store-busy"
        case .unknown: "unknown"
        }
    }
}

/// What may retry the open without the user pressing the button (Phase 14, D-06).
nonisolated enum AutoRetryTrigger: Equatable, Sendable {
    case protectedDataAvailable, returnToForeground, newBuild, none
}

/// A typed store-open failure: variant, privacy-safe diagnostics and the store URL. The URL is
/// kept for in-process use (backup, rollback) and never logged or put into diagnostics.
nonisolated struct StartupError: Error, Equatable, Sendable {
    let variant: StartupErrorVariant
    let diagnostics: StartupDiagnostics
    let storeURL: URL?

    init(diagnosis: StoreDiagnosis, diagnostics: StartupDiagnostics, storeURL: URL?) {
        var filled = diagnostics
        filled.diagnosis = diagnosis
        self.variant = diagnosis.variant
        self.diagnostics = filled
        self.storeURL = storeURL
    }

    /// A launch that stopped before it opened a store, for a reason that only the diagnostics name.
    init(blockedAt step: StartupDiagnostics.BlockedStep, storeURL: URL?) {
        self.init(diagnosis: .unknown, diagnostics: StartupDiagnostics(blockedStep: step), storeURL: storeURL)
    }

    /// A `StartupError` passes through unchanged; any other error becomes `unknown` with its
    /// category kept in the diagnostics.
    init(underlying: any Error) {
        if let startupError = underlying as? StartupError {
            self = startupError
        } else {
            self.variant = .unknown
            self.diagnostics = StartupDiagnostics(openError: OpenErrorKind(underlying))
            self.storeURL = nil
        }
    }

    var diagnosticSummary: String {
        "startup-error-category: \(variant.caseName)"
    }

    /// False only when a migration failed on this build: retrying cannot succeed until a new
    /// build ships (D-06).
    var allowsManualRetry: Bool {
        diagnostics.diagnosis != .cannotOpenWithThisVersion(.migrationFailed)
    }

    var autoRetryTrigger: AutoRetryTrigger {
        if diagnostics.diagnosis == .cannotOpenWithThisVersion(.migrationFailed) { return .newBuild }
        switch variant {
        case .deviceLocked: return .protectedDataAvailable
        case .lowSpace, .storeBusy: return .returnToForeground
        case .cannotOpenWithThisVersion, .corruptFile, .unknown: return .none
        }
    }
}
