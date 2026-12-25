import Foundation
import SwiftData
import OSLog

/// What a finished restore did. Every number comes from the plan that was saved.
nonisolated struct RestoreResult: Equatable, Sendable {
    /// The drinks this restore added, for the question about Apple Health.
    let addedDrinkIDs: [UUID]
    /// Drinks of the copy that were already in the app.
    let skipped: Int
    /// Drinks of the copy with a value the app cannot use.
    let rejected: Int
    let profileRestored: Bool
    let templatesAdded: Int

    var added: Int { addedDrinkIDs.count }
}

nonisolated enum RestoreError: String, Error, Equatable {
    case readFailed, saveFailed
}

/// Adds the missing records of a recovered copy to the app (REC-09, ADR-0018). It only inserts: no
/// current record is changed or deleted, unlike in `DataImporter`, where the newer record wins.
///
/// Everything happens without a suspension point, so neither autosave nor other work on the main
/// actor can see or save half of a restore.
@MainActor
enum RestoreMerge {
    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "RestoreMerge")

    /// `zone` is stored with a drink whose record has none.
    static func apply(
        _ records: RecoveredRecords, in context: ModelContext,
        fetch: (ModelContext) throws -> CurrentData = CurrentData.fetch(from:),
        save: (ModelContext) throws -> Void = { try $0.save() },
        zone: TimeZone = Calendar.current.timeZone
    ) throws(RestoreError) -> RestoreResult {
        do {
            // Saves the user's earlier edits, so that a rollback reverts only the restore. When
            // this fails, nothing was added yet and the edits stay pending: no rollback here.
            if context.hasChanges { try save(context) }
        } catch {
            throw failure(.saveFailed, cause: error)
        }
        let plan: MergePlan
        do {
            // Fresh data: a drink or a profile may have appeared since the preview.
            plan = MergePlan.make(records: records, current: try fetch(context))
        } catch {
            throw failure(.readFailed, cause: error)
        }
        do {
            let drinks = insert(plan, into: context, zone: zone)
            try save(context)
            logger.notice("Restore done: \(drinks.count) added, \(plan.existingCount) skipped, \(plan.rejectedCount) rejected")
            return RestoreResult(
                addedDrinkIDs: drinks.map(\.uuid), skipped: plan.existingCount, rejected: plan.rejectedCount,
                profileRestored: plan.newProfile != nil, templatesAdded: plan.newTemplates.count
            )
        } catch {
            context.rollback()
            throw failure(.saveFailed, cause: error)
        }
    }

    private static func failure(_ failure: RestoreError, cause: any Error) -> RestoreError {
        logger.error("Restore failed: \(failure.rawValue, privacy: .public), \(String(describing: type(of: cause)), privacy: .public)")
        return failure
    }

    private static func insert(_ plan: MergePlan, into context: ModelContext, zone: TimeZone) -> [ConsumptionEvent] {
        let drinks = plan.newDrinks.compactMap { ConsumptionEvent(restoring: $0, zone: zone) }
        drinks.forEach(context.insert)
        plan.newTemplates.compactMap(DrinkTemplate.init(restoring:)).forEach(context.insert)
        if let record = plan.newProfile {
            let profile = UserProfile()
            record.apply(to: profile)
            context.insert(profile)
        }
        return drinks
    }
}

private extension ConsumptionEvent {
    /// The fields of a new drink in `DataImporter`. The link to a template is not restored (D-12),
    /// and a restored drink has no Apple Health sample until the user asks for one.
    convenience init?(restoring record: ExportRecord, zone: TimeZone) {
        guard let category = DrinkCategory(rawValue: record.category) else { return nil }
        self.init(
            consumptionDate: record.consumptionDate, volumeMl: record.volumeMl, abv: record.abv,
            quantity: record.quantity, enteredUnit: record.enteredUnit.flatMap(UnitSystem.init(rawValue:)),
            category: category, icon: record.icon, customName: record.customName, notes: record.notes,
            price: record.hasUnusablePrice ? nil : record.price,
            priceCurrency: record.hasUnusablePrice ? nil : record.priceCurrency,
            creationDate: record.creationDate,
            timeZoneIdentifier: record.timeZoneIdentifier ?? zone.identifier
        )
        if let uuid = record.uuid { self.uuid = uuid }
        modifiedDate = record.modifiedDate ?? record.consumptionDate
    }
}

private extension DrinkTemplate {
    @MainActor
    convenience init?(restoring record: TemplateRecord) {
        guard let category = DrinkCategory(rawValue: record.category) else { return nil }
        self.init(
            name: record.name, category: category, defaultVolumeMl: record.defaultVolumeMl, abv: record.abv,
            icon: record.icon, colorHex: record.colorHex
        )
        if let uuid = record.uuid { self.uuid = uuid }
        record.apply(category: category, to: self)
    }
}
