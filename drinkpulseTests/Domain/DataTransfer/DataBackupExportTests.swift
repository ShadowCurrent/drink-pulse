import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
struct DataBackupExportTests {

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    // MARK: - BackupExport (lazy share)

    /// 2026-03-07 in the device's time zone, which the file name uses.
    private func localDate(hour: Int, minute: Int, second: Int) throws -> Date {
        let parts = DateComponents(year: 2026, month: 3, day: 7, hour: hour, minute: minute, second: second)
        return try #require(Calendar(identifier: .gregorian).date(from: parts))
    }

    @Test func backupExport_fileName_containsDateAndTime() throws {
        let afternoon = try localDate(hour: 14, minute: 5, second: 9)
        #expect(BackupExport.fileName(for: afternoon) == "drinkpulse-backup-2026-03-07_14-05-09.json")
        let midnight = try localDate(hour: 0, minute: 0, second: 0)
        #expect(BackupExport.fileName(for: midnight) == "drinkpulse-backup-2026-03-07_00-00-00.json")
    }

    /// Regression: a second backup on the same day had the same name and asked to replace the first.
    @Test func backupExport_fileName_differs_whenExportedTwiceOnOneDay() throws {
        let first = try localDate(hour: 14, minute: 5, second: 9)
        #expect(BackupExport.fileName(for: first) != BackupExport.fileName(for: first.addingTimeInterval(1)))
    }

    @Test func backupExport_snapshotsRecordsUpFront() {
        let event = ConsumptionEvent(volumeMl: 500, abv: 0.05,
                                     category: .beer, icon: "🍺")
        let profile = UserProfile(bodyWeightKg: 70.0, biologicalSex: .male,
                                   guidelineChoice: .who, weeklyGoalGrams: 100.0,
                                   unitSystem: .metric, currency: "USD")
        let export = BackupExport(events: [event], profile: profile)
        #expect(export.events.count == 1)
        #expect(export.profile != nil)
    }

    /// `JSONEncoder` throws on infinity and NaN, so one such drink blocked the whole backup.
    @Test(arguments: [(Double.infinity, 0.05), (.nan, 0.05), (500, .infinity)])
    func backupExport_drinkJSONCannotHold_isLeftOut(volumeMl: Double, abv: Double) throws {
        let unusable = ConsumptionEvent(volumeMl: volumeMl, abv: abv, category: .beer, icon: "🍺")
        let usable = ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺")

        let export = BackupExport(events: [unusable, usable], profile: nil)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let bundle = try decoder.decode(ExportBundle.self, from: export.encoded())
        #expect(bundle.events.map(\.volumeMl) == [330])
        #expect(export.leftOutCount == 1)
    }

    /// Such a price failed the whole file, too. The drink itself is fine.
    @Test(arguments: [Double.infinity, .nan])
    func backupExport_priceJSONCannotHold_isDropped_theDrinkStays(price: Double) throws {
        let drink = ConsumptionEvent(
            volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺", price: price, priceCurrency: "EUR"
        )
        let export = BackupExport(events: [drink], profile: nil)
        #expect(export.events.map(\.volumeMl) == [330])
        #expect(export.events.first?.price == nil)
        #expect(export.events.first?.priceCurrency == nil)
        #expect(export.leftOutCount == 0)
        #expect(throws: Never.self) { try export.encoded() }
    }

    @Test func backupExport_hugeFiniteVolume_isExported() {
        let huge = ConsumptionEvent(volumeMl: 1e300, abv: 0.05, category: .beer, icon: "🍺")
        let export = BackupExport(events: [huge], profile: nil)
        #expect(export.events.count == 1)
        #expect(export.leftOutCount == 0)
    }

    @Test func backupExport_encoded_producesDecodableBundle() throws {
        let event = ConsumptionEvent(volumeMl: 355, abv: 0.05,
                                     category: .beer, icon: "🍺")
        let profile = UserProfile(bodyWeightKg: 70.0, biologicalSex: .male,
                                   guidelineChoice: .who, weeklyGoalGrams: 100.0,
                                   unitSystem: .metric, currency: "USD")
        let data = try BackupExport(events: [event], profile: profile).encoded()
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let bundle = try decoder.decode(ExportBundle.self, from: data)
        #expect(bundle.version == 2)
        #expect(bundle.events.count == 1)
        #expect(bundle.profile != nil)
    }

