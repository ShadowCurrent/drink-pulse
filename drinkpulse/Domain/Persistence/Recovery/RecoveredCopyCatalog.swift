import Foundation

/// One recovered copy the user can act on.
nonisolated struct RecoveredCopyEntry: Identifiable, Equatable, Sendable {
    /// The folder name.
    let id: String
    let setAsideAt: Date?
    let handledAt: Date?

    var deletedAfter: Date? { nil }
}

nonisolated enum RecoveredCopyError: Error, Equatable {
    case notFound
}

/// The recovered copies on disk.
nonisolated struct RecoveredCopyCatalog: Sendable {
    let root: URL
    var storeFileName = "default.store"
    var ops: StoreFileOps = .live

    func entries() -> [RecoveredCopyEntry] { [] }

    func storeURL(for id: String) throws(RecoveredCopyError) -> URL { root }
}
