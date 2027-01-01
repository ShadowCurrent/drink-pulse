import OSLog
import SwiftData
import SwiftUI

extension LogFeedback {
    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "Shell")

    /// One haptic per logged drink: `.warning` when it takes today over the daily limit.
    /// The fetch sees the unsaved insert (`FetchDescriptor.includePendingChanges` is `true`).
    static func feedback(for event: ConsumptionEvent, in modelContext: ModelContext) -> SensoryFeedback {
        let now = Date.now
        let calendar = Calendar.current
        let start = fetchStart(now: now, calendar: calendar)
        do {
            let recent = try modelContext.fetch(FetchDescriptor<ConsumptionEvent>(
                predicate: #Predicate { $0.consumptionDate >= start }
            ))
            let profile = try modelContext.fetch(FetchDescriptor<UserProfile>()).first
            return feedback(todayEvents: recent, logged: event, profile: profile, now: now, calendar: calendar)
        } catch {
            logger.error("Log feedback fetch failed: \(String(describing: type(of: error)), privacy: .public)")
            return .success
        }
    }
}
