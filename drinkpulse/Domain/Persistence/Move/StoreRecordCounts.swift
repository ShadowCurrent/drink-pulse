import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// How many records a store holds. Read as plain SQL, so the old store is never opened by SwiftData, which
/// could migrate it.
nonisolated struct StoreRecordCounts: Codable, Equatable, Sendable {
    var drinks: Int
    var templates: Int
    var profiles: Int

    /// Nil when the store cannot be read. Call only while no one else writes to the store.
    static func read(at storeURL: URL) -> StoreRecordCounts? {
        // One statement, so that all three numbers are of the same moment.
        let result = StoreMetadataReader.probe(
            at: storeURL,
            sql: """
                SELECT (SELECT COUNT(*) FROM ZCONSUMPTIONEVENT) || ' ' || (SELECT COUNT(*) FROM ZDRINKTEMPLATE)
                || ' ' || (SELECT COUNT(*) FROM ZUSERPROFILE)
                """,
            target: QuiescentStoreReader.target(for: storeURL),
            // The result is used once and for good, so a short lock must not decide it.
            busyTimeoutMs: 1000
        )
        let numbers = (result.firstText ?? "").split(separator: " ").compactMap { Int($0) }
        guard numbers.count == 3 else {
            let code = result.stepRC ?? result.prepareRC ?? result.openRC
            log.error("Records not counted — SQLite code \(code, privacy: .public)")
            return nil
        }
        return StoreRecordCounts(drinks: numbers[0], templates: numbers[1], profiles: numbers[2])
    }
}
