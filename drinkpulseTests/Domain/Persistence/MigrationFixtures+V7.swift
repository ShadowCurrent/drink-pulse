import Foundation
import SwiftData
@testable import drinkpulse

// V7 seed (plan 0057): the V6 records, with a value that is not the default in every new field of
// the profile and the template. Every value is synthetic.

enum V7Seed {
    static let records: V5Expectation = {
        let v6 = V6Seed.records
        var profile = v6.profile
        profile.hiddenTypesRaw = "beer,wine"
        profile.templateLayoutRaw = "byCategory"
        profile.showsRecent = false
        var template = v6.template
        template.price = 4.5
        template.priceCurrency = "EUR"
        template.notes = "Bottle"
        return V5Expectation(
            profile: profile, profileModifiedDate: v6.profileModifiedDate,
            template: template, templateUUID: v6.templateUUID, templateModifiedDate: v6.templateModifiedDate,
            linked: v6.linked, plain: v6.plain, linkedHealthKitUUID: v6.linkedHealthKitUUID
        )
    }()
}

extension MigrationFixtures {

    /// Seeds one profile, one template and two events through `SchemaV7`, then releases the container.
    ///
    /// `SchemaV7` points at the live classes. When a later version freezes it, this seed moves to the
    /// snapshot types (init() + assignment, like `seedV6Store`).
    static func seedV7Store(at url: URL) throws -> V5Expectation {
        let exp = V7Seed.records
        let schema = Schema(versionedSchema: SchemaV7.self)
        let container = try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, url: url)]
        )
        let context = container.mainContext

        let p = exp.profile
        let profile = UserProfile(
            bodyWeightKg: p.bodyWeightKg, biologicalSex: p.biologicalSex,
            guidelineChoice: p.guidelineChoice, weeklyGoalGrams: p.weeklyGoalGrams,
            unitSystem: p.unitSystem, currency: p.currency,
            abvPrecisionPermille: p.abvPrecisionPermille, alcoholUnit: p.alcoholUnit
        )
        profile.hiddenTypesRaw = p.hiddenTypesRaw
        profile.templateLayoutRaw = p.templateLayoutRaw
        profile.showsRecent = p.showsRecent
        profile.modifiedDate = exp.profileModifiedDate

        let t = exp.template
        let template = DrinkTemplate(
            name: t.name, category: t.category, defaultVolumeMl: t.defaultVolumeMl, abv: t.abv, icon: t.icon,
            price: t.price, priceCurrency: t.priceCurrency, notes: t.notes, isArchived: t.isArchived
        )
        template.uuid = exp.templateUUID
        template.modifiedDate = exp.templateModifiedDate

        context.insert(profile)
        context.insert(template)
        context.insert(v7Event(
            exp.linked, template: template, healthKitUUID: exp.linkedHealthKitUUID, timeZone: V6Seed.linkedTimeZone
        ))
        context.insert(v7Event(exp.plain, template: nil, healthKitUUID: nil, timeZone: nil))
        try context.save()
        return exp
    }

    private static func v7Event(
        _ e: LegacyEventExpectation, template: DrinkTemplate?, healthKitUUID: UUID?, timeZone: String?
    ) -> ConsumptionEvent {
        let v = e.values
        let event = ConsumptionEvent(
            consumptionDate: e.consumptionDate, volumeMl: v.volumeMl, abv: v.abv,
            quantity: v.quantity, enteredUnit: v.enteredUnit, category: v.category, icon: v.icon,
            template: template, customName: v.customName, notes: v.notes, price: v.price,
            priceCurrency: v.priceCurrency, creationDate: e.creationDate, timeZoneIdentifier: timeZone
        )
        event.uuid = e.uuid
        event.modifiedDate = e.modifiedDate
        event.healthKitUUID = healthKitUUID
        return event
    }
}
