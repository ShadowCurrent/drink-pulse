import Foundation

/// Why a recovered copy could not be read.
nonisolated enum RecoveredCopyReadError: String, Error, Equatable {
    case notEnoughSpace, copyFailed, openFailed, fetchFailed
}

/// Reads one recovered copy.
nonisolated enum RecoveredCopyReader {
    static func read(
        storeURL: URL, scratchRoot: URL = .temporaryDirectory, available: Int64?, ops: StoreFileOps = .live
    ) throws(RecoveredCopyReadError) -> RecoveredRecords {
        RecoveredRecords(events: [], templates: [], profile: nil)
    }
}
