import Foundation

/// The content of one recovered copy as plain values (REC-08). It carries no URL, no version and
/// no other store detail (D-01), so nothing that holds it can reach the original files.
nonisolated struct RecoveredRecords: Sendable {
    let events: [ExportRecord]
    let templates: [TemplateRecord]
    let profile: ProfileRecord?
    /// The uuids of drinks and templates that were derived from the content, because the source
    /// stores none. Only for these rows may a restore also compare the content (ADR-0018).
    let assignedIdentity: Set<UUID>

    /// `hasStoredIdentity` is false for a store of the first schema. The uuids its rows carry come
    /// from the migration and differ at every read, so all of them are replaced.
    ///
    /// Every record has a uuid afterwards, and no two records of one type share it. Identity comes
    /// first, so identical rows without a stored uuid are not merged into one.
    init(events: [ExportRecord], templates: [TemplateRecord], profile: ProfileRecord?, hasStoredIdentity: Bool) {
        let drinks = Self.identified(
            Self.withoutSharedUUIDs(events, uuid: \.uuid, modifiedDate: \.modifiedDate) { Self.content(of: $0) },
            uuid: \.uuid, replacingAll: !hasStoredIdentity
        ) { Self.content(of: $0) }
        let presets = Self.identified(
            Self.withoutSharedUUIDs(templates, uuid: \.uuid, modifiedDate: \.modifiedDate) { Self.content(of: $0) },
            uuid: \.uuid, replacingAll: !hasStoredIdentity
        ) { Self.content(of: $0) }
        self.events = Self.newestPerUUID(drinks.records, uuid: \.uuid, modifiedDate: \.modifiedDate)
        self.templates = Self.newestPerUUID(presets.records, uuid: \.uuid, modifiedDate: \.modifiedDate)
        self.profile = profile
        self.assignedIdentity = drinks.assigned.union(presets.assigned)
    }

    /// A JSON file: only records without a uuid get a derived one.
    init(bundle: ExportBundle) {
        self.init(events: bundle.events, templates: bundle.templates ?? [], profile: bundle.profile, hasStoredIdentity: true)
    }

    /// Nothing to bring back: no drink, no template and no profile (D-09).
    var isEmpty: Bool { events.isEmpty && templates.isEmpty && profile == nil }

    /// First to last drink. A date the app cannot use is left out, because one wrong year would
    /// make the range meaningless. Nil when no drink has a usable date.
    var dateRange: ClosedRange<Date>? {
        let dates = events.map(\.consumptionDate).filter { ImportValidation.isValidDate($0) }
        guard let first = dates.min(), let last = dates.max() else { return nil }
        return first...last
    }

    /// One record per uuid, the one with the newest clock (the app's last-writer-wins rule), in
    /// the order of first appearance.
    private static func newestPerUUID<Record>(
        _ records: [Record], uuid: (Record) -> UUID?, modifiedDate: (Record) -> Date?
    ) -> [Record] {
        var result: [Record] = []
        var indexByUUID: [UUID?: Int] = [:]
        for record in records {
            if let index = indexByUUID[uuid(record)] {
                let isNewer = (modifiedDate(record) ?? .distantPast) > (modifiedDate(result[index]) ?? .distantPast)
                if isNewer { result[index] = record }
            } else {
                indexByUUID[uuid(record)] = result.count
                result.append(record)
            }
        }
        return result
    }
}
