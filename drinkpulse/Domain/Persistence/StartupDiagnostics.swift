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
}
