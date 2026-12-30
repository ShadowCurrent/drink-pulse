import Foundation
import SwiftData
@testable import drinkpulse

// V1 and V2 registries (D-08). v1ToV2 drops the V1 event `name` (ADR-0010) and adds
// uuid and modifiedDate, which a V1 source does not have; the event `timestamp` becomes
// `consumptionDate` in SchemaV3 (`@Attribute(originalName: "timestamp")`); v4ToV5 drops
// UserProfile.dateOfBirth. Every other stored property is preserved. Values a stage
// backfills are asserted on the live side, not exempted here.

extension VersionCoverage {
    static let v1 = VersionCoverage(
        name: "SchemaV1",
        identifier: "1.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV1.self) },
        dispositions: [
            "ConsumptionEvent": preserved([
                "volumeMl", "abv", "quantity", "enteredUnit", "category", "icon", "template",
                "customName", "notes", "price", "priceCurrency",
            ], plus: ["timestamp": .renamed(to: "consumptionDate"), "name": .dropped]),
            "DrinkTemplate": preserved([
                "name", "category", "defaultVolumeMl", "abv", "icon",
                "isArchived", "events",
            ], plus: retiredTemplateFields),
            "UserProfile": preserved([
                "id", "bodyWeightKg", "biologicalSex", "guidelineChoice", "weeklyGoalGrams",
                "unitSystem", "currency", "abvPrecisionPermille", "alcoholUnit",
            ], plus: ["dateOfBirth": .dropped]),
        ],
        // SchemaV1 has no uuid property, so the id is the only exemption.
        nonDefaultExemptions: [
            NonDefaultExemption(
                property: "UserProfile.id",
                because: "fixed singleton id; equals its default by design"
            ),
        ],
        seededDescriptions: v1SeededDescriptions()
    )

    static let v2 = VersionCoverage(
        name: "SchemaV2",
        identifier: "2.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV2.self) },
        dispositions: [
            "ConsumptionEvent": preserved([
                "uuid", "volumeMl", "abv", "quantity", "enteredUnit", "category", "icon",
                "template", "customName", "notes", "price", "priceCurrency", "modifiedDate",
            ], plus: ["timestamp": .renamed(to: "consumptionDate")]),
            "DrinkTemplate": preserved([
                "uuid", "name", "category", "defaultVolumeMl", "abv", "icon",
                "isArchived", "modifiedDate", "events",
            ], plus: retiredTemplateFields),
            "UserProfile": preserved([
                "id", "bodyWeightKg", "biologicalSex", "guidelineChoice", "weeklyGoalGrams",
                "unitSystem", "currency", "abvPrecisionPermille", "alcoholUnit", "modifiedDate",
            ], plus: ["dateOfBirth": .dropped]),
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
        seededDescriptions: legacySeededDescriptions(
            MigrationFixtures.v2Seed, dateOfBirth: MigrationFixtures.legacyDateOfBirth,
            hasCreationDate: false, healthKitUUID: nil
        )
    )

    /// Descriptions of the V1 seed: the template, the profile and event A (linked, every
    /// optional set).
    private static func v1SeededDescriptions() -> [String: [String: String]] {
        let d = MigrationPropertyCoverage.describeUnwrapped
        let p = MigrationFixtures.v1ProfileValues, t = MigrationFixtures.v1TemplateValues
        let v = MigrationFixtures.v1EventAValues
        return [
            "ConsumptionEvent": [
                "timestamp": d(MigrationFixtures.v1TimestampA), "volumeMl": d(v.volumeMl),
                "abv": d(v.abv), "quantity": d(v.quantity), "enteredUnit": d(v.enteredUnit),
                "name": d(MigrationFixtures.v1EventName), "category": d(v.category),
                "icon": d(v.icon), "customName": d(v.customName), "notes": d(v.notes),
                "price": d(v.price), "priceCurrency": d(v.priceCurrency),
            ],
            "DrinkTemplate": [
                "name": d(t.name), "category": d(t.category),
                "defaultVolumeMl": d(t.defaultVolumeMl), "abv": d(t.abv), "icon": d(t.icon),
                "colorHex": d(RetiredTemplateSeed.colorHex), "isFavorite": d(RetiredTemplateSeed.isFavorite),
                "isArchived": d(t.isArchived),
            ],
            "UserProfile": [
                "bodyWeightKg": d(p.bodyWeightKg), "biologicalSex": d(p.biologicalSex),
                "dateOfBirth": d(MigrationFixtures.v1DateOfBirth),
                "guidelineChoice": d(p.guidelineChoice), "weeklyGoalGrams": d(p.weeklyGoalGrams),
                "unitSystem": d(p.unitSystem), "currency": d(p.currency),
                "abvPrecisionPermille": d(p.abvPrecisionPermille), "alcoholUnit": d(p.alcoholUnit),
            ],
        ]
    }
}
