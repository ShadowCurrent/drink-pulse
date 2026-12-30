import Foundation

/// What a restore of recovered records does to the data that is in the app now. The preview shows
/// these numbers and `RestoreMerge` applies the same plan, so both follow one rule (ADR-0018):
/// a restore only adds what is missing and never changes a current record.
///
/// Each drink record is decided in this order:
/// 1. its uuid is in the app: it exists, also when its values are invalid or newer;
/// 2. unknown category or a value the app cannot use: it cannot be restored;
/// 3. its source stored no uuid and a current drink has equal content: it exists;
/// 4. otherwise it is new.
///
/// Step 1 runs for all records before the others, so a content match never takes a drink that
/// another record matches by its uuid. One current drink matches at most one record: of two equal
/// drinks in the copy and one in the app, one is new.
nonisolated struct MergePlan: Sendable {
    /// Sorted by date, then uuid. Each has a uuid that is not in the app.
    let newDrinks: [ExportRecord]
    let existingCount: Int
    /// Drinks only.
    let rejectedCount: Int
    let newTemplates: [TemplateRecord]
    let rejectedTemplateCount: Int
    /// Nil when the copy has no profile or the app already has one (D-15).
    let newProfile: ProfileRecord?

    var addsNothing: Bool { newDrinks.isEmpty && newTemplates.isEmpty && newProfile == nil }

    static func make(records: RecoveredRecords, current: CurrentData) -> MergePlan {
        // `UUID?`, as in the records: `RecoveredRecords` gives every record a uuid, so nil never occurs.
        let known = Set<UUID?>(current.drinks.map(\.uuid))
        let assigned = Set<UUID?>(records.assignedIdentity)
        let recovered = Set(records.events.map(\.uuid))
        var candidates = ContentCandidates(current.drinks.filter { !recovered.contains($0.uuid) })
        var new: [ExportRecord] = []
        var existing = 0
        var rejected = 0
        // A fixed order gives the same result for any order of the records, also at a second restore.
        for record in records.events.sorted(by: isDecidedBefore) {
            if known.contains(record.uuid) {
                existing += 1
            } else if DrinkCategory(rawValue: record.category) == nil || record.invalidField != nil {
                rejected += 1
            } else if assigned.contains(record.uuid), candidates.takeMatch(for: record) {
                existing += 1
            } else {
                new.append(record)
            }
        }
        let templates = decide(records, current: current.templates)
        return MergePlan(
            newDrinks: new, existingCount: existing, rejectedCount: rejected,
            newTemplates: templates.new, rejectedTemplateCount: templates.rejected,
            newProfile: current.hasProfile ? nil : records.profile
        )
    }

    /// The order of the drinks: one that is in the app exists, also when its values are invalid.
    private static func decide(
        _ records: RecoveredRecords, current: [CurrentTemplate]
    ) -> (new: [TemplateRecord], rejected: Int) {
        let known = Set<UUID?>(current.map(\.uuid))
        let assigned = Set<UUID?>(records.assignedIdentity)
        var new: [TemplateRecord] = []
        var rejected = 0
        for record in records.templates where !known.contains(record.uuid) {
            if !record.isUsable {
                rejected += 1
            } else if !assigned.contains(record.uuid) || !current.contains(where: {
                $0.name == record.name && $0.category == record.category
                    && $0.volumeMl == record.defaultVolumeMl && $0.abv == record.abv
            }) {
                new.append(record)
            }
        }
        return (new, rejected)
    }

    private static func isDecidedBefore(_ a: ExportRecord, _ b: ExportRecord) -> Bool {
        guard a.consumptionDate == b.consumptionDate else { return a.consumptionDate < b.consumptionDate }
        return String(describing: a.uuid) < String(describing: b.uuid)
    }
}

/// The current drinks a record without a stored uuid may match, found by whole second instead of
/// by a scan of all drinks. The tolerances are those of `DataImporter.isDuplicate`.
private nonisolated struct ContentCandidates {
    /// `Double` and not `Int`: a stored date can be outside of what an `Int` holds.
    private struct Key: Hashable {
        let second: Double
        let volumeMl: Double
        let quantity: Int
    }

    private var drinks: [Key: [CurrentDrink]]

    init(_ current: [CurrentDrink]) {
        drinks = Dictionary(grouping: current) {
            Key(second: Self.second(of: $0.date), volumeMl: $0.volumeMl, quantity: $0.quantity)
        }
    }

    /// Finds an equal drink that is still free and uses it up. The earliest one goes first: the
    /// records come in date order, so a later drink stays free for a later record.
    mutating func takeMatch(for record: ExportRecord) -> Bool {
        let second = Self.second(of: record.consumptionDate)
        let matches = [second - 1, second, second + 1].flatMap { second -> [(key: Key, drink: CurrentDrink)] in
            let key = Key(second: second, volumeMl: record.volumeMl, quantity: record.quantity)
            return (drinks[key] ?? []).filter { Self.isEqual($0, record) }.map { (key, $0) }
        }
        guard let match = matches.min(by: { Self.isTakenBefore($0.drink, $1.drink) }) else { return false }
        drinks[match.key]?.removeAll { $0.uuid == match.drink.uuid }
        return true
    }

    private static func second(of date: Date) -> Double {
        date.timeIntervalSinceReferenceDate.rounded(.down)
    }

    private static func isEqual(_ drink: CurrentDrink, _ record: ExportRecord) -> Bool {
        abs(drink.date.timeIntervalSince(record.consumptionDate)) < 1 && abs(drink.abv - record.abv) < 0.001
    }

    private static func isTakenBefore(_ a: CurrentDrink, _ b: CurrentDrink) -> Bool {
        a.date == b.date ? a.uuid.uuidString < b.uuid.uuidString : a.date < b.date
    }
}
