import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// Says "the store is ready, and it has this schema" (ADR 0025). The app writes it after a successful
/// open and removes it, under the lock, before it changes files. The format ships to devices: keep
/// `formatVersion`.
nonisolated struct StoreReadyMarker: Codable, Equatable {
    static let currentFormatVersion = 1

    var formatVersion = StoreReadyMarker.currentFormatVersion
    var schema: String

    /// Nil when there is no marker, or none that this build understands. In each case the store must not
    /// be opened by the widget.
    static func read(at url: URL) -> StoreReadyMarker? {
        let marker: StoreReadyMarker
        do {
            marker = try JSONDecoder().decode(StoreReadyMarker.self, from: Data(contentsOf: url))
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        } catch {
            log.error("Store ready marker unreadable: \(String(describing: type(of: error)), privacy: .public)")
            return nil
        }
        guard marker.formatVersion <= currentFormatVersion else {
            log.error("Store ready marker has a newer format")
            return nil
        }
        return marker
    }

    func write(to url: URL) throws {
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }

    /// No error when there is no marker.
    static func remove(at url: URL) throws {
        do {
            try FileManager.default.removeItem(at: url)
        } catch CocoaError.fileNoSuchFile {
            return
        }
    }
}
