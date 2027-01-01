import Foundation

/// When the old store goes (ADR 0025, decision 7). Only the rule: `StoreMoveFollowUp` does the work.
nonisolated enum OldStoreRetention {
    static let retention: TimeInterval = 3 * 86_400
    static let requiredLaunches = 2

    enum Decision: Equatable, Sendable {
        case keep
        /// Delete it, or go on with a deletion that stopped.
        case remove
        /// Somebody wrote to it, so it becomes a recovered copy.
        case preserveAsCopy
    }

    /// `oldFiles` is what is at the old place now.
    static func decision(receipt: StoreMoveReceipt, oldFiles: StoreFingerprint, now: Date) -> Decision {
        guard receipt.copyFolderName == nil else { return .preserveAsCopy }
        let isRemoving = receipt.removalStartedAt != nil
        let expected = receipt.expectedOldFiles
        guard isRemoving ? oldFiles.isRest(of: expected) : oldFiles == expected else {
            // Without the main file there is no store to keep, and what is left is not ours to delete.
            return oldFiles.main == nil ? .keep : .preserveAsCopy
        }
        // Also without a confirmation: then the user deleted the data, and that removal stopped.
        if isRemoving { return .remove }
        guard receipt.comparison == .equal, let confirmedAt = receipt.confirmedAt else { return .keep }
        // With the clock set back, this is negative.
        let isDue = now.timeIntervalSince(confirmedAt) >= retention && receipt.launchesSinceConfirmed >= requiredLaunches
        return isDue && oldFiles.main != nil ? .remove : .keep
    }
}
