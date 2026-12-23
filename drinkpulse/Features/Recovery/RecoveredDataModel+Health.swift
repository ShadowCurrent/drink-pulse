import Foundation
import OSLog
import SwiftData

/// Apple Health after a restore (D-14). Nothing is written, and no permission is asked, before the
/// user taps Add to Apple Health. `HealthService` finds an existing sample by the uuid of the drink,
/// so a second try writes no duplicate.
extension RecoveredDataModel {

    /// The status check comes first, because a write without a permission would ask for it. A 0 %
    /// drink never gets a sample, so it is left out.
    func healthOffer(
        for result: RestoreResult, from records: RecoveredRecords, using service: HealthService?, isEnabled: Bool
    ) -> RecoveredHealthState {
        guard isEnabled, service?.authorizationStatus() == .authorized else { return .hidden }
        let added = Set(result.addedDrinkIDs)
        let offered = records.events
            .filter { LowAlcoholChoice(abv: $0.abv) != .zero }
            .compactMap(\.uuid)
            .filter(added.contains)
        return offered.isEmpty ? .hidden : .offered(offered)
    }

    /// Writes the offered drinks, or the missing ones after a failure. The model owns the task, so
    /// leaving the screen does not stop it. Nil when nothing was started.
    @discardableResult
    func addToHealth(
        _ id: String, in context: ModelContext, using service: HealthService?, reduceMotion: Bool = false,
        save: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) -> Task<Void, Never>? {
        guard !isSuspended, let service, let drinks = state(id)?.health.waiting else { return nil }
        beginWork()
        withMotion(reduceMotion: reduceMotion) { update(id) { $0.health = .writing } }
        return Task {
            defer { endWork() }
            let missing = await writeSamples(for: drinks, in: context, using: service, save: save)
            let isSeen = visibleScreens.contains(id)
            withMotion(reduceMotion: reduceMotion) {
                update(id) {
                    $0.health = missing.isEmpty ? .added : .incomplete(missing)
                    if !isSeen { $0.hasUnseenEnd = true }
                }
            }
            // Delete All Data ended the write early, which is no failure to announce.
            if isSuspended, !missing.isEmpty { return }
            announce(AttributedString(missing.isEmpty ? RecoveredDataText.healthAdded : RecoveredDataText.healthIncomplete))
        }
    }

    func declineHealth(_ id: String) { update(id) { $0.health = .hidden } }

    /// The drinks that still need a sample, or all of them when their links could not be saved.
    private func writeSamples(
        for ids: [UUID], in context: ModelContext, using service: HealthService,
        save: (ModelContext) throws -> Void
    ) async -> [UUID] {
        do {
            let wanted = Set(ids)
            let drinks = try context.fetch(FetchDescriptor<ConsumptionEvent>()).filter { wanted.contains($0.uuid) }
            // One at a time: the user can delete a drink while the others are written, and a deleted
            // one must not be read any more. Delete All Data stops the write here: it removes the
            // samples next, and one that is written after that would stay in Apple Health.
            for drink in drinks where drink.canHaveSample && !isSuspended { await service.backfill([drink]) }
            try save(context)
            let missing = Set(drinks.filter { $0.canHaveSample && $0.healthKitUUID == nil }.map(\.uuid))
            return ids.filter(missing.contains)
        } catch {
            Self.logger.error("Health links not saved: \(String(describing: type(of: error)), privacy: .public)")
            return ids
        }
    }
}

private extension RecoveredHealthState {
    /// The drinks that Add or Try Again writes.
    var waiting: [UUID]? {
        switch self {
        case .offered(let ids), .incomplete(let ids): ids
        case .hidden, .writing, .added: nil
        }
    }
}

private extension ConsumptionEvent {
    /// False for a deleted drink, and for one the user has changed to 0 % since.
    var canHaveSample: Bool { !isDetached && !isDeleted && LowAlcoholChoice(abv: abv) != .zero }
}
