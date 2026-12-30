import Foundation
import SwiftData
@testable import drinkpulse

/// TEST TARGET ONLY. A schema newer than any the app ships: the V7 shape plus exactly one extra
/// stored property (`ConsumptionEvent.futureNote`) and version 99.0.0 (Phase 12 CONTEXT D-07).
/// The `storeNewerThanApp` fixture writes a store with it, so tests can measure what the shipped
/// `MigrationPlan` throws when it meets a store from a newer build.
///
/// Never move this type under `drinkpulse/`: a newer-than-app schema in the app target would make
/// real stores unreadable by the shipped build.
///
/// CloudKit-safe shape like every shipped version: every property optional or defaulted, no
/// unique attribute. Entity names match V7 (`DrinkTemplate`, `ConsumptionEvent`, `UserProfile`).
enum SchemaV99: VersionedSchema {
    nonisolated static var versionIdentifier: Schema.Version {
        Schema.Version(99, 0, 0)
    }

    nonisolated static var models: [any PersistentModel.Type] {
        [SchemaV99.DrinkTemplate.self, SchemaV99.ConsumptionEvent.self, SchemaV99.UserProfile.self]
    }

    // MARK: - Models (V7 shape + futureNote)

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
        var hiddenTypesRaw: String = ""
        var templateLayoutRaw: String = "ownSection"
        var showsRecent: Bool = true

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

        var template: SchemaV99.DrinkTemplate?

        var customName: String?
        var notes: String?
        var price: Double?
        var priceCurrency: String?

        var modifiedDate: Date = Date(timeIntervalSince1970: 0)

        var healthKitUUID: UUID?

        var timeZoneIdentifier: String? = "Europe/Berlin"

        /// The one property V7 does not have.
        var futureNote: String? = nil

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
        var price: Double?
        var priceCurrency: String?
        var notes: String?
        var isArchived: Bool = false

        var modifiedDate: Date = Date(timeIntervalSince1970: 0)

        @Relationship(deleteRule: .nullify, inverse: \SchemaV99.ConsumptionEvent.template)
        var events: [SchemaV99.ConsumptionEvent]? = []

        init() {}
    }
}
