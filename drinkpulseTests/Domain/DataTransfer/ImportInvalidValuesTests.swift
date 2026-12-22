import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Values from a file that the app cannot use. Without validation the first two tests crash the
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

    // MARK: - Helpers

    private func todayCalories() throws -> Int {
        let viewModel = DashboardViewModel()
        viewModel.events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        return viewModel.todayCaloriesKcal
    }

    private func csv(volume: String = "500", abv: String = "0.05", count: String = "1") -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let now = formatter.string(from: .now)
        return """
        AccountedForDate;RegisteredDate;Name;Serving;DrinkSizeInMl;AlcoholVolumePercentage;NumberOfDrinks
        \(now);\(now);"beer";"Bottle";\(volume);\(abv);\(count)
        """
    }

    private func json(
        volume: String = "500", abv: String = "0.05", quantity: String = "1",
        uuid: UUID = UUID(), templates: String = "[]", profile: String = "null"
    ) -> Data {
        let now = Date.now.ISO8601Format()
        return Data("""
        {
          "version": 2, "exportedAt": "\(now)",
          "events": [{
            "uuid": "\(uuid.uuidString)", "timestamp": "\(now)", "modifiedDate": "2100-01-01T00:00:00Z",
            "volumeMl": \(volume), "abv": \(abv), "quantity": \(quantity), "category": "beer", "icon": "🍺"
          }],
          "templates": \(templates), "profile": \(profile)
        }
        """.utf8)
    }
}
