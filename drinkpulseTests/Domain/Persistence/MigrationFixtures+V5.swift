import Foundation
import SwiftData
@testable import drinkpulse

// V5 seed (FOUND-04, D-06). Every seeded attribute of the linked event, the template
// and the profile differs from its schema default, so the D-08 guard can tell a
// migrated value from a default one. The plain event keeps every optional nil.
// Every value is synthetic.

struct V5Expectation {
    let profile: ProfileValues
    let profileModifiedDate: Date
    let template: TemplateValues
    let templateUUID: UUID
    let templateModifiedDate: Date
    let linked: LegacyEventExpectation
    let plain: LegacyEventExpectation
    /// Set on the linked event only; the plain event keeps nil.
    let linkedHealthKitUUID: UUID
}

/// The V5 seed values. Nonisolated so the coverage registry can describe them.
enum V5Seed {
    static let profile = ProfileValues(
        bodyWeightKg: 64.5, biologicalSex: .female, guidelineChoice: .au,
        weeklyGoalGrams: 120, unitSystem: .imperial, currency: "AUD",
        abvPrecisionPermille: 1, alcoholUnit: .grams
    )
    static let profileModifiedDate = Date(timeIntervalSince1970: 2_100_700)

    static let template = TemplateValues(
        name: "Riesling", category: .wine, defaultVolumeMl: 150, abv: 0.11,
        icon: "wineglass.fill", colorHex: "#C9B037", isFavorite: true, isArchived: true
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

        // SchemaV5 points at the live classes today; Phase 17 retargets this seed to the
        // frozen SchemaV5 snapshot types (init() + assignment, like seedV4Store).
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
        context.insert(v5Event(exp.linked, template: template, healthKitUUID: exp.linkedHealthKitUUID))
        context.insert(v5Event(exp.plain, template: nil, healthKitUUID: nil))
        try context.save()
        return exp
    }

    private static func v5Event(
        _ e: LegacyEventExpectation, template: DrinkTemplate?, healthKitUUID: UUID?
    ) -> ConsumptionEvent {
        let v = e.values
        let event = ConsumptionEvent(
            consumptionDate: e.consumptionDate, volumeMl: v.volumeMl, abv: v.abv,
            quantity: v.quantity, enteredUnit: v.enteredUnit, category: v.category, icon: v.icon,
            template: template, customName: v.customName, notes: v.notes, price: v.price,
            priceCurrency: v.priceCurrency, creationDate: e.creationDate
        )
        event.uuid = e.uuid
        event.modifiedDate = e.modifiedDate
        event.healthKitUUID = healthKitUUID
        return event
    }
}
