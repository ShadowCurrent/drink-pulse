import Foundation
import SwiftData
import Testing

/// The measured result of opening one store fixture on the simulator (Phase 12 D-10).
enum PinnedOutcome: Equatable, Sendable {
    /// The open (or its first fetch) throws this `SwiftDataError` case.
    case throwsError(StoreErrorCase)
    /// The open succeeds and the main context sees `eventCount` events.
    case opens(eventCount: Int)
}

/// The `SwiftDataError` cases a store open can produce that the Phase 14 classifier tells apart.
enum StoreErrorCase: String, CaseIterable, Sendable {
    case loadIssueModelContainer, unknownDataStoreSchema, backwardMigration, unknownSchema

    /// The matching public `SwiftDataError` constant.
    var error: SwiftDataError {
        switch self {
        case .loadIssueModelContainer: .loadIssueModelContainer
        case .unknownDataStoreSchema: .unknownDataStoreSchema
        case .backwardMigration: .backwardMigration
        case .unknownSchema: .unknownSchema
        }
    }
}

/// Hard-pin helper for store-open outcomes, reused by the Phase 14 classifier tests.
@MainActor
enum StoreErrorShape {

    /// Asserts that `outcome` equals `pinned` (stub until the shape is pinned).
    static func expect(
        _ outcome: StoreFailureFixture.OpenOutcome,
        is pinned: PinnedOutcome,
        for label: String,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        Issue.record("StoreErrorShape.expect is not implemented yet", sourceLocation: sourceLocation)
    }
}
