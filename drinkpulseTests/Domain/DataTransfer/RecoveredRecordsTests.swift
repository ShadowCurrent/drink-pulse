import Foundation
import Testing
@testable import drinkpulse

/// Plan 15-01: the plain value of one recovered copy.
@MainActor
struct RecoveredRecordsTests {

    static let date = Date(timeIntervalSince1970: 1_700_000_000)

    static func drink(on date: Date = date) -> ExportRecord {
        ExportRecord(from: ConsumptionEvent(consumptionDate: date, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺"))
    }

    static func template(name: String = "Lager") -> TemplateRecord {
        TemplateRecord(from: DrinkTemplate(
            name: name, category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "mug.fill", colorHex: "#F5A623"
        ))
    }

    static func records(
        events: [ExportRecord] = [], templates: [TemplateRecord] = [], profile: ProfileRecord? = nil
    ) -> RecoveredRecords {
        RecoveredRecords(events: events, templates: templates, profile: profile, hasStoredIdentity: true)
    }

    // MARK: - Content

    @Test func records_areEmpty_onlyWithoutDrinksTemplatesAndProfile() {
        #expect(Self.records().isEmpty)
        #expect(!Self.records(events: [Self.drink()]).isEmpty)
        #expect(!Self.records(templates: [Self.template()]).isEmpty)
        #expect(!Self.records(profile: ProfileRecord(from: UserProfile())).isEmpty)
    }

    @Test func records_dateRange_ignoresInvalidDates() {
        let later = Self.date.addingTimeInterval(86_400)
        let tooOld = Date(timeIntervalSince1970: -60_000_000_000)
        let records = Self.records(events: [later, .distantFuture, Self.date, tooOld].map { Self.drink(on: $0) })
        #expect(records.dateRange == Self.date...later)
    }

    @Test func records_dateRange_isNil_withoutAValidDate() {
        #expect(Self.records(events: [Self.drink(on: .distantFuture)]).dateRange == nil)
        #expect(Self.records().dateRange == nil)
    }

    /// A record without a clock counts as the oldest.
    @Test func records_keepTheNewest_ofEqualUUIDs() {
        let clocks: [TimeInterval?] = [nil, 1_000, 3_000, 2_000, nil]
        let drinks = clocks.enumerated().map { index, clock in
            var record = Self.drink()
            record.uuid = UUID(uuidString: "00000000-0000-0000-0000-000000000001")
            record.volumeMl = Double(index)
            record.modifiedDate = clock.map(Date.init(timeIntervalSince1970:))
            return record
        }
        #expect(Self.records(events: drinks).events.map(\.volumeMl) == [2])
        #expect(RecoveredRecords(bundle: ExportBundle(events: drinks)).events.map(\.volumeMl) == [2])
    }

    // MARK: - One uuid on different rows

    private static func sharing(_ volumes: [Double], clock: Date?) -> [ExportRecord] {
        volumes.map { volume in
            var record = drink()
            record.uuid = UUID(uuidString: "00000000-0000-0000-0000-000000000002")
            record.volumeMl = volume
            record.modifiedDate = clock
            return record
        }
    }

    /// A migration from the first schema that ended before its save leaves one default uuid and one
    /// default clock on every row. Such a uuid says nothing, so each row gets its own (ADR-0019).
    @Test func records_keepEveryRow_whenOneUUIDAndClockStandOnDifferentContent() {
        let rows = Self.sharing([500, 330, 330], clock: Date(timeIntervalSince1970: 0))
        let records = Self.records(events: rows)
        #expect(records.events.map(\.volumeMl) == [500, 330, 330])
        #expect(Self.uuids(records).count == 3)
        #expect(records.assignedIdentity == Self.uuids(records))
        #expect(Self.uuids(Self.records(events: rows.reversed())) == Self.uuids(records), "The same uuids at every read")
    }

    @Test func templates_keepEveryRow_whenOneUUIDAndClockStandOnDifferentContent() {
        let rows = ["Lager", "Ale"].map { name in
            var record = Self.template(name: name)
            record.uuid = UUID(uuidString: "00000000-0000-0000-0000-000000000002")
            record.modifiedDate = Date(timeIntervalSince1970: 0)
            return record
        }
        #expect(Set(Self.records(templates: rows).templates.map(\.name)) == ["Lager", "Ale"])
    }

    /// The same row twice stays one row, as before.
    @Test func records_mergeEqualRows_withOneUUIDAndClock() {
        let records = Self.records(events: Self.sharing([500, 500], clock: Self.date))
        #expect(records.events.count == 1)
        #expect(records.assignedIdentity.isEmpty)
    }

    // MARK: - Derived identity

    /// 500 ml of 5 % beer, two portions, 700,000,000 s after the reference date.
    private static var goldenDrink: ExportRecord {
        var record = drink(on: Date(timeIntervalSinceReferenceDate: 700_000_000))
        record.quantity = 2
        return record
    }

    private static func derived(_ events: [ExportRecord], templates: [TemplateRecord] = []) -> RecoveredRecords {
        RecoveredRecords(events: events, templates: templates, profile: nil, hasStoredIdentity: false)
    }

    private static func uuids(_ records: RecoveredRecords) -> Set<UUID> { Set(records.events.compactMap(\.uuid)) }

    /// The literals were computed outside the app from the written formula. If this test fails,
    /// the formula changed and drinks that were already restored would look new again.
    @Test func identity_matchesTheGoldenValue() {
        #expect(Self.derived([Self.goldenDrink, Self.goldenDrink]).events.map(\.uuid?.uuidString) == [
            "1AC705FF-76C7-FF06-6D36-C6180C1BC3C8", "22FD7656-9A4E-8037-6B36-E108C0E30F68"
        ])
        #expect(Self.derived([], templates: [Self.template(name: "Żywiec")]).templates.map(\.uuid?.uuidString) == [
            "75DE9E28-B0BC-6BCE-FF02-1D3784D681A3"
        ])
    }

    /// The record carries the zone, the frozen formula does not use it (plan 0055, Q1).
    @Test func identity_doesNotDependOnTheZone() {
        var tokyo = Self.goldenDrink
        tokyo.timeZoneIdentifier = "Asia/Tokyo"
        var none = Self.goldenDrink
        none.timeZoneIdentifier = nil
        let records = Self.derived([tokyo, none])
        #expect(records.events.map(\.timeZoneIdentifier) == ["Asia/Tokyo", nil])
        #expect(records.events.map(\.uuid?.uuidString) == [
            "1AC705FF-76C7-FF06-6D36-C6180C1BC3C8", "22FD7656-9A4E-8037-6B36-E108C0E30F68"
        ])
    }

    @Test func identity_doesNotDependOnRecordOrder() {
        let drinks = (0..<20).map { index in
            var record = Self.goldenDrink
            record.consumptionDate.addTimeInterval(Double(index / 2))
            return record
        }
        let expected = Self.uuids(Self.derived(drinks))
        #expect(expected.count == 20)
        #expect(Self.uuids(Self.derived(drinks.reversed())) == expected)
        #expect(Self.uuids(Self.derived(drinks.shuffled())) == expected)
    }

    @Test(arguments: ["date", "volume", "strength", "quantity", "category"])
    func identity_changesWithEachField(field: String) {
        var changed = Self.goldenDrink
        switch field {
        case "date": changed.consumptionDate.addTimeInterval(0.001)
        case "volume": changed.volumeMl += 1
        case "strength": changed.abv += 0.001
        case "quantity": changed.quantity += 1
        default: changed.category = "cider"
        }
        #expect(Self.uuids(Self.derived([changed])) != Self.uuids(Self.derived([Self.goldenDrink])))
    }

    @Test func identity_isAssignedOnlyWhereNoneIsStored() throws {
        var stored = Self.goldenDrink
        stored.uuid = UUID()
        var missing = Self.drink()
        missing.uuid = nil
        let records = RecoveredRecords(bundle: ExportBundle(events: [stored, missing]))
        let assigned = try #require(records.events.last?.uuid)
        #expect(records.events.map(\.uuid) == [stored.uuid, assigned])
        #expect(records.assignedIdentity == [assigned])
        #expect(records.templates.isEmpty)
    }

    @Test func templates_getTheSameTreatment() throws {
        let lager = Self.template()
        let first = Self.derived([], templates: [lager, lager])
        #expect(Set(first.templates.map(\.uuid)).count == 2)
        #expect(first.assignedIdentity == Set(first.templates.compactMap(\.uuid)))
        #expect(Self.derived([], templates: [lager, lager]).assignedIdentity == first.assignedIdentity)

        var changed = [Self.template(name: "Ale"), lager, lager, lager]
        changed[1].category = "cider"
        changed[2].defaultVolumeMl += 1
        changed[3].abv += 0.001
        let all = Self.derived([], templates: [lager] + changed)
        #expect(all.assignedIdentity.count == 5)
        #expect(all.assignedIdentity.isSuperset(of: Self.derived([], templates: [changed[0]]).assignedIdentity))

        var missing = lager
        missing.uuid = nil
        let bundle = RecoveredRecords(bundle: ExportBundle(events: [], templates: [lager, missing]))
        #expect(bundle.templates.first?.uuid == lager.uuid)
        #expect(bundle.assignedIdentity == Set([try #require(bundle.templates.last?.uuid)]))
    }

    /// A text field cannot run into the next one: its length is part of the hash.
    @Test func identity_keepsNeighbouringTextsApart() {
        var first = Self.template(name: "ab")
        first.category = "c"
        var second = Self.template(name: "a")
        second.category = "bc"
        #expect(Self.derived([], templates: [first]).assignedIdentity != Self.derived([], templates: [second]).assignedIdentity)
    }
}
