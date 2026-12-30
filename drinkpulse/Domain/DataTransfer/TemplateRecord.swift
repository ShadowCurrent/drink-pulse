import Foundation

/// Template part of an export bundle. Files of builds before `SchemaV7` also carry `colorHex` and
/// `isFavorite`; the decoder ignores keys it does not know, so those files import unchanged.
nonisolated struct TemplateRecord: Codable {
    var uuid: UUID?
    var name: String
    var category: String
    var defaultVolumeMl: Double
    var abv: Double
    var icon: String
    var price: Double?
    var priceCurrency: String?
    var notes: String?
    var isArchived: Bool
    var modifiedDate: Date?

    private enum CodingKeys: String, CodingKey {
        case uuid, name, category, defaultVolumeMl, abv, icon
        case price, priceCurrency, notes, isArchived, modifiedDate
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        uuid            = try c.decodeIfPresent(UUID.self, forKey: .uuid)
        name            = try c.decode(String.self, forKey: .name)
        category        = try c.decode(String.self, forKey: .category)
        defaultVolumeMl = try c.decode(Double.self, forKey: .defaultVolumeMl)
        abv             = try c.decode(Double.self, forKey: .abv)
        icon            = try c.decode(String.self, forKey: .icon)
        price           = try c.decodeIfPresent(Double.self, forKey: .price)
        priceCurrency   = try c.decodeIfPresent(String.self, forKey: .priceCurrency)
        notes           = try c.decodeIfPresent(String.self, forKey: .notes)
        isArchived      = try c.decodeIfPresent(Bool.self, forKey: .isArchived) ?? false
        modifiedDate    = try c.decodeIfPresent(Date.self, forKey: .modifiedDate)
    }
}

extension TemplateRecord {
    /// Known category, valid volume and strength: the one check of the import and of the restore.
    nonisolated var isUsable: Bool {
        DrinkCategory(rawValue: category) != nil && ImportValidation.isValidVolume(defaultVolumeMl)
            && ImportValidation.isValidStrength(abv)
    }

    nonisolated init(from template: DrinkTemplate) {
        uuid            = template.uuid
        name            = template.name
        category        = template.category.rawValue
        defaultVolumeMl = template.defaultVolumeMl
        abv             = template.abv
        icon            = template.icon
        price           = template.price
        priceCurrency   = template.priceCurrency
        notes           = template.notes
        isArchived      = template.isArchived
        modifiedDate    = template.modifiedDate
    }

    /// A price outside `PriceLimits` leaves the template's current one, as for drinks. No price is a
    /// value: it clears the current one, and a currency alone means nothing.
    @MainActor
    func apply(category: DrinkCategory, to template: DrinkTemplate) {
        template.name = name
        template.category = category
        template.defaultVolumeMl = defaultVolumeMl
        template.abv = abv
        template.icon = icon
        if !PriceLimits.isUnusable(price) {
            template.price = price
            template.priceCurrency = price == nil ? nil : priceCurrency
        }
        template.notes = notes
        template.isArchived = isArchived
        template.modifiedDate = modifiedDate ?? .now
    }
}

extension DrinkTemplate {
    /// A new template with the values of a record, for the import and the restore.
    @MainActor
    convenience init(from record: TemplateRecord, category: DrinkCategory) {
        self.init(
            name: record.name, category: category, defaultVolumeMl: record.defaultVolumeMl, abv: record.abv,
            icon: record.icon
        )
        if let uuid = record.uuid { self.uuid = uuid }
        record.apply(category: category, to: self)
    }
}
