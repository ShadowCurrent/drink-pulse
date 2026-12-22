import Foundation

nonisolated enum RecoveredCopyContent: Sendable {
    case readable(RecoveredRecords)
    case unreadable
}

/// Reads a copy once and remembers an unfinished read.
nonisolated struct RecoveredCopyLoader: Sendable {
    let marker: RecoveredReadMarker
    let read: @Sendable (String) throws -> RecoveredRecords

    func load(_ id: String, retrying: Bool = false) -> RecoveredCopyContent {
        do { return .readable(try read(id)) } catch { return .unreadable }
    }
}
