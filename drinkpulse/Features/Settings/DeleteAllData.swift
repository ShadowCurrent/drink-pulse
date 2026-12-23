import Foundation
import SwiftData
import OSLog

/// Ordered, testable logic behind Settings > Delete All Data (audit M1). The view owns the
/// confirmation and the alerts; this helper owns the order of the destructive steps (ADR-0004:
/// views mutate through their `modelContext`, so the context is passed in, like `EventActions`).
///
/// Order: (1) remove the app's Apple Health samples; (2) in one do/catch with no await, delete
/// events and templates, reset the profile and save; (3) only after the save returned, discard the
/// recovery snapshots. A failure in step 2 rolls back and leaves the snapshots alone.
@MainActor
enum DeleteAllData {
    enum Outcome: Equatable {
        /// App data is gone. `healthRemovalIncomplete` asks the view to warn that some Health
        /// samples could not be removed (owner decision 2026-12-05: Health never blocks the delete).
        case deleted(healthRemovalIncomplete: Bool, copiesRemain: Bool)
        /// Nothing was deleted (or it was rolled back). Snapshots are untouched.
        case storeFailed
    }

    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "DeleteAllData")

    static func run(
        in context: ModelContext,
        healthService: HealthService?,
        recoveryRoot: URL?,
        backupRoot: URL?,
        tempRoot: URL,
        suspendRecovery: () async -> Void,
        didSave: () -> Void,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) async -> Outcome {
        let events: [ConsumptionEvent]
        do {
            // Flush earlier unsaved changes so a later rollback reverts only this operation.
            if context.hasChanges { try save(context) }
            events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        } catch {
            logger.error("Delete all failed before any change: \(String(describing: type(of: error)))")
            return .storeFailed
        }

        let healthIncomplete = await healthService?.removeAllSamples(of: events).needsUserWarning ?? false

        do {
            // Per-object deletes stay pending until `save`, so `rollback()` can undo them.
            // `delete(model:where:)` runs against the store at once (verified on iOS 27.2: another
            // context sees the rows gone with `hasChanges` false), which a rollback cannot revert.
            for event in try context.fetch(FetchDescriptor<ConsumptionEvent>()) { context.delete(event) }
            for template in try context.fetch(FetchDescriptor<DrinkTemplate>()) { context.delete(template) }
            if let profile = try context.fetch(FetchDescriptor<UserProfile>()).first {
                profile.bodyWeightKg = 70.0
                profile.biologicalSex = .male
                profile.guidelineChoice = .who
                profile.weeklyGoalGrams = 100.0
                profile.unitSystem = .metric
                profile.currency = "USD"
                profile.abvPrecisionPermille = 5
                profile.alcoholUnit = .standardDrinks
                profile.touch()
            }
            try save(context)
        } catch {
            context.rollback()
            logger.error("Delete all failed, rolled back: \(String(describing: type(of: error)))")
            return .storeFailed
        }

        StoreBootstrap.clearRecoveredStores(root: recoveryRoot)
        logger.notice("Delete all done: \(events.count) events, health incomplete: \(healthIncomplete)")
        return .deleted(healthRemovalIncomplete: healthIncomplete, copiesRemain: false)
    }
}
