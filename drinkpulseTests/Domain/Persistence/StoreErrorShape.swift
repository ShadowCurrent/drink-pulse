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
///
/// Privacy: only the case name, domain, code, userInfo emptiness and underlying-error presence are
/// checked or reported. The error's own text and any file path are never interpolated.
@MainActor
enum StoreErrorShape {

    /// Bridged `NSError` domain of every `SwiftDataError` (measured on iOS 27.2).
    static let swiftDataErrorDomain = "SwiftData.SwiftDataError"

    /// Asserts that `outcome` equals `pinned`. For a throw: the pinned case matches (`~=`), no
    /// other known case matches, and the bridged error has domain `SwiftData.SwiftDataError`,
    /// code 1, empty `userInfo` and no `NSUnderlyingErrorKey`. For an open: the event count.
    /// Every failure carries "error shape changed for <label>: review the Phase 14 classifier".
    static func expect(
        _ outcome: StoreFailureFixture.OpenOutcome,
        is pinned: PinnedOutcome,
        for label: String,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        let hint = "error shape changed for \(label): review the Phase 14 classifier"
        switch (outcome, pinned) {
        case let (.threw(error), .throwsError(expected)):
            expectThrownShape(error, is: expected, hint: hint, sourceLocation: sourceLocation)
        case let (.opened(eventCount), .opens(expectedCount)):
            #expect(eventCount == expectedCount, Comment(rawValue: hint), sourceLocation: sourceLocation)
        case let (.threw(error), .opens(expectedCount)):
            Issue.record(
                Comment(rawValue: "\(hint) (pinned: opens with \(expectedCount) events; measured: throws \(caseName(of: error)))"),
                sourceLocation: sourceLocation
            )
        case let (.opened(eventCount), .throwsError(expected)):
            Issue.record(
                Comment(rawValue: "\(hint) (pinned: throws \(expected.rawValue); measured: opens with \(eventCount) events)"),
                sourceLocation: sourceLocation
            )
        }
    }

    /// The known case names that match `error`, or its bridged domain and code when none does.
    /// Never the error's description.
    static func caseName(of error: any Error) -> String {
        let matches = StoreErrorCase.allCases.filter { $0.error ~= error }.map(\.rawValue)
        guard matches.isEmpty else { return matches.joined(separator: "+") }
        let bridged = error as NSError
        return "no known SwiftDataError case (domain \(bridged.domain), code \(bridged.code))"
    }

    /// Every checked fact is reduced to a `Bool` or `Int` before `#expect`, because the macro
    /// prints the operands of a failed expression, and the error's debug text holds the store
    /// path (measured: a failed `expected.error ~= error` printed `NSFilePath`).
    private static func expectThrownShape(
        _ error: any Error, is expected: StoreErrorCase, hint: String, sourceLocation: SourceLocation
    ) {
        let bridged = error as NSError
        let matchesPinnedCase = expected.error ~= error
        #expect(
            matchesPinnedCase,
            Comment(rawValue: "\(hint) (pinned: \(expected.rawValue); measured: \(caseName(of: error)))"),
            sourceLocation: sourceLocation
        )
        for other in StoreErrorCase.allCases where other != expected {
            let matchesOtherCase = other.error ~= error
            #expect(!matchesOtherCase, Comment(rawValue: "\(hint) (also matches \(other.rawValue))"), sourceLocation: sourceLocation)
        }
        let hasSwiftDataDomain = bridged.domain == swiftDataErrorDomain
        let code = bridged.code
        let userInfoIsEmpty = bridged.userInfo.isEmpty
        let hasUnderlyingError = bridged.userInfo.keys.contains(NSUnderlyingErrorKey)
        #expect(hasSwiftDataDomain, Comment(rawValue: "\(hint) (domain)"), sourceLocation: sourceLocation)
        #expect(code == 1, Comment(rawValue: "\(hint) (code)"), sourceLocation: sourceLocation)
        #expect(userInfoIsEmpty, Comment(rawValue: "\(hint) (userInfo)"), sourceLocation: sourceLocation)
        #expect(!hasUnderlyingError, Comment(rawValue: "\(hint) (underlying error)"), sourceLocation: sourceLocation)
    }
}
