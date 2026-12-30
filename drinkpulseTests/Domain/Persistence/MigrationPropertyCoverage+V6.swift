import Foundation
import SwiftData
@testable import drinkpulse

// V6 registry (D-08). v6ToV7 is lightweight: it drops two fields of the template and fills the new
// fields of the profile and the template with their defaults.
// V6Seed holds the V5 records plus a zone that is not the default.

extension VersionCoverage {
    static let v6 = VersionCoverage(
        name: "SchemaV6",
        identifier: "6.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV6.self) },
        dispositions: [
            "ConsumptionEvent": preserved([
                "uuid", "consumptionDate", "creationDate", "volumeMl", "abv", "quantity",
                "enteredUnit", "category", "icon", "template", "customName", "notes", "price",
                "priceCurrency", "modifiedDate", "healthKitUUID", "timeZoneIdentifier",
            ]),
            "DrinkTemplate": preserved([
                "uuid", "name", "category", "defaultVolumeMl", "abv", "icon",
                "isArchived", "modifiedDate", "events",
            ], plus: retiredTemplateFields),
            "UserProfile": preserved([
                "id", "bodyWeightKg", "biologicalSex", "guidelineChoice", "weeklyGoalGrams",
                "unitSystem", "currency", "abvPrecisionPermille", "alcoholUnit", "modifiedDate",
            ]),
        ],
        nonDefaultExemptions: [
            NonDefaultExemption(
                property: "UserProfile.id",
                because: "fixed singleton id; equals its default by design"
            ),
            NonDefaultExemption(
                property: "ConsumptionEvent.uuid",
                because: "default is a fresh random UUID per process"
            ),
            NonDefaultExemption(
                property: "DrinkTemplate.uuid",
                because: "default is a fresh random UUID per process"
            ),
        ],
        seededDescriptions: v6SeededDescriptions(),
        filledDescriptions: drinkListFills
    )

    static func v6SeededDescriptions() -> [String: [String: String]] {
        var descriptions = v5SeededDescriptions()
        descriptions["ConsumptionEvent"]?["timeZoneIdentifier"] =
            MigrationPropertyCoverage.describeUnwrapped(V6Seed.linkedTimeZone)
        return descriptions
    }
}
