import Foundation
import SwiftData
@testable import drinkpulse

// V3 and V4 registries (D-08). v3ToV4 is lightweight and only adds healthKitUUID, which
// a V3 source does not have; v4ToV5 drops UserProfile.dateOfBirth. Every other stored
// property is preserved. Seeded descriptions come from the most-populated record of
// each entity (the linked event, the template and the profile). The uuid properties
// are exempt and so not described: each seed draws them fresh.

extension VersionCoverage {
    static let v3 = VersionCoverage(
        name: "SchemaV3",
        identifier: "3.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV3.self) },
        dispositions: [
            "ConsumptionEvent": preserved([
                "uuid", "consumptionDate", "creationDate", "volumeMl", "abv", "quantity",
                "enteredUnit", "category", "icon", "template", "customName", "notes", "price",
                "priceCurrency", "modifiedDate",
            ]),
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
            MigrationFixtures.v3Seed, dateOfBirth: MigrationFixtures.legacyDateOfBirth,
            hasCreationDate: true, healthKitUUID: nil
        )
    )

    static let v4 = VersionCoverage(
        name: "SchemaV4",
        identifier: "4.0.0",
        makeSchema: { Schema(versionedSchema: SchemaV4.self) },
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
            MigrationFixtures.v4Seed.legacy, dateOfBirth: MigrationFixtures.v4Seed.dateOfBirth,
            hasCreationDate: true, healthKitUUID: MigrationFixtures.v4Seed.linkedHealthKitUUID
        )
    )

    /// Marks every listed property `.preserved`, then applies `other`.
    static func preserved(
        _ names: [String], plus other: [String: PropertyDisposition]
    ) -> [String: PropertyDisposition] {
        preserved(names).merging(other) { _, explicit in explicit }
    }

    /// Descriptions for a V2-V4 seed. `consumptionDate` (V3, V4) is `timestamp` in V2;
    /// `creationDate` exists from V3 and `healthKitUUID` from V4.
    static func legacySeededDescriptions(
        _ exp: LegacyExpectation, dateOfBirth: Date, hasCreationDate: Bool, healthKitUUID: UUID?
    ) -> [String: [String: String]] {
        let d = MigrationPropertyCoverage.describeUnwrapped
        let p = exp.profile, t = exp.template
        let e = exp.linked, v = e.values
        var event = [
            "volumeMl": d(v.volumeMl), "abv": d(v.abv), "quantity": d(v.quantity),
            "enteredUnit": d(v.enteredUnit), "category": d(v.category), "icon": d(v.icon),
            "customName": d(v.customName), "notes": d(v.notes), "price": d(v.price),
            "priceCurrency": d(v.priceCurrency), "modifiedDate": d(e.modifiedDate),
        ]
        if hasCreationDate {
            event["consumptionDate"] = d(e.consumptionDate)
            event["creationDate"] = d(e.creationDate)
        } else {
            event["timestamp"] = d(e.consumptionDate)
        }
        if let healthKitUUID { event["healthKitUUID"] = d(healthKitUUID) }
        return [
            "ConsumptionEvent": event,
            "DrinkTemplate": [
                "name": d(t.name), "category": d(t.category),
                "defaultVolumeMl": d(t.defaultVolumeMl), "abv": d(t.abv), "icon": d(t.icon),
                "colorHex": d(RetiredTemplateSeed.colorHex), "isFavorite": d(RetiredTemplateSeed.isFavorite),
                "isArchived": d(t.isArchived), "modifiedDate": d(exp.templateModifiedDate),
            ],
            "UserProfile": [
                "bodyWeightKg": d(p.bodyWeightKg), "biologicalSex": d(p.biologicalSex),
                "dateOfBirth": d(dateOfBirth), "guidelineChoice": d(p.guidelineChoice),
                "weeklyGoalGrams": d(p.weeklyGoalGrams), "unitSystem": d(p.unitSystem),
                "currency": d(p.currency), "abvPrecisionPermille": d(p.abvPrecisionPermille),
                "alcoholUnit": d(p.alcoholUnit), "modifiedDate": d(exp.profileModifiedDate),
            ],
        ]
    }
}

extension V4Expectation {
    /// The V2/V3-shaped part of the V4 seed.
    var legacy: LegacyExpectation {
        LegacyExpectation(
            profile: profile, profileModifiedDate: profileModifiedDate, template: template,
            templateUUID: templateUUID, templateModifiedDate: templateModifiedDate,
            linked: linked, plain: plain
        )
    }
}
