import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// Atomic load and save of `StoreState` (REC-06). A failed save throws; callers must not
/// move any store file after a failed save (research Pitfall 6).
nonisolated enum StoreStateFile {

    enum LoadResult: Equatable, Sendable {
        case fresh
        case loaded(StoreState)
        /// Unreadable, undecodable or newer format: callers treat it as pending-unknown and
        /// never as permission to delete or move a file.
        case unreadable
    }

    enum SaveError: Error, Equatable {
        case encodingFailed
        case writeFailed
    }

    /// `<store file name>.state.json` in the store's directory.
    static func url(forStore storeURL: URL) -> URL {
        storeURL.deletingLastPathComponent()
            .appendingPathComponent(storeURL.lastPathComponent + ".state.json")
    }

    static func load(at url: URL) -> LoadResult {
        guard FileManager.default.fileExists(atPath: url.path) else { return .fresh }
        guard let data = try? Data(contentsOf: url),
              let state = try? JSONDecoder().decode(StoreState.self, from: data),
              state.formatVersion <= StoreState.currentFormatVersion else {
            log.error("Store state file unreadable")
            return .unreadable
        }
        return .loaded(state)
    }

    /// Writes atomically (`Data.write(to:options: .atomic)` by default), then gives the file
    /// the live main store file's protection class when that file reports one.
    static func save(
        _ state: StoreState,
        at url: URL,
        protectionFrom liveStore: URL?,
        write: (Data, URL) throws -> Void = { data, url in try data.write(to: url, options: .atomic) }
    ) throws(SaveError) {
        let data: Data
        do {
            data = try JSONEncoder().encode(state)
        } catch {
            log.error("Store state encode failed")
            throw .encodingFailed
        }
        do {
            try write(data, url)
        } catch {
            log.error("Store state write failed")
            throw .writeFailed
        }
        FileProtection.copy(from: liveStore, to: url)
    }
}
