import Foundation
import SwiftData
@testable import drinkpulse

// V7 registry (D-08). SchemaV7 is the latest version, so every stored property is preserved as is.
// V7Seed holds the V6 records plus a value that is not the default in every new field.

extension VersionCoverage {
    static let v7 = VersionCoverage(
        name: "SchemaV7",
        identifier: "7.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV7.self) },
        dispositions: [
            "ConsumptionEvent": preserved([
                "uuid", "consumptionDate", "creationDate", "volumeMl", "abv", "quantity",
                "enteredUnit", "category", "icon", "template", "customName", "notes", "price",
                "priceCurrency", "modifiedDate", "healthKitUUID", "timeZoneIdentifier",
            ]),
            "DrinkTemplate": preserved([
                "uuid", "name", "category", "defaultVolumeMl", "abv", "icon", "price",
                "priceCurrency", "notes", "isArchived", "modifiedDate", "events",
            ]),
            "UserProfile": preserved([
                "id", "bodyWeightKg", "biologicalSex", "guidelineChoice", "weeklyGoalGrams",
                "unitSystem", "currency", "abvPrecisionPermille", "alcoholUnit", "hiddenTypesRaw",
                "templateLayoutRaw", "showsRecent", "modifiedDate",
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
        seededDescriptions: v7SeededDescriptions()
    )

    /// The template fields that `v6ToV7` drops.
    static let retiredTemplateFields: [String: PropertyDisposition] = ["colorHex": .dropped, "isFavorite": .dropped]

    /// What `v6ToV7` fills into the rows of an older store.
    static let drinkListFills: [String: [String: String]] = [
        "UserProfile": ["hiddenTypesRaw": "", "templateLayoutRaw": "ownSection", "showsRecent": "true"],
        "DrinkTemplate": ["price": "nil", "priceCurrency": "nil", "notes": "nil"],
    ]

    private static func v7SeededDescriptions() -> [String: [String: String]] {
        let d = MigrationPropertyCoverage.describeUnwrapped
        let p = V7Seed.records.profile, t = V7Seed.records.template
        var descriptions = v6SeededDescriptions()
        for name in retiredTemplateFields.keys { descriptions["DrinkTemplate"]?[name] = nil }
        descriptions["DrinkTemplate"]?["price"] = d(t.price)
        descriptions["DrinkTemplate"]?["priceCurrency"] = d(t.priceCurrency)
        descriptions["DrinkTemplate"]?["notes"] = d(t.notes)
        descriptions["UserProfile"]?["hiddenTypesRaw"] = d(p.hiddenTypesRaw)
        descriptions["UserProfile"]?["templateLayoutRaw"] = d(p.templateLayoutRaw)
        descriptions["UserProfile"]?["showsRecent"] = d(p.showsRecent)
        return descriptions
    }
}
