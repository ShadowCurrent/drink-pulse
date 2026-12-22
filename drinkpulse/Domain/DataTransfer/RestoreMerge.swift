import Foundation
import SwiftData

nonisolated struct RestoreResult: Equatable, Sendable {
    let addedDrinkIDs: [UUID]
    let skipped: Int
    let rejected: Int
    let profileRestored: Bool
    let templatesAdded: Int

    var added: Int { addedDrinkIDs.count }
}

nonisolated enum RestoreError: String, Error, Equatable {
    case readFailed, saveFailed
}

@MainActor
enum RestoreMerge {
    static func apply(
        _ records: RecoveredRecords, in context: ModelContext,
        fetch: (ModelContext) throws -> CurrentData = CurrentData.fetch(from:),
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws(RestoreError) -> RestoreResult {
        RestoreResult(addedDrinkIDs: [], skipped: 0, rejected: 0, profileRestored: false, templatesAdded: 0)
    }
}
