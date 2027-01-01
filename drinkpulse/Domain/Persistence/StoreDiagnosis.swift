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
    /// A widget did not free the lock in time (ADR 0025).
    case storeBusy
    case unknown

    var variant: StartupErrorVariant {
        switch self {
        case .locked: .deviceLocked
        case .corrupt: .corruptFile
        case .cannotOpenWithThisVersion: .cannotOpenWithThisVersion
        case .lowSpace(let neededMB): .lowSpace(neededMB: neededMB)
        case .storeBusy: .storeBusy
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
        case .storeBusy: "store-busy"
        case .unknown: "unknown"
        }
    }

    /// D-02 classification, in this order: a version error from the open wins; without a
    /// report nothing is known; protected data unavailable at either reading is `locked`, never
    /// corrupt; a missing or unreadable file is `unknown`; then corruption evidence; then an
    /// unreadable version with a healthy file. `quickCheck .cannotRun` (rc 14) is never evidence.
    static func classify(openError: OpenErrorKind, report: StoreProbeReport?) -> StoreDiagnosis {
        switch openError {
        case .unknownDataStoreSchema: return .cannotOpenWithThisVersion(.unknownDataStoreSchema)
        case .backwardMigration: return .cannotOpenWithThisVersion(.backwardMigration)
        case .loadIssueModelContainer, .unknownSchema, .other: break
        }
        guard let report else { return .unknown }
        guard report.protectedDataBefore, report.protectedDataAfter else { return .locked }
        guard report.fileExists, report.readable else { return .unknown }
        if let evidence = corruptEvidence(report) { return .corrupt(evidence) }
        if report.metadata == .unreadable, report.quickCheck == .ok {
            return .cannotOpenWithThisVersion(.metadataUnreadable)
        }
        return .unknown
    }

    private static func corruptEvidence(_ report: StoreProbeReport) -> CorruptEvidence? {
        if report.sizeBytes == 0 { return .emptyFile }
        if report.headerMagicOK == false { return .badHeader }
        // Research A5: a main file shorter than one page cannot hold a database.
        if let pageSize = report.pageSize, report.sizeBytes < Int64(pageSize) { return .truncated }
        switch report.quickCheck {
        case .malformed: return .malformed
        case .failed: return .quickCheckFailed
        case .ok, .cannotRun, .notRun: return nil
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
