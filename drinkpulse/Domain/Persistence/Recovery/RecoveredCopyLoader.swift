import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

nonisolated enum RecoveredCopyContent: Sendable {
    case readable(RecoveredRecords)
    /// The copy stays listed and on disk; the user can try again, save its files or delete it.
    case unreadable
}

/// Reads a copy, and does not repeat a read that ended the process (ADR-0018).
///
/// Consequence: when the user or the system ends the app during a read, the marker stays, although
/// the copy may be fine. The next launch then shows it as unreadable. It is never hidden and never
/// deleted for that; Try Again (`retrying: true`) reads it and clears the marker.
///
/// One read at a time: the caller serialises. Slow: call it off the main actor.
nonisolated struct RecoveredCopyLoader: Sendable {
    let marker: RecoveredReadMarker
    /// Reads the copy with this id, normally `RecoveredCopyReader` on the store of the catalog.
    let read: @Sendable (String) throws -> RecoveredRecords

    func load(_ id: String, retrying: Bool = false) -> RecoveredCopyContent {
        if !retrying, marker.interruptedReads().contains(id) {
            log.error("Recovered copy skipped: its last read did not finish")
            return .unreadable
        }
        do {
            try marker.begin(id)
        } catch {
            log.error("Recovered copy skipped: the read marker could not be written")
            return .unreadable
        }
        let result = Result { try read(id) }
        marker.end(id)
        switch result {
        case .success(let records):
            return .readable(records)
        case .failure(let error):
            // The case name for the reader's own errors; any other error text could hold a path.
            let name = (error as? RecoveredCopyReadError)?.rawValue ?? "other"
            log.error("Recovered copy unreadable: \(name, privacy: .public)")
            return .unreadable
        }
    }
}
