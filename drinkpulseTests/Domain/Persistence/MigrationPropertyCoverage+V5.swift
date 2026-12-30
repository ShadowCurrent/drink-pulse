import Foundation
import SwiftData
@testable import drinkpulse

// V5 registry (D-08). v5ToV6 is lightweight: every stored property is preserved, and the
// time zone, which a V5 source does not have, is filled with its default. What v6ToV7 drops and
// fills is in the V7 registry. Seeded
// descriptions come from V5Seed (the linked event, the template and the profile, i.e. the
// most-populated record of each entity).

extension VersionCoverage {
    static let v5 = VersionCoverage(
        name: "SchemaV5",
        identifier: "5.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV5.self) },
        dispositions: [
            "ConsumptionEvent": preserved([
                "uuid", "consumptionDate", "creationDate", "volumeMl", "abv", "quantity",
                "enteredUnit", "category", "icon", "template", "customName", "notes", "price",
                "priceCurrency", "modifiedDate", "healthKitUUID",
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
        seededDescriptions: v5SeededDescriptions(),
        filledDescriptions: drinkListFills.merging(["ConsumptionEvent": ["timeZoneIdentifier": "Europe/Berlin"]]) { $1 }
    )

    /// Marks every listed property `.preserved`.
    static func preserved(_ names: [String]) -> [String: PropertyDisposition] {
        Dictionary(uniqueKeysWithValues: names.map { ($0, PropertyDisposition.preserved) })
    }

    static func v5SeededDescriptions() -> [String: [String: String]] {
        let d = MigrationPropertyCoverage.describeUnwrapped
        let p = V5Seed.profile, t = V5Seed.template
        let e = V5Seed.linked, v = e.values
        return [
            "ConsumptionEvent": [
                "uuid": d(e.uuid), "consumptionDate": d(e.consumptionDate),
                "creationDate": d(e.creationDate), "volumeMl": d(v.volumeMl), "abv": d(v.abv),
                "quantity": d(v.quantity), "enteredUnit": d(v.enteredUnit),
                "category": d(v.category), "icon": d(v.icon), "customName": d(v.customName),
                "notes": d(v.notes), "price": d(v.price), "priceCurrency": d(v.priceCurrency),
                "modifiedDate": d(e.modifiedDate), "healthKitUUID": d(V5Seed.linkedHealthKitUUID),
            ],
            "DrinkTemplate": [
                "uuid": d(V5Seed.templateUUID), "name": d(t.name), "category": d(t.category),
                "defaultVolumeMl": d(t.defaultVolumeMl), "abv": d(t.abv), "icon": d(t.icon),
                "colorHex": d(RetiredTemplateSeed.colorHex), "isFavorite": d(RetiredTemplateSeed.isFavorite),
                "isArchived": d(t.isArchived), "modifiedDate": d(V5Seed.templateModifiedDate),
            ],
            "UserProfile": [
                "id": d("singleton"), "bodyWeightKg": d(p.bodyWeightKg),
                "biologicalSex": d(p.biologicalSex), "guidelineChoice": d(p.guidelineChoice),
                "weeklyGoalGrams": d(p.weeklyGoalGrams), "unitSystem": d(p.unitSystem),
                "currency": d(p.currency), "abvPrecisionPermille": d(p.abvPrecisionPermille),
                "alcoholUnit": d(p.alcoholUnit), "modifiedDate": d(V5Seed.profileModifiedDate),
            ],
        ]
    }
}
