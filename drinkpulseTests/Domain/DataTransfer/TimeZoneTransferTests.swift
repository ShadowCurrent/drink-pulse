import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 0055: backup, import and restore carry the time zone of a drink.
///
/// The expected zone of the phone is `Calendar.current.timeZone`. Where the Mac is in Berlin, the
/// default of the stored property looks the same, so run this class with `TEST_RUNNER_TZ` too.
@MainActor
struct TimeZoneTransferTests {

    private static let date = Date(timeIntervalSince1970: 1_750_000_000)
    private static var phone: String { Calendar.current.timeZone.identifier }

    /// Stored, because a context does not keep its container alive.
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func beer(zone: String?) -> ConsumptionEvent {
        ConsumptionEvent(
            consumptionDate: Self.date, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺", timeZoneIdentifier: zone
        )
    }

    private func file(_ drink: ConsumptionEvent) throws -> Data {
        try BackupExport(events: [drink], profile: nil).encoded()
    }

    /// The backup of a build that did not know the zone.
    private func fileWithoutZone(_ drink: ConsumptionEvent) throws -> Data {
        var json = try #require(try JSONSerialization.jsonObject(with: file(drink)) as? [String: Any])
        var events = try #require(json["events"] as? [[String: Any]])
        events[0]["timeZone"] = nil
        json["events"] = events
        return try JSONSerialization.data(withJSONObject: json)
    }

    private func importedZones(_ data: Data) throws -> [String?] {
        let result = try DataImporter().importData(data, into: context)
        #expect(result.imported == 1)
        return try zones()
    }

    /// Read by a second context, so from the store and not from the inserted objects.
    private func zones() throws -> [String?] {
        try context.save()
        return try ModelContext(container).fetch(FetchDescriptor<ConsumptionEvent>()).map(\.timeZoneIdentifier)
    }

    // MARK: - Backup file

    @Test func roundTrip_keepsTheZone() throws {
        let data = try file(beer(zone: "Asia/Tokyo"))
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["version"] as? Int == 2)
        #expect((json["events"] as? [[String: Any]])?.first?["timeZone"] as? String == "Asia/Tokyo")
        #expect(try importedZones(data) == ["Asia/Tokyo"])
    }

    @Test func file_withoutZone_getsThePhonesZone() throws {
        #expect(try importedZones(fileWithoutZone(beer(zone: "Asia/Tokyo"))) == [Self.phone])
    }

    @Test func file_withoutZone_getsTheGivenZone() throws {
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let data = try fileWithoutZone(beer(zone: "America/New_York"))
        #expect(try DataImporter().importData(data, into: context, zone: tokyo).imported == 1)
        #expect(try zones() == ["Asia/Tokyo"])
    }

    @Test func file_withUnknownZone_keepsTheText() throws {
        #expect(try importedZones(file(beer(zone: "Nope/Zone"))) == ["Nope/Zone"])
    }

    /// The keys of a drink before plan 0055.
    private struct OlderBundle: Decodable {
        struct Drink: Decodable {
            let uuid: UUID?
            let timestamp: Date
            let volumeMl: Double
            let abv: Double
            let quantity: Int
            let category: String
            let icon: String
            let modifiedDate: Date?
        }
        let version: Int
        let events: [Drink]
    }

    @Test func olderBuild_shape_ignoresTheKey() throws {
        let drink = beer(zone: "Asia/Tokyo")
        let data = try file(drink)
        try #require(String(decoding: data, as: UTF8.self).contains("\"timeZone\""))
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let bundle = try decoder.decode(OlderBundle.self, from: data)
        #expect(bundle.version == 2)
        #expect(bundle.events.map(\.uuid) == [drink.uuid])
        #expect(bundle.events.map(\.timestamp) == [Self.date])
    }

    // MARK: - A newer record of a drink that is in the app

    private func insertStoredDrink(zone: String) throws -> ConsumptionEvent {
        let stored = beer(zone: zone)
        stored.modifiedDate = Self.date
        context.insert(stored)
        try context.save()
        let newer = beer(zone: "America/New_York")
        newer.uuid = stored.uuid
        newer.volumeMl = 330
        newer.modifiedDate = Self.date.addingTimeInterval(60)
        return newer
    }

    @Test func newerRecord_changesTheZone() throws {
        let newer = try insertStoredDrink(zone: "Asia/Tokyo")
        #expect(try importedZones(file(newer)) == ["America/New_York"])
    }

    @Test func newerRecord_withoutZone_keepsTheStoredZone() throws {
        let newer = try insertStoredDrink(zone: "Asia/Tokyo")
        #expect(try importedZones(fileWithoutZone(newer)) == ["Asia/Tokyo"])
        #expect(try context.fetch(FetchDescriptor<ConsumptionEvent>()).map(\.volumeMl) == [330])
    }

    // MARK: - Restore of a recovered copy

    private func restoredZones(_ drink: ExportRecord) throws -> [String?] {
        let result = try RestoreMerge.apply(RecoveredRecordsTests.records(events: [drink]), in: context)
        #expect(result.added == 1)
        return try zones()
    }

    @Test(arguments: ["Asia/Tokyo", "Nope/Zone"])
    func restore_keepsTheZoneOfTheCopy(zone: String) throws {
        #expect(try restoredZones(ExportRecord(from: beer(zone: zone))) == [zone])
    }

    @Test func restore_withoutZone_getsThePhonesZone() throws {
        #expect(try restoredZones(ExportRecord(from: beer(zone: nil))) == [Self.phone])
    }

    @Test func restore_withoutZone_getsTheGivenZone() throws {
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let records = RecoveredRecordsTests.records(events: [ExportRecord(from: beer(zone: nil))])
        #expect(try RestoreMerge.apply(records, in: context, zone: tokyo).added == 1)
        #expect(try zones() == ["Asia/Tokyo"])
    }

    // MARK: - DrinkControl

    private static let csv = """
        AccountedForDate;RegisteredDate;Name;Serving;DrinkSizeInMl;AlcoholVolumePercentage;NumberOfDrinks
        2026-01-02 12:00:00;2026-01-02 23:30:00;"beer";"Bottle";500;0.050;1
        """

    @Test func drinkControl_getsThePhonesZone_andKeepsItsWallTime() throws {
        #expect(DrinkControlImporter().importCSV(Self.csv, into: context).imported == 1)
        #expect(try zones() == [Self.phone])
        let drink = try #require(try context.fetch(FetchDescriptor<ConsumptionEvent>()).first)
        #expect(drink.consumptionDate == TestZone.date(Self.phone, 2026, 1, 2, 23, 30))
    }

    /// One zone for both, so a zone that is not the one of the Mac proves it.
    @Test func drinkControl_usesOneZone_forTheTimeAndTheDrink() throws {
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        #expect(DrinkControlImporter().importCSV(Self.csv, into: context, zone: tokyo).imported == 1)
        #expect(try zones() == ["Asia/Tokyo"])
        let drink = try #require(try context.fetch(FetchDescriptor<ConsumptionEvent>()).first)
        #expect(drink.consumptionDate == TestZone.date("Asia/Tokyo", 2026, 1, 2, 23, 30))
    }
}
