import Foundation
import SwiftData

enum SchemaV5: VersionedSchema {
    nonisolated static var versionIdentifier: Schema.Version {
        Schema.Version(5, 0, 0)
    }

    nonisolated static var models: [any PersistentModel.Type] {
        [SchemaV5.DrinkTemplate.self, SchemaV5.ConsumptionEvent.self, SchemaV5.UserProfile.self]
    }

    // MARK: - Frozen models (verbatim shipped-V5 shape)

    @Model
    final class UserProfile {
        private(set) var id: String = "singleton"

        var bodyWeightKg: Double = 0
        var biologicalSex: BiologicalSex = BiologicalSex.male
        var guidelineChoice: GuidelineChoice = GuidelineChoice.who
        var weeklyGoalGrams: Double = 0
        var unitSystem: UnitSystem = UnitSystem.metric
        var currency: String = ""
        var abvPrecisionPermille: Int = 5
        var alcoholUnit: AlcoholUnit = AlcoholUnit.standardDrinks

        var modifiedDate: Date = Date(timeIntervalSince1970: 0)

        init() {}
    }

    @Model
    final class ConsumptionEvent {
        var uuid: UUID = UUID()

        @Attribute(originalName: "timestamp")
        var consumptionDate: Date = Date(timeIntervalSince1970: 0)

        var creationDate: Date = Date(timeIntervalSince1970: 0)
        var volumeMl: Double = 0
        var abv: Double = 0
        var quantity: Int = 1

        var enteredUnit: UnitSystem?

        var category: DrinkCategory = DrinkCategory.beer
        var icon: String = ""

        var template: SchemaV5.DrinkTemplate?

        var customName: String?
        var notes: String?
        var price: Double?
        var priceCurrency: String?

        var modifiedDate: Date = Date(timeIntervalSince1970: 0)

        var healthKitUUID: UUID?

        init() {}
    }

    @Model
    final class DrinkTemplate {
        var uuid: UUID = UUID()

        var name: String = ""
        var category: DrinkCategory = DrinkCategory.beer
        var defaultVolumeMl: Double = 0
        var abv: Double = 0
        var icon: String = ""
        var colorHex: String = ""
        var isFavorite: Bool = false
        var isArchived: Bool = false

        var modifiedDate: Date = Date(timeIntervalSince1970: 0)

        @Relationship(deleteRule: .nullify, inverse: \SchemaV5.ConsumptionEvent.template)
        var events: [SchemaV5.ConsumptionEvent] = []

        init() {}
    }
}
