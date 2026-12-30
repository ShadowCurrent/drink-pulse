import Foundation
import SwiftData
@testable import drinkpulse

// V6 seed (plan 0055): the V5 records plus the time zone of each drink. The linked event has a zone
// that is not the property default; the plain event keeps nil. Every value is synthetic.

enum V6Seed {
    static let records = V5Seed.expectation
    static let linkedTimeZone = "Asia/Tokyo"
}

/// Every link between drinks and templates of a store, read from both sides.
struct TemplateLinks: Equatable {
    var drinks: [UUID: UUID?] = [:]
    var templateDrinks: [UUID: Set<UUID>] = [:]

    static let v6Seed = TemplateLinks(
        drinks: [V6Seed.records.linked.uuid: V6Seed.records.templateUUID, V6Seed.records.plain.uuid: nil],
        templateDrinks: [V6Seed.records.templateUUID: [V6Seed.records.linked.uuid]]
    )

    @MainActor static func read(_ context: ModelContext) throws -> TemplateLinks {
        var links = TemplateLinks()
        for drink in try context.fetch(FetchDescriptor<ConsumptionEvent>()) {
            links.drinks.updateValue(drink.template?.uuid, forKey: drink.uuid)
        }
        for template in try context.fetch(FetchDescriptor<DrinkTemplate>()) {
            links.templateDrinks[template.uuid] = Set((template.events ?? []).map(\.uuid))
        }
        return links
    }
}

extension MigrationFixtures {

    /// Seeds one profile, one template and two events through `SchemaV6`, then releases
    /// the container so the store file is closed when the caller reopens it. A versioned schema
    /// stamps 6.0.0 on the file; production passes `Schema(SchemaV6.models)`, which stamps 1.0.0.
    static func seedV6Store(
        at url: URL, schema: Schema = Schema(versionedSchema: SchemaV6.self)
    ) throws -> V5Expectation {
        let exp = V6Seed.records
        let container = try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, url: url)]
        )
        let context = container.mainContext

        let profile = SchemaV6.UserProfile()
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

        let template = SchemaV6.DrinkTemplate()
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

        context.insert(profile)
        context.insert(template)
        context.insert(v6Event(
            exp.linked, template: template, healthKitUUID: exp.linkedHealthKitUUID, timeZone: V6Seed.linkedTimeZone
        ))
        context.insert(v6Event(exp.plain, template: nil, healthKitUUID: nil, timeZone: nil))
        try context.save()
        return exp
    }

    /// Three templates and 40 drinks linked to them in turn.
    static func seedV6StoreWithManyLinks(at url: URL) throws -> TemplateLinks {
        let schema = Schema(versionedSchema: SchemaV6.self)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        let context = container.mainContext
        let templates = (0..<3).map { index in
            let template = SchemaV6.DrinkTemplate()
            template.uuid = UUID()
            template.name = "Template \(index)"
            context.insert(template)
            return template
        }
        var links = TemplateLinks()
        for index in 0..<40 {
            let template = templates[index % templates.count]
            let drink = SchemaV6.ConsumptionEvent()
            drink.uuid = UUID()
            drink.consumptionDate = Date(timeIntervalSince1970: 1_900_000 + Double(index) * 60)
            drink.modifiedDate = drink.consumptionDate
            context.insert(drink)
            drink.template = template
            links.drinks[drink.uuid] = template.uuid
            links.templateDrinks[template.uuid, default: []].insert(drink.uuid)
        }
        try context.save()
        return links
    }

    private static func v6Event(
        _ e: LegacyEventExpectation, template: SchemaV6.DrinkTemplate?, healthKitUUID: UUID?, timeZone: String?
    ) -> SchemaV6.ConsumptionEvent {
        let event = SchemaV6.ConsumptionEvent()
        event.uuid = e.uuid
        event.consumptionDate = e.consumptionDate
        event.creationDate = e.creationDate
        event.volumeMl = e.values.volumeMl
        event.abv = e.values.abv
        event.quantity = e.values.quantity
        event.enteredUnit = e.values.enteredUnit
        event.category = e.values.category
        event.icon = e.values.icon
        event.template = template
        event.customName = e.values.customName
        event.notes = e.values.notes
        event.price = e.values.price
        event.priceCurrency = e.values.priceCurrency
        event.modifiedDate = e.modifiedDate
        event.healthKitUUID = healthKitUUID
        event.timeZoneIdentifier = timeZone
        return event
    }
}
