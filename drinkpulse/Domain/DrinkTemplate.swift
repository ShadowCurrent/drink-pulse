import Foundation
import SwiftData

@Model
final class DrinkTemplate {
    var uuid: UUID = UUID()

    var name: String = ""
    var category: DrinkCategory = DrinkCategory.beer
    var defaultVolumeMl: Double = 0
    var abv: Double = 0
    var icon: String = ""
    /// Filled in for every drink logged from the template; nil leaves the field empty.
    var price: Double?
    var priceCurrency: String?
    var notes: String?
    /// The template is hidden in Add Drink.
    var isArchived: Bool = false

    var modifiedDate: Date = Date(timeIntervalSince1970: 0)

    /// Optional because CloudKit requires it of every relationship.
    @Relationship(deleteRule: .nullify, inverse: \ConsumptionEvent.template)
    var events: [ConsumptionEvent]? = []

    init(
        name: String,
        category: DrinkCategory,
        defaultVolumeMl: Double,
        abv: Double,
        icon: String,
        price: Double? = nil,
        priceCurrency: String? = nil,
        notes: String? = nil,
        isArchived: Bool = false
    ) {
        self.uuid = UUID()
        self.name = name
        self.category = category
        self.defaultVolumeMl = defaultVolumeMl
        self.abv = abv
        self.icon = icon
        self.price = price
        self.priceCurrency = priceCurrency
        self.notes = notes
        self.isArchived = isArchived
        self.modifiedDate = .now
    }

    func touch() {
        modifiedDate = .now
    }
}

extension DrinkTemplate {
    static var previewBeer: DrinkTemplate {
        DrinkTemplate(name: "Lager", category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺")
    }
    static var previewWine: DrinkTemplate {
        DrinkTemplate(name: "Red Wine", category: .wine, defaultVolumeMl: 150, abv: 0.135, icon: "🍷")
    }
    static var previewSpirits: DrinkTemplate {
        DrinkTemplate(name: "Whisky", category: .spirits, defaultVolumeMl: 40, abv: 0.40, icon: "🥃")
    }
}
