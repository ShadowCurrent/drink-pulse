import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Values from a file that the app cannot use. Without validation the Today tests crash the
/// process: the calorie count converts the stored amount to `Int`.
@MainActor
struct ImportInvalidValuesTests {
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    // MARK: - Crash on Today

    @Test(arguments: ["inf", "nan", "1e300"])
    func csvImport_unusableVolume_keepsTodayWorking(volume: String) throws {
        let result = DrinkControlImporter().importCSV(csv(volume: volume), into: context)

        #expect(try todayCalories() == 0)
        #expect(result.failed == 1)
        #expect(result.imported == 0)
    }

    @Test func jsonImport_hugeVolume_keepsTodayWorking() throws {
        let result = try DataImporter().importData(json(volume: "1e300"), into: context)

        #expect(try todayCalories() == 0)
        #expect(result.failed == 1)
        #expect(result.imported == 0)
    }

    // MARK: - Strength and quantity

    @Test(arguments: [("nan", "1"), ("5", "1"), ("-0.05", "1"), ("0.05", "0"), ("0.05", "1001")])
    func csvImport_unusableStrengthOrCount_countsAsFailed(abv: String, count: String) throws {
        let result = DrinkControlImporter().importCSV(csv(abv: abv, count: count), into: context)

        #expect(result.failed == 1)
        #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 0)
    }

    @Test(arguments: [("5", "1", "abv"), ("-0.05", "1", "abv"), ("0.05", "0", "quantity"), ("0.05", "1001", "quantity")])
    func jsonImport_unusableStrengthOrQuantity_countsAsFailed(abv: String, quantity: String, field: String) throws {
        let result = try DataImporter().importData(json(abv: abv, quantity: quantity), into: context)

        #expect(result.failed == 1)
        #expect(result.errors == ["Invalid value in field '\(field)'"])
        #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 0)
    }

    // MARK: - Date

    @Test(arguments: ["26-01-02 12:00:00", "9999-01-01 12:00:00"])
    func csvImport_dateOutsideLimits_countsAsFailed(date: String) throws {
        let result = DrinkControlImporter().importCSV(csv(date: date), into: context)

        #expect(result.failed == 1)
        #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 0)
    }

    @Test(arguments: ["0001-01-01T00:00:00Z", "9999-01-01T12:00:00Z"])
    func jsonImport_dateOutsideLimits_countsAsFailed(date: String) throws {
        let result = try DataImporter().importData(json(date: date), into: context)

        #expect(result.errors == ["Invalid value in field 'timestamp'"])
        #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 0)
    }

    // MARK: - Stored data stays

    @Test func jsonImport_invalidDrink_doesNotStopTheOthers() throws {
        let valid = ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺")
        let invalid = ConsumptionEvent(volumeMl: 1e300, abv: 0.05, category: .beer, icon: "🍺")
        let data = try BackupExport(events: [invalid, valid], profile: nil).encoded()

        let result = try DataImporter().importData(data, into: context)

        #expect(result.imported == 1)
        #expect(result.failed == 1)
        #expect(try context.fetch(FetchDescriptor<ConsumptionEvent>()).map(\.volumeMl) == [330])
    }

    @Test func jsonImport_invalidNewerRecord_doesNotOverwriteTheStoredDrink() throws {
        let stored = ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺")
        context.insert(stored)

        let result = try DataImporter().importData(json(volume: "-1", uuid: stored.uuid), into: context)

        #expect(result.failed == 1)
        #expect(stored.volumeMl == 330)
    }

