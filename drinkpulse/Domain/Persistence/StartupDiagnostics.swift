import Foundation

/// Privacy-safe facts about a failed store open (Phase 14, D-13). Holds enum cases and coarse
/// buckets only: no paths, no exact sizes, no dates, no error descriptions, no health data.
nonisolated struct StartupDiagnostics: Equatable, Sendable {
    var diagnosis: StoreDiagnosis? = nil
    var openError: OpenErrorKind? = nil
    var probe: ProbeSummary? = nil
    var schemaComparison: SchemaComparison? = nil
    var marker: MarkerSummary? = nil
    var freeSpace: FreeSpaceBucket? = nil
    var spaceVsBound: SpaceVsBound? = nil
    var blockedStep: BlockedStep? = nil

    static let empty = StartupDiagnostics()

    /// What the read-only probes saw, reduced to flags.
    struct ProbeSummary: Equatable, Sendable {
        var headerOK: Bool? = nil
        var quickCheck: QuickCheckSummary = .notRun
        var protectedDataAvailable: Bool
    }

    enum QuickCheckSummary: Equatable, Sendable {
        case ok, failed, notRun
    }

    /// Whether the store's model version is one this app knows.
    enum SchemaComparison: Equatable, Sendable {
        case knownToApp, unknownToApp, unreadable
    }

    /// A state-file marker found at launch (plans 14-02 and 14-04).
    struct MarkerSummary: Equatable, Sendable {
        enum Kind: Equatable, Sendable { case migrationFailed, outOfSpace }
        var kind: Kind
        var sameBuild: Bool
    }

    enum FreeSpaceBucket: Equatable, Sendable {
        case below50MB, from50To500MB, above500MB
    }

    enum SpaceVsBound: Equatable, Sendable {
        case belowBound, atOrAboveBound
    }

    /// Where the launch stopped before it opened a store (ADR 0025). The user sees the same screen for all of them.
    enum BlockedStep: Equatable, Sendable {
        /// A store existed, and it is not where it should be.
        case storeLost
        /// The lock could not be taken, for another reason than a widget that reads.
        case lockFailed
        case markerNotRemoved
        case storeFolderNotCreated
        /// The folder of a first launch that was cut off.
        case emptyFolderNotRemoved
        /// The state file names a store, and there is none.
        case stateWithoutStore
    }
}

// MARK: - Fill helpers

extension StartupDiagnostics.ProbeSummary {
    nonisolated init(report: StoreProbeReport) {
        let quickCheck: StartupDiagnostics.QuickCheckSummary = switch report.quickCheck {
        case .ok: .ok
        case .failed, .malformed: .failed
        case .cannotRun, .notRun: .notRun
        }
        self.init(
            headerOK: report.headerMagicOK,
            quickCheck: quickCheck,
            protectedDataAvailable: report.protectedDataBefore && report.protectedDataAfter
        )
    }
}

extension StartupDiagnostics.SchemaComparison {
    /// Nil when the metadata was not read. A readable digest counts as unknown to the app only
    /// when the open itself reported a version error; the digest is never compared here.
    nonisolated init?(metadata: MetadataProbe, openError: OpenErrorKind) {
        switch metadata {
        case .notRun: return nil
        case .unreadable: self = .unreadable
        case .digest:
            switch openError {
            case .unknownDataStoreSchema, .backwardMigration, .unknownSchema: self = .unknownToApp
            case .loadIssueModelContainer, .other: self = .knownToApp
            }
        }
    }
}
