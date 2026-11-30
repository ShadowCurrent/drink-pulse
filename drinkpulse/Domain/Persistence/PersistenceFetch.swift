import Foundation
import SwiftData
import OSLog

private nonisolated let fetchLog = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

enum PersistenceFetch {

    /// Fetches every row of `T`. A failed fetch is reported through the unified log and
    /// surfaces as an empty result, so callers keep the same fallback they had before.
    /// The message carries only the model type, the error domain and the error code:
    /// health data and personal data must never reach a log.
    /// `fetch` exists so the failure branch can be tested without corrupting a store.
    @MainActor
    static func all<T: PersistentModel>(
        _ type: T.Type,
        in context: ModelContext,
        using fetch: (ModelContext) throws -> [T] = { try $0.fetch(FetchDescriptor<T>()) }
    ) -> [T] {
        do {
            return try fetch(context)
        } catch {
            let failure = error as NSError
            fetchLog.error("Fetch failed — model: \(String(describing: T.self), privacy: .public), domain: \(failure.domain, privacy: .public), code: \(failure.code, privacy: .public)")
            return []
        }
    }
}
