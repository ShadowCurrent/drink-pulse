import Foundation
import SwiftData
import OSLog

/// Ordered, testable logic behind Settings > Delete Data (audit M1, REC-14). The view owns the
/// question and the alerts; this helper owns the order of the destructive steps (ADR-0004:
/// views mutate through their `modelContext`, so the context is passed in, like `EventActions`).
///
/// The user chooses the `Scope`. Both scopes remove the copies and backups, because the card on Today
/// could otherwise offer to restore the drinks that were just deleted.
///
/// The order is a safety property (ADR-0018). Nothing outside the store changes before the save
/// returned, except the samples in Apple Health:
/// 1. Suspend the recovery model, so that no read, restore or Health write runs next to the delete
///    or puts something back after it.
/// 2. Pause every write to Apple Health until the end, so that no sample comes after the removal.
///    Then save earlier changes, so that a later rollback reverts only this operation.
/// 3. Remove the app's samples from Apple Health while the drinks that name them still exist. A
///    failure is reported and never blocks the delete (owner decision 2026-12-05).
/// 4. Without an `await`, delete every drink and template, for `everything` also every profile, and
///    save. A failure rolls back. No profile takes the place of the deleted ones: the app must not
///    assume a sex or a guideline.
/// 5. For `everything`, `resetOnboarding` marks onboarding as not done (ADR-0012). It comes before the
///    folders, so that a process that ends in between starts with onboarding and not with an app
///    without a profile.
/// 6. Remove the temporary recovery folders, backup files that an older build left next to them, the
///    recovered copies, the migration backups, and what the move into the App Group left behind: the old
///    store and the folders of interrupted moves (`OldStoreRemoval`, ADR-0025). What cannot be removed is
///    reported; running the delete again removes the rest.
/// 7. Reload the widgets that count in the store.
///
/// The live store and its state file stay, also when the live store is still at the old place. The state
/// file holds no drinks, and the next launch needs it to recognize the store.
@MainActor
enum DeleteAllData {
    enum Scope: CaseIterable, Sendable {
        /// The profile, the settings and the onboarding flag stay.
        case drinks
        /// The profile goes too, so onboarding has to start again.
        case everything
    }

    enum Outcome: Equatable {
        /// App data is gone. `healthRemovalIncomplete` asks the view to warn that some Health
        /// samples could not be removed (owner decision 2026-12-05: Health never blocks the delete).
        /// `copiesRemain`: some recovered copies, backups or temporary copies, or the old store, are still
        /// on disk.
        case deleted(healthRemovalIncomplete: Bool, copiesRemain: Bool)
        /// Nothing was deleted (or it was rolled back). The copies and the flag are untouched.
        case storeFailed
    }

    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "DeleteAllData")

    /// The folders and `removeOldStore` have no default values, so a test cannot reach those of the app by
    /// accident. `removeOldStore` returns whether nothing is left. The caller resumes what
    /// `suspendRecovery` stopped. `didSave` runs for both scopes, after `resetOnboarding` and before the
    /// folders are removed. `reloadWidgets` runs after every other step, when something was deleted.
    static func run(
        _ scope: Scope,
        in context: ModelContext,
        healthService: HealthService?,
        recoveryRoot: URL?,
        backupRoot: URL?,
        tempRoot: URL,
        removeOldStore: () -> Bool,
        suspendRecovery: () async -> Void,
        resetOnboarding: () -> Void,
        didSave: () -> Void = {},
        reloadWidgets: () -> Void = {},
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) async -> Outcome {
        await suspendRecovery()
        // Before the drinks are listed: a write that runs now belongs to a drink on that list.
        healthService?.suspendWrites()
        defer { healthService?.resumeWrites() }

        let events: [ConsumptionEvent]
        do {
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
            if scope == .everything {
                for profile in try context.fetch(FetchDescriptor<UserProfile>()) { context.delete(profile) }
            }
            try save(context)
        } catch {
            context.rollback()
            logger.error("Delete all failed, rolled back: \(String(describing: type(of: error)))")
            return .storeFailed
        }

        if scope == .everything { resetOnboarding() }
        didSave()

        // Each step runs, also after another one failed. The old store is first: its removal begins by writing
        // down what the user wants, and until then a process that ends would leave it, or offer it as a copy.
        let removed = [
            removeOldStore(),
            RecoveredScratch.sweep(tempRoot: tempRoot),
            BackupExport.removeTemporaryFiles(in: tempRoot),
            StoreBootstrap.clearRecoveredStores(root: recoveryRoot),
            StoreBootstrap.clearPreMigrationBackups(root: backupRoot),
        ]
        let copiesRemain = removed.contains(false)
        reloadWidgets()
        logger.notice("Delete all done: \(events.count) events, health incomplete: \(healthIncomplete), copies remain: \(copiesRemain)")
        return .deleted(healthRemovalIncomplete: healthIncomplete, copiesRemain: copiesRemain)
    }
}