    @Test(arguments: [-5, 1e300])
    func jsonImport_unusablePrice_storesTheDrinkWithoutIt(price: Double) throws {
        let drink = ConsumptionEvent(
            volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺", price: price, priceCurrency: "EUR")
        let data = try BackupExport(events: [drink], profile: nil).encoded()

        let result = try DataImporter().importData(data, into: context)

        let stored = try #require(try context.fetch(FetchDescriptor<ConsumptionEvent>()).first)
        #expect(result.imported == 1)
        #expect(stored.volumeMl == 330)
        #expect(stored.price == nil)
        #expect(stored.priceCurrency == nil)
    }

    @Test func jsonImport_newerRecordWithUnusablePrice_keepsTheStoredPrice() throws {
        let stored = ConsumptionEvent(
            volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺", price: 4, priceCurrency: "EUR")
        context.insert(stored)
        let newer = ConsumptionEvent(
            volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺", price: -5, priceCurrency: "PLN")
        newer.uuid = stored.uuid
        newer.modifiedDate = stored.modifiedDate.addingTimeInterval(60)
        let data = try BackupExport(events: [newer], profile: nil).encoded()

        _ = try DataImporter().importData(data, into: context)

        #expect(stored.volumeMl == 500)
        #expect(stored.price == 4)
        #expect(stored.priceCurrency == "EUR")
    }

    @Test(arguments: [("1e300", "0.05"), ("500", "5")])
    func jsonImport_invalidTemplate_isSkipped(volume: String, abv: String) throws {
        let stored = DrinkTemplate(
            name: "Lager", category: .beer, defaultVolumeMl: 330, abv: 0.05, icon: "🍺", colorHex: "#FFFFFF")
        context.insert(stored)
        let templates = [stored.uuid, UUID()].map {
            """
            {"uuid": "\($0.uuidString)", "name": "Bad", "category": "beer", "defaultVolumeMl": \(volume),
             "abv": \(abv), "icon": "🍺", "colorHex": "#FFFFFF", "modifiedDate": "2100-01-01T00:00:00Z"}
            """
        }.joined(separator: ",")

        _ = try DataImporter().importData(json(templates: "[\(templates)]"), into: context)

        #expect(try context.fetch(FetchDescriptor<DrinkTemplate>()).map(\.name) == ["Lager"])
    }

    @Test func jsonImport_profileValuesOutOfRange_keepTheCurrentOnes() throws {
        let stored = UserProfile(
            bodyWeightKg: 80, weeklyGoalGrams: 112, currency: "EUR", abvPrecisionPermille: 1)
        context.insert(stored)

        _ = try DataImporter().importData(
            json(profile: profile(weight: "-1", goal: "1e300", precision: "0", currency: "PLN")), into: context)

        #expect(stored.bodyWeightKg == 80)
        #expect(stored.weeklyGoalGrams == 112)
        #expect(stored.abvPrecisionPermille == 1)
        #expect(stored.currency == "PLN")
    }

    // MARK: - Helpers

    private func profile(weight: String, goal: String, precision: String, currency: String) -> String {
        """
        {"bodyWeightKg": \(weight), "biologicalSex": "\(BiologicalSex.male.rawValue)",
         "guidelineChoice": "\(GuidelineChoice.who.rawValue)", "weeklyGoalGrams": \(goal),
         "unitSystem": "\(UnitSystem.metric.rawValue)", "currency": "\(currency)",
         "abvPrecisionPermille": \(precision), "alcoholUnit": "\(AlcoholUnit.grams.rawValue)"}
        """
    }

    private func todayCalories() throws -> Int {
        let viewModel = DashboardViewModel()
        viewModel.events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        return viewModel.todayCaloriesKcal
    }

    private func csv(volume: String = "500", abv: String = "0.05", count: String = "1", date: String? = nil) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let now = date ?? formatter.string(from: .now)
        return """
        AccountedForDate;RegisteredDate;Name;Serving;DrinkSizeInMl;AlcoholVolumePercentage;NumberOfDrinks
        \(now);\(now);"beer";"Bottle";\(volume);\(abv);\(count)
        """
    }

    private func json(
        volume: String = "500", abv: String = "0.05", quantity: String = "1",
        date: String? = nil, uuid: UUID = UUID(), templates: String = "[]", profile: String = "null"
    ) -> Data {
        let now = Date.now.ISO8601Format()
        return Data("""
        {
          "version": 2, "exportedAt": "\(now)",
          "events": [{
            "uuid": "\(uuid.uuidString)", "timestamp": "\(date ?? now)", "modifiedDate": "2100-01-01T00:00:00Z",
            "volumeMl": \(volume), "abv": \(abv), "quantity": \(quantity), "category": "beer", "icon": "🍺"
          }],
          "templates": \(templates), "profile": \(profile)
        }
        """.utf8)
    }
}
