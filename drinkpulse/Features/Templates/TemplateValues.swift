import Foundation
import SwiftData

/// A template as a value. Views, routes and drafts hold this and never the model, which could be
/// deleted under them.
struct TemplateValues: Hashable, Identifiable {
    let uuid: UUID
    let name: String
    let category: DrinkCategory
    let icon: String
    let volumeMl: Double
    let abv: Double
    let price: Double?
    let priceCurrency: String?
    let notes: String?
    let isHidden: Bool

    var id: UUID { uuid }

    var identity: DrinkIdentity {
        DrinkIdentity(category: category, volumeMl: volumeMl, abv: abv, name: name)
    }

    /// The name, or the type's name when it is blank, which only an import can cause.
    var displayName: String {
        DrinkIdentity.trimmedName(name) ?? DrinkTypePreset.preset(for: category).name
    }

    /// The values of a query result, in its order. Always read a query result through this: a view can be
    /// rendered after a delete and before its `@Query` has the new result, and `init` traps on a template
    /// that is removed. A template whose delete is not saved yet is left out too (`isDeleted`).
    static func all(_ templates: [DrinkTemplate]) -> [TemplateValues] {
        templates.filter { !$0.isRemoved && !$0.isDeleted }.map(TemplateValues.init)
    }

    /// Only for a template that is known to exist, such as a fresh fetch. For a query result use `all`.
    init(_ template: DrinkTemplate) {
        uuid = template.uuid
        name = template.name
        category = template.category
        icon = template.icon
        volumeMl = template.defaultVolumeMl
        abv = template.abv
        price = template.price
        priceCurrency = template.priceCurrency
        notes = template.notes
        isHidden = template.isArchived
    }

    /// By `displayName` as the Finder sorts. The id decides between equal names, so rows never swap.
    static func sorted(_ templates: [TemplateValues]) -> [TemplateValues] {
        templates.sorted { first, second in
            switch first.displayName.localizedStandardCompare(second.displayName) {
            case .orderedAscending: true
            case .orderedDescending: false
            case .orderedSame: first.uuid.uuidString < second.uuid.uuidString
            }
        }
    }
}

extension RecentDrink {
    /// For `RecentDrinkRow`, which shows the type's name when there is no name.
    init(_ template: TemplateValues) {
        self.init(
            category: template.category, icon: template.icon, volumeMl: template.volumeMl, abv: template.abv,
            customName: DrinkIdentity.trimmedName(template.name)
        )
    }
}
