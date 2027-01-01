import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// Says that the store of this app is in the App Group, and what has happened to the old one (ADR 0025,
/// decisions 7 and 8). It is in the app container, so it is still there when the group is lost.
///
/// The format ships to devices: keep `formatVersion`, and add only optional fields.
nonisolated struct StoreMoveReceipt: Codable, Equatable, Sendable {
    static let currentFormatVersion = 1

    enum Origin: String, Codable, Sendable {
        /// Copied from the old store.
        case moved
        /// A new installation, or there was no old store any more when the receipt was written.
        case created
    }

    /// The new store against `counts`, right after its first open. Later counts say nothing, because the
    /// user logs and deletes drinks.
    enum Comparison: String, Codable, Sendable {
        case equal, different
        /// One of the two stores could not be counted, or the comparison came too late to prove anything.
        case unreadable
    }

    enum LoadResult: Equatable, Sendable {
        case missing
        case loaded(StoreMoveReceipt)
        /// Damaged or written by a newer build. Nobody may replace it or act on it.
        case unreadable
    }

    var formatVersion = StoreMoveReceipt.currentFormatVersion
    var origin: Origin
    var movedAt: Date
    /// The old store; nil when it could not be read, or without `oldFiles`.
    var counts: StoreRecordCounts?
    /// The old store when the receipt was written; nil without one, and when it was not the one that moved.
    var oldFiles: StoreFingerprint?
    /// Nil until the first open after the move.
    var comparison: Comparison?
    /// When `comparison` became `equal`. Without it only Delete Data removes the old store.
    var confirmedAt: Date?
    var launchesSinceConfirmed = 0
    /// Set while the app removes the old store, so that the rest of a removal that stopped is not taken
    /// for a changed store.
    var removalStartedAt: Date?
    /// The folder of the recovered copy, set while the old store moves into it.
    var copyFolderName: String?
    /// Since when nothing of the app is at the old place, also after the store became a recovered copy.
    var oldStoreRemovedAt: Date?

    /// What should be at the old place.
    var expectedOldFiles: StoreFingerprint {
        oldStoreRemovedAt == nil ? oldFiles ?? StoreFingerprint() : StoreFingerprint()
    }

    /// Without `oldFiles` the old store becomes a recovered copy, so there is nothing to confirm.
    var isWaitingForComparison: Bool { oldFiles != nil && comparison == nil && oldStoreRemovedAt == nil }

    static func load(at url: URL) -> LoadResult {
        let receipt: StoreMoveReceipt
        do {
            receipt = try JSONDecoder().decode(StoreMoveReceipt.self, from: Data(contentsOf: url))
        } catch CocoaError.fileReadNoSuchFile {
            return .missing
        } catch {
            log.error("Store move receipt unreadable: \(String(describing: type(of: error)), privacy: .public)")
            return .unreadable
        }
        guard receipt.formatVersion <= currentFormatVersion else {
            log.error("Store move receipt has a newer format")
            return .unreadable
        }
        return .loaded(receipt)
    }

    func save(to url: URL, write: (Data, URL) throws -> Void) throws {
        try write(JSONEncoder().encode(self), url)
    }
}
