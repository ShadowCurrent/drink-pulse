import Foundation
import SwiftData
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// Removes duplicate profiles. It never creates one: a profile comes only from choices the user
/// made (onboarding, the profile sheet) or from their data (import, restore), never from defaults
/// (15 D-15).
enum UserProfileStore {

    /// Keeps the profile with the newest `modifiedDate` and deletes the others, without saving.
    /// Returns nil when there is no profile.
    @MainActor
    @discardableResult
    static func deduplicated(in context: ModelContext) -> UserProfile? {
        let profiles = PersistenceFetch.all(UserProfile.self, in: context)
        guard let survivor = profiles.max(by: { $0.modifiedDate < $1.modifiedDate }) else {
            return nil
        }
        for duplicate in profiles where duplicate !== survivor {
            context.delete(duplicate)
        }
        if profiles.count > 1 {
            log.info("UserProfileStore collapsed \(profiles.count, privacy: .public) profiles to 1")
        }
        return survivor
    }
}
