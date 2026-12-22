import Foundation

/// The last thing that happened to a copy, shown in one section at the top of its screen.
nonisolated struct RecoveredStatus: Equatable, Sendable {
    enum Kind: Sendable { case success, failure }

    let kind: Kind
    let text: String
}

/// Everything the app knows about one recovered copy. The records stay in memory only.
struct RecoveredCopyState: Identifiable {
    enum Read { case first, retry }
    enum Activity { case reading, restoring, exporting }

    var entry: RecoveredCopyEntry
    /// Nil until the first read has finished. No row, card or number shows before that.
    var content: RecoveredCopyContent?
    /// The read this copy waits for.
    var pendingRead: Read? = .first
    /// The one operation that runs now. While it is set, every other action is refused.
    var activity: Activity?
    /// Made when the screen appears, because it depends on the data that is in the app.
    var preview: RecoveredPreview?
    /// The result of a restore. The screen shows it in place of the preview until the user leaves.
    var result: RestoreResult?
    var status: RecoveredStatus?
    /// A restore ended while its screen was not visible, so the next screen still shows the end.
    var hasUnseenEnd = false
    /// The folder is gone. The state stays until the screen of the copy has closed.
    var isDeleted = false

    var id: String { entry.id }

    var records: RecoveredRecords? {
        if case .readable(let records) = content { records } else { nil }
    }

    /// The screen has nothing to show yet: no comparison was tried since the content is known.
    var needsPreview: Bool { records != nil && preview == nil && result == nil && status == nil }

    /// An empty copy is shown nowhere and stays on disk (D-09).
    var isListed: Bool {
        guard content != nil, !isDeleted else { return false }
        return records?.isEmpty != true
    }
}