    @Test func backupExport_writeTempFile_createsReadableFile() throws {
        let event = ConsumptionEvent(volumeMl: 500, abv: 0.05,
                                     category: .beer, icon: "🍺")
        let url = try BackupExport(events: [event], profile: nil).writeTempFile()
        #expect(FileManager.default.fileExists(atPath: url.path))
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let bundle = try decoder.decode(ExportBundle.self, from: data)
        #expect(bundle.events.count == 1)
    }

    @Test func backupExport_encoded_emptyProfileNil() throws {
        let data = try BackupExport(events: [], profile: nil).encoded()
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let bundle = try decoder.decode(ExportBundle.self, from: data)
        #expect(bundle.events.isEmpty)
        #expect(bundle.profile == nil)
    }

    // MARK: - Export of a recovered copy (plan 15-03)

    /// The way back from the file: every drink of the copy arrives in an empty app.
    @Test func recoveredExport_canBeImported_andKeepsEveryDrink() throws {
        let drinks = (1...3).map { MergePlanTests.drink($0, at: MergePlanTests.date.addingTimeInterval(Double($0))) }
        let records = MergePlanTests.records(
            drinks, templates: [MergePlanTests.template(4)],
            profile: ProfileRecord(from: UserProfile(bodyWeightKg: 61, biologicalSex: .female))
        )
        let container = try makeContainer()
        let context = container.mainContext

        _ = try DataImporter().importData(BackupExport(records: records).encoded(), into: context)

        let imported = try context.fetch(FetchDescriptor<ConsumptionEvent>(sortBy: [SortDescriptor(\.consumptionDate)]))
        #expect(imported.map(\.uuid) == drinks.map(\.uuid))
        #expect(imported.map(\.volumeMl) == [500, 500, 500])
        #expect(try context.fetch(FetchDescriptor<DrinkTemplate>()).map(\.name) == ["Lager"])
        #expect(try context.fetch(FetchDescriptor<UserProfile>()).map(\.bodyWeightKg) == [61])
    }

    @Test func recoveredExport_hasItsOwnFileName() throws {
        let export = BackupExport(records: MergePlanTests.records(), date: try localDate(hour: 14, minute: 5, second: 9))
        #expect(export.fileName == "drinkpulse-recovered-2026-03-07_14-05-09.json")
    }

    @Test func recoveredExport_countsDrinksJSONCannotHold() throws {
        let records = MergePlanTests.records([
            MergePlanTests.drink(1), MergePlanTests.drink(2, volume: .infinity), MergePlanTests.drink(3, abv: .nan),
        ])
        let export = BackupExport(records: records)
        #expect(export.events.map(\.uuid) == [MergePlanTests.id(1)])
        #expect(export.leftOutCount == 2)
        #expect(try !export.encoded().isEmpty)
    }

    @Test(arguments: [Double.infinity, .nan, -1])
    func recoveredExport_dropsAnUnusablePrice(_ price: Double) throws {
        var drink = MergePlanTests.drink(1)
        drink.price = price
        drink.priceCurrency = "EUR"
        let export = BackupExport(records: MergePlanTests.records([drink]))
        #expect(export.events.count == 1)
        #expect(export.events.first?.price == nil)
        #expect(export.leftOutCount == 0)
        #expect(try !export.encoded().isEmpty)
    }

    @Test func recoveredExport_dropsAnInfiniteTemplatePrice() throws {
        var template = MergePlanTests.template(1)
        template.price = .infinity
        template.priceCurrency = "EUR"
        let export = BackupExport(records: MergePlanTests.records(templates: [template]))
        #expect(export.templates.map(\.uuid) == [MergePlanTests.id(1)])
        #expect(export.templates.first?.price == nil)
        #expect(export.templates.first?.priceCurrency == nil)
        #expect(export.leftOutCount == 0)
        #expect(throws: Never.self) { try export.encoded() }
    }

    /// One such value anywhere would fail the whole file, and with it every drink.
    @Test func recoveredExport_isMade_withATemplateAndProfileJSONCannotHold() throws {
        var profile = ProfileRecord(from: UserProfile(bodyWeightKg: 61, biologicalSex: .female))
        profile.weeklyGoalGrams = .infinity
        let records = MergePlanTests.records(
            [MergePlanTests.drink(1)], templates: [MergePlanTests.template(2), MergePlanTests.template(3, volume: .nan)],
            profile: profile
        )
        let export = BackupExport(records: records)
        #expect(try !export.encoded().isEmpty)
        #expect(export.templates.map(\.uuid) == [MergePlanTests.id(2)])
        #expect(export.leftOutCount == 1)
        #expect(export.profile?.bodyWeightKg == 61)
        #expect(export.profile?.weeklyGoalGrams == UserProfile().weeklyGoalGrams, "The value a restore uses, too")
    }
}
