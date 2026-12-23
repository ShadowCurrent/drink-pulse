import Foundation
import SwiftData
import OSLog

private nonisolated let dedupeLog = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

protocol IdentifiedRecord: PersistentModel {
    var uuid: UUID { get set }
    var modifiedDate: Date { get set }
    /// The clock the first migration (V1 to V2) gives a row of this type.
    var firstClock: Date { get }
}

extension ConsumptionEvent: IdentifiedRecord {
    var firstClock: Date { consumptionDate }
}

extension DrinkTemplate: IdentifiedRecord {
    var firstClock: Date { .now }
}

enum RecordDeduplicator {

    @MainActor
    static func sweep(in context: ModelContext) {
        dedupe(ConsumptionEvent.self, in: context)
        dedupe(DrinkTemplate.self, in: context)
        UserProfileStore.deduplicated(in: context)
    }

    @MainActor
    static func dedupe<T: IdentifiedRecord>(_ type: T.Type, in context: ModelContext) {
        let all = PersistenceFetch.all(T.self, in: context)
        identifyUnstamped(all)
        var survivors: [UUID: T] = [:]
        var deleted = 0
        for record in all {
            if let current = survivors[record.uuid] {
                if record.modifiedDate > current.modifiedDate {
                    context.delete(current)
                    survivors[record.uuid] = record
                } else {
                    context.delete(record)
                }
                deleted += 1
            } else {
                survivors[record.uuid] = record
            }
        }
        if deleted > 0 {
            dedupeLog.info("De-dup swept \(deleted, privacy: .public) duplicate \(String(describing: T.self), privacy: .public) rows")
        }
    }

    /// Rows that share a `uuid` and still have the 1970 default clock come from a first migration
    /// that ended before it gave them an identity (ADR 0021). They are different records, so each
    /// gets its own, as the migration would have done. One such row alone keeps its `uuid`.
    @MainActor
    private static func identifyUnstamped<T: IdentifiedRecord>(_ all: [T]) {
        let unstamped = all.filter { $0.modifiedDate == Date(timeIntervalSince1970: 0) }
        var identified = 0
        for group in Dictionary(grouping: unstamped, by: \.uuid).values where group.count > 1 {
            for record in group {
                record.uuid = UUID()
                record.modifiedDate = record.firstClock
            }
            identified += group.count
        }
        if identified > 0 {
            dedupeLog.error("Gave \(identified, privacy: .public) \(String(describing: T.self), privacy: .public) rows of an interrupted migration their own identity")
        }
    }

    @MainActor
    static func ensureUniqueIdentity<T: IdentifiedRecord>(_ record: T, in context: ModelContext) {
        let all = PersistenceFetch.all(T.self, in: context)
        while all.contains(where: { $0 !== record && $0.uuid == record.uuid }) {
            record.uuid = UUID()
        }
    }
}
