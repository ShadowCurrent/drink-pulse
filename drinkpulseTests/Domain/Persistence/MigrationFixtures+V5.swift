import Foundation
import SwiftData
@testable import drinkpulse

// V5 seed (FOUND-04, D-06). Every seeded attribute of the linked event, the template
// and the profile differs from its schema default, so the D-08 guard can tell a
// migrated value from a default one. The plain event keeps every optional nil.
// Every value is synthetic.

struct V5Expectation {
    let profile: StoredProfileValues
    let profileModifiedDate: Date
    let template: StoredTemplateValues
    let templateUUID: UUID
    let templateModifiedDate: Date
    let linked: LegacyEventExpectation
    let plain: LegacyEventExpectation
    /// Set on the linked event only; the plain event keeps nil.
    let linkedHealthKitUUID: UUID
}

/// The V5 seed values. Nonisolated so the coverage registry can describe them.
enum V5Seed {
    static let profile = StoredProfileValues(
        bodyWeightKg: 64.5, biologicalSex: .female, guidelineChoice: .au,
        weeklyGoalGrams: 120, unitSystem: .imperial, currency: "AUD",
        abvPrecisionPermille: 1, alcoholUnit: .grams
    )
    static let profileModifiedDate = Date(timeIntervalSince1970: 2_100_700)

    static let template = StoredTemplateValues(
        name: "Riesling", category: .wine, defaultVolumeMl: 150, abv: 0.11,
        icon: "wineglass.fill", isArchived: true
    )
    static let templateUUID = UUID()
    static let templateModifiedDate = Date(timeIntervalSince1970: 2_100_600)

    static let linked = LegacyEventExpectation(
        uuid: UUID(),
        consumptionDate: Date(timeIntervalSince1970: 2_100_000),
        creationDate: Date(timeIntervalSince1970: 2_098_200),
        modifiedDate: Date(timeIntervalSince1970: 2_100_500),
        values: EventValues(
            volumeMl: 175, abv: 0.12, quantity: 2, enteredUnit: .imperial, category: .wine,
            icon: "🍷", customName: "Glass", notes: "Dinner", price: 7.5, priceCurrency: "AUD"
        )
    )
    static let linkedHealthKitUUID = UUID()

    static let plain = LegacyEventExpectation(
        uuid: UUID(),
        consumptionDate: Date(timeIntervalSince1970: 2_100_060),
        creationDate: Date(timeIntervalSince1970: 2_100_060),
        modifiedDate: Date(timeIntervalSince1970: 2_100_560),
        values: EventValues(
            volumeMl: 330, abv: 0.045, quantity: 1, enteredUnit: nil, category: .cider,
            icon: "🍎", customName: nil, notes: nil, price: nil, priceCurrency: nil
        )
    )

    static var expectation: V5Expectation {
        V5Expectation(
            profile: profile, profileModifiedDate: profileModifiedDate,
            template: template, templateUUID: templateUUID,
            templateModifiedDate: templateModifiedDate,
            linked: linked, plain: plain, linkedHealthKitUUID: linkedHealthKitUUID
        )
    }
}

extension MigrationFixtures {

    /// Seeds one profile, one template and two events through `SchemaV5`, then releases
    /// the container so the store file is closed when the caller reopens it.
    static func seedV5Store(at url: URL) throws -> V5Expectation {
        let exp = V5Seed.expectation
        let schema = Schema(versionedSchema: SchemaV5.self)
        let container = try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, url: url)]
        )
        let context = container.mainContext

        let profile = SchemaV5.UserProfile()
        let p = exp.profile
        profile.bodyWeightKg = p.bodyWeightKg
        profile.biologicalSex = p.biologicalSex
        profile.guidelineChoice = p.guidelineChoice
        profile.weeklyGoalGrams = p.weeklyGoalGrams
        profile.unitSystem = p.unitSystem
        profile.currency = p.currency
        profile.abvPrecisionPermille = p.abvPrecisionPermille
        profile.alcoholUnit = p.alcoholUnit
        profile.modifiedDate = exp.profileModifiedDate

        let template = SchemaV5.DrinkTemplate()
        let t = exp.template
        template.uuid = exp.templateUUID
        template.name = t.name
        template.category = t.category
        template.defaultVolumeMl = t.defaultVolumeMl
        template.abv = t.abv
        template.icon = t.icon
        template.colorHex = RetiredTemplateSeed.colorHex
        template.isFavorite = RetiredTemplateSeed.isFavorite
        template.isArchived = t.isArchived
        template.modifiedDate = exp.templateModifiedDate

        func makeEvent(_ e: LegacyEventExpectation, linkedTo: SchemaV5.DrinkTemplate?,
                       healthKitUUID: UUID?) -> SchemaV5.ConsumptionEvent {
            let event = SchemaV5.ConsumptionEvent()
            event.uuid = e.uuid
            event.consumptionDate = e.consumptionDate
            event.creationDate = e.creationDate
            event.volumeMl = e.values.volumeMl
            event.abv = e.values.abv
            event.quantity = e.values.quantity
            event.enteredUnit = e.values.enteredUnit
            event.category = e.values.category
            event.icon = e.values.icon
            event.template = linkedTo
            event.customName = e.values.customName
            event.notes = e.values.notes
            event.price = e.values.price
            event.priceCurrency = e.values.priceCurrency
            event.modifiedDate = e.modifiedDate
            event.healthKitUUID = healthKitUUID
            return event
        }

        context.insert(profile)
        context.insert(template)
        context.insert(makeEvent(exp.linked, linkedTo: template, healthKitUUID: exp.linkedHealthKitUUID))
        context.insert(makeEvent(exp.plain, linkedTo: nil, healthKitUUID: nil))
        try context.save()
        return exp
    }
}
