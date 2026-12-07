import Foundation
import Testing
@testable import drinkpulse

/// FOUND-02: opening every store-failure fixture through the production open path has one
/// hard-pinned outcome on the iOS 27.2 simulator (Phase 12 D-10, D-13). A changed shape fails
/// with "error shape changed for <category>: review the Phase 14 classifier". The reference
/// table `12-ERROR-SHAPES.md` mirrors these pins; update both together.
@MainActor
struct StoreErrorShapeTests {

    /// Measured outcome per category. A category without a pin fails the parameterized test.
    static let pinned: [StoreFailureCategory: PinnedOutcome] = [
        .garbage: .throwsError(.loadIssueModelContainer),
        .empty: .opens(eventCount: 0),
        .truncated: .throwsError(.loadIssueModelContainer),
        .unreadable: .throwsError(.loadIssueModelContainer),
        .readOnlyDirectory: .throwsError(.loadIssueModelContainer),
        .unknownModelVersion: .throwsError(.unknownDataStoreSchema),
        .storeNewerThanApp: .throwsError(.unknownDataStoreSchema),
        .mainWithoutWal: .opens(eventCount: 0),
    ]

    @Test(arguments: StoreFailureCategory.allCases)
    func openingFixture_producesPinnedOutcome(category: StoreFailureCategory) throws {
        try StoreFailureFixture.with(category) { fixture in
            let outcome = StoreFailureFixture.open(fixture)
            let pin = try #require(Self.pinned[category], "no pinned outcome for \(category): measure and pin it")
            StoreErrorShape.expect(outcome, is: pin, for: category.rawValue)
        }
    }
}
