import Foundation
import SwiftData
@testable import drinkpulse

// V6 seed (plan 0055): the V5 records plus the time zone of each drink. The linked event has a zone
// that is not the property default; the plain event keeps nil. Every value is synthetic.

enum V6Seed {
    static let records = V5Seed.expectation
    static let linkedTimeZone = "Asia/Tokyo"
}

extension MigrationFixtures {

    /// Seeds one profile, one template and two events through `SchemaV6`, then releases the container.
    ///
    /// `SchemaV6` points at the live classes. When a later version freezes it, this seed moves to the
    /// snapshot types (init() + assignment, like `seedV5Store`).
    static func seedV6Store(at url: URL) throws -> V5Expectation {
        let exp = V6Seed.records
        let schema = Schema(versionedSchema: SchemaV6.self)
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
        profile.modifiedDate = exp.profileModifiedDate

        let t = exp.template
        let template = DrinkTemplate(
            name: t.name, category: t.category, defaultVolumeMl: t.defaultVolumeMl, abv: t.abv,
            icon: t.icon, colorHex: t.colorHex, isFavorite: t.isFavorite, isArchived: t.isArchived
        )
        template.uuid = exp.templateUUID
        template.modifiedDate = exp.templateModifiedDate

        context.insert(profile)
        context.insert(template)
        context.insert(v6Event(
            exp.linked, template: template, healthKitUUID: exp.linkedHealthKitUUID, timeZone: V6Seed.linkedTimeZone
        ))
        context.insert(v6Event(exp.plain, template: nil, healthKitUUID: nil, timeZone: nil))
        try context.save()
        return exp
    }

    private static func v6Event(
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
