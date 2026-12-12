import Foundation
import SwiftData

/// Why a store could not be opened, decided from the open error and read-only probes
/// (Phase 14, D-02). A diagnosis only selects the message, the retry policy and the
/// diagnostics; it never authorizes moving, renaming or deleting a store file (D-14).
nonisolated enum StoreDiagnosis: Equatable, Sendable {
    case locked
    case corrupt(CorruptEvidence)
    case cannotOpenWithThisVersion(CannotOpenCause)
    case lowSpace(neededMB: Int)
    case unknown

    var variant: StartupErrorVariant {
        switch self {
        case .locked: .deviceLocked
        case .corrupt: .corruptFile
        case .cannotOpenWithThisVersion: .cannotOpenWithThisVersion
        case .lowSpace(let neededMB): .lowSpace(neededMB: neededMB)
        case .unknown: .unknown
        }
    }

    /// Kebab-case name for diagnostics and logs. Carries no user data.
    var caseName: String {
        switch self {
        case .locked: "locked"
        case .corrupt(let evidence): "corrupt-\(evidence.caseName)"
        case .cannotOpenWithThisVersion(let cause): "cannot-open-with-this-version-\(cause.caseName)"
        case .lowSpace: "low-space"
        case .unknown: "unknown"
        }
    }

    /// Open-error-only classification (Phase 14 tracer). Plan 14-01 Task 2 replaces it with
    /// `classify(openError:report:)`.
    static func classify(openError: OpenErrorKind) -> StoreDiagnosis {
        switch openError {
        case .unknownDataStoreSchema: .cannotOpenWithThisVersion(.unknownDataStoreSchema)
        case .backwardMigration: .cannotOpenWithThisVersion(.backwardMigration)
        case .loadIssueModelContainer, .unknownSchema, .other: .unknown
        }
    }
}

/// One item of evidence that the store file is damaged (D-02).
nonisolated enum CorruptEvidence: Equatable, Sendable {
    case badHeader, emptyFile, truncated, quickCheckFailed, malformed

    var caseName: String {
        switch self {
        case .badHeader: "bad-header"
        case .emptyFile: "empty-file"
        case .truncated: "truncated"
        case .quickCheckFailed: "quick-check-failed"
        case .malformed: "malformed"
        }
    }
}

/// Why this app version cannot open the store.
nonisolated enum CannotOpenCause: Equatable, Sendable {
    case unknownDataStoreSchema, backwardMigration, metadataUnreadable, migrationFailed

    var caseName: String {
        switch self {
        case .unknownDataStoreSchema: "unknown-data-store-schema"
        case .backwardMigration: "backward-migration"
        case .metadataUnreadable: "metadata-unreadable"
        case .migrationFailed: "migration-failed"
        }
    }
}

/// The SwiftData open error, reduced to a category. `SwiftDataError` constants are matched with
/// `~=` only, never by domain or code (12-ERROR-SHAPES.md: every case shares domain
/// `SwiftData.SwiftDataError`, code 1). Source: SwiftData `SwiftDataError.~=(_:_:)`,
/// `unknownDataStoreSchema` (iOS 27+), `backwardMigration`, `unknownSchema`,
/// `loadIssueModelContainer` (Xcode DocumentationSearch, 2026-12-12).
nonisolated enum OpenErrorKind: Equatable, Sendable {
    case loadIssueModelContainer, unknownDataStoreSchema, backwardMigration, unknownSchema, other

    init(_ error: any Error) {
        if SwiftDataError.unknownDataStoreSchema ~= error {
            self = .unknownDataStoreSchema
        } else if SwiftDataError.backwardMigration ~= error {
            self = .backwardMigration
        } else if SwiftDataError.unknownSchema ~= error {
            self = .unknownSchema
        } else if SwiftDataError.loadIssueModelContainer ~= error {
            self = .loadIssueModelContainer
        } else {
            self = .other
        }
    }

    var caseName: String {
        switch self {
        case .loadIssueModelContainer: "load-issue-model-container"
        case .unknownDataStoreSchema: "unknown-data-store-schema"
        case .backwardMigration: "backward-migration"
        case .unknownSchema: "unknown-schema"
        case .other: "other"
        }
    }
}
