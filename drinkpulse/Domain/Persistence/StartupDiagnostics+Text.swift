import Foundation

/// App and OS identity for the diagnostics text (D-13). Injected so tests are deterministic.
nonisolated struct AppInfo: Equatable, Sendable {
    var version: String
    var build: String
    var osVersion: String

    static func current() -> AppInfo {
        let info = Bundle.main.infoDictionary ?? [:]
        let os = ProcessInfo.processInfo.operatingSystemVersion
        return AppInfo(
            version: info["CFBundleShortVersionString"] as? String ?? "unknown",
            build: info["CFBundleVersion"] as? String ?? "unknown",
            osVersion: "\(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"
        )
    }
}

/// Renders the diagnostics text for the mail body and Share (Phase 14, D-13). Fixed-order
/// "key: value" lines built from enum case names and bucket labels only: no path, no file
/// name, no exact size or MB value, no timestamp, no device model, no error description.
nonisolated enum StartupDiagnosticsText {
    static func render(error: StartupError, app: AppInfo) -> String {
        let facts = error.diagnostics
        let lines = [
            "app-version: \(app.version)",
            "app-build: \(app.build)",
            "ios-version: \(app.osVersion)",
            "variant: \(error.variant.caseName)",
            "diagnosis: \(facts.diagnosis?.caseName ?? none)",
            "open-error: \(facts.openError?.caseName ?? none)",
            "probe: \(facts.probe.map(probeText) ?? none)",
            "schema: \(facts.schemaComparison.map(schemaText) ?? none)",
            "marker: \(facts.marker.map(markerText) ?? none)",
            "free-space: \(facts.freeSpace.map(freeSpaceText) ?? none)",
            "space-vs-bound: \(facts.spaceVsBound.map(boundText) ?? none)",
            "blocked-step: \(facts.blockedStep.map(stepText) ?? none)",
        ]
        return lines.joined(separator: "\n")
    }

    private static let none = "none"

    private static func probeText(_ probe: StartupDiagnostics.ProbeSummary) -> String {
        let header = switch probe.headerOK {
        case true?: "ok"
        case false?: "bad"
        case nil: "not-read"
        }
        let quickCheck = switch probe.quickCheck {
        case .ok: "ok"
        case .failed: "failed"
        case .notRun: "not-run"
        }
        let protected = probe.protectedDataAvailable ? "available" : "unavailable"
        return "header=\(header) quick-check=\(quickCheck) protected-data=\(protected)"
    }

    private static func schemaText(_ comparison: StartupDiagnostics.SchemaComparison) -> String {
        switch comparison {
        case .knownToApp: "known-to-app"
        case .unknownToApp: "unknown-to-app"
        case .unreadable: "unreadable"
        }
    }

    private static func markerText(_ marker: StartupDiagnostics.MarkerSummary) -> String {
        let kind = switch marker.kind {
        case .migrationFailed: "migration-failed"
        case .outOfSpace: "out-of-space"
        }
        return "\(kind) same-build=\(marker.sameBuild ? "yes" : "no")"
    }

    private static func freeSpaceText(_ bucket: StartupDiagnostics.FreeSpaceBucket) -> String {
        switch bucket {
        case .below50MB: "below-50MB"
        case .from50To500MB: "50-500MB"
        case .above500MB: "above-500MB"
        }
    }

    private static func boundText(_ bound: StartupDiagnostics.SpaceVsBound) -> String {
        switch bound {
        case .belowBound: "below-bound"
        case .atOrAboveBound: "at-or-above-bound"
        }
    }

    private static func stepText(_ step: StartupDiagnostics.BlockedStep) -> String {
        switch step {
        case .storeLost: "store-lost"
        case .lockFailed: "lock-failed"
        case .markerNotRemoved: "marker-not-removed"
        case .storeFolderNotCreated: "store-folder-not-created"
        case .emptyFolderNotRemoved: "empty-folder-not-removed"
        case .stateWithoutStore: "state-without-store"
        }
    }
}
