import Foundation
import SQLite3

/// Tells whether the app saved while the widget read the store in several steps. SwiftData has no read that
/// spans several fetches, and the shared lock does not stop ordinary saves (ADR 0025, decision 9).
///
/// SQLite answers it with `PRAGMA data_version`: two values from one connection differ when another connection
/// committed in between (sqlite.org, "PRAGMA data_version"). Nothing of the contents is read.
nonisolated enum StoreChangeCheck {
    struct Failure: Error {
        /// An SQLite result code.
        let code: Int32
    }

    /// The value of `body`, or nil when somebody saved during it. Call it only when the main file, the `-wal`
    /// and the `-shm` exist: the connection is read-only, but SQLite would create a missing `-shm`.
    static func unchanged<Value>(storeURL: URL, during body: () throws -> Value) throws -> Value? {
        var database: OpaquePointer?
        let code = sqlite3_open_v2(storeURL.path, &database, SQLITE_OPEN_READONLY, nil)
        // SQLite wants the close also after a failed open.
        defer { sqlite3_close(database) }
        guard code == SQLITE_OK else { throw Failure(code: code) }
        // The app may hold the store for a moment, for example during a checkpoint.
        sqlite3_busy_timeout(database, 1000)
        let before = try version(of: database)
        let value = try body()
        return try version(of: database) == before ? value : nil
    }

    private static func version(of database: OpaquePointer?) throws -> Int32 {
        var statement: OpaquePointer?
        var code = sqlite3_prepare_v2(database, "PRAGMA data_version", -1, &statement, nil)
        defer { sqlite3_finalize(statement) }
        if code == SQLITE_OK { code = sqlite3_step(statement) }
        guard code == SQLITE_ROW else { throw Failure(code: code) }
        return sqlite3_column_int(statement, 0)
    }
}
