import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 0057: templates and the settings of the drink list in the backup file. Every value is synthetic.
@MainActor
struct TemplateTransferTests {

    /// Stored, because a context does not keep its container alive.
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    private static let date = Date(timeIntervalSince1970: 1_800_000_000)
    private static let later = date.addingTimeInterval(60)

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private static func template(
        _ name: String = "Lager", volumeMl: Double = 500, price: Double? = nil, currency: String? = nil,
        notes: String? = nil, isHidden: Bool = false
    ) -> DrinkTemplate {
        let template = DrinkTemplate(
            name: name, category: .beer, defaultVolumeMl: volumeMl, abv: 0.05, icon: "🍺", price: price,
            priceCurrency: currency, notes: notes, isArchived: isHidden
        )
        template.modifiedDate = date
        return template
    }

    /// Another version of a stored template.
    private static func version(of stored: DrinkTemplate, _ template: DrinkTemplate, at date: Date) -> DrinkTemplate {
        template.uuid = stored.uuid
        template.modifiedDate = date
        return template
    }

    private static func file(templates: [DrinkTemplate] = [], profile: UserProfile? = nil) throws -> Data {
        try BackupExport(events: [], templates: templates, profile: profile).encoded()
    }

    /// A file as the builds before this plan write it, or older ones with values in the two dropped fields.
    private static func oldFile(retired: String = "\"colorHex\" : \"\", \"isFavorite\" : false,") -> Data {
        Data("""
        {
          "events" : [ {
            "abv" : 0.05, "category" : "beer", "creationDate" : "2026-12-30T10:00:00Z", "icon" : "🍺",
            "modifiedDate" : "2026-12-30T10:00:00Z", "quantity" : 1, "timeZone" : "Europe\\/Berlin",
            "timestamp" : "2026-12-30T10:00:00Z", "uuid" : "00000000-0000-4000-8000-000000000001", "volumeMl" : 500
          } ],
          "exportedAt" : "2026-12-30T12:00:00Z",
          "profile" : {
            "abvPrecisionPermille" : 5, "alcoholUnit" : "grams", "biologicalSex" : "female", "bodyWeightKg" : 61,
            "currency" : "EUR", "guidelineChoice" : "de", "modifiedDate" : "2026-12-30T11:00:00Z",
            "unitSystem" : "metric", "weeklyGoalGrams" : 90
          },
          "templates" : [ {
            "abv" : 0.052, "category" : "beer", \(retired) "defaultVolumeMl" : 330, "icon" : "🍺",
            "isArchived" : true, "modifiedDate" : "2026-12-30T10:00:00Z", "name" : "House Lager",
            "uuid" : "00000000-0000-4000-9000-000000000001"
          } ],
          "version" : 2
        }
        """.utf8)
    }

    @discardableResult
    private func importFile(_ data: Data) throws -> ImportResult { try DataImporter().importData(data, into: context) }

    private func storedTemplate() throws -> DrinkTemplate {
        try #require(try context.fetch(FetchDescriptor<DrinkTemplate>()).first)
    }

    private func storedProfile() throws -> UserProfile {
        try #require(try context.fetch(FetchDescriptor<UserProfile>()).first)
    }

    private static func keys(_ data: Data, _ object: String) throws -> Set<String> {
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let value = (root[object] as? [[String: Any]])?.first ?? root[object] as? [String: Any]
        return try Set(#require(value).keys)
    }

    // MARK: - Round trip

    @Test func roundTrip_keepsPriceCurrencyNotesAndHidden() throws {
        let original = Self.template("Tyskie", price: 4.5, currency: "PLN", notes: "Bottle\nCold", isHidden: true)
        let data = try Self.file(templates: [original])
        #expect(try Self.keys(data, "templates").isDisjoint(with: ["colorHex", "isFavorite"]))

        let result = try importFile(data)

        #expect(result.templatesImported == 1)
        let stored = try storedTemplate()
        #expect(stored.uuid == original.uuid)
        #expect(stored.modifiedDate == Self.date)
        #expect(StoredTemplateValues(stored) == StoredTemplateValues(original))
    }

    @Test func roundTrip_keepsHiddenTypesLayoutAndRecent() throws {
        let original = UserProfile()
        original.hiddenTypesRaw = "wine, absinthe,cognac,wine"
        original.templateLayoutRaw = "byCategory"
        original.showsRecent = false

        try importFile(Self.file(profile: original))

        let stored = try storedProfile()
        #expect(stored.hiddenTypesRaw == "absinthe,cognac,wine", "The unknown type is kept")
        #expect(stored.templateLayout == .byCategory)
        #expect(!stored.showsRecent)
    }

    /// An empty list is a value: everything is shown again.
    @Test func emptyHiddenTypes_replaceTheStoredOnes() throws {
        let stored = UserProfile()
        stored.hiddenTypesRaw = "beer"
        stored.showsRecent = false
        context.insert(stored)
        try importFile(Self.file(profile: UserProfile()))
        #expect(stored.hiddenTypesRaw == "")
        #expect(stored.showsRecent)
    }

    /// A file of a later version. Kept, so that the later app finds its value again.
    @Test func unknownLayout_isStoredAsItIs_andReadsAsOwnSection() throws {
        let original = UserProfile()
        original.templateLayoutRaw = "grid"
        try importFile(Self.file(profile: original))
        #expect(try storedProfile().templateLayoutRaw == "grid")
        #expect(try storedProfile().templateLayout == .ownSection)
    }

    // MARK: - Older files

    @Test(arguments: [
        "\"colorHex\" : \"\", \"isFavorite\" : false,", "\"colorHex\" : \"#F5A623\", \"isFavorite\" : true,",
        "\"colorHex\" : \"#F5A623\",",
    ])
    func oldFile_withColorHexAndFavorite_imports(retired: String) throws {
        let result = try importFile(Self.oldFile(retired: retired))

        #expect(result.imported == 1)
        #expect(result.templatesImported == 1)
        #expect(result.failed + result.templatesFailed == 0)
        let stored = try storedTemplate()
        #expect(stored.uuid.uuidString == "00000000-0000-4000-9000-000000000001")
        #expect(StoredTemplateValues(stored) == StoredTemplateValues(
            name: "House Lager", category: .beer, defaultVolumeMl: 330, abv: 0.052, icon: "🍺", isArchived: true
        ))
    }

    @Test func fileWithoutColorHex_imports() throws {
        #expect(try importFile(Self.oldFile(retired: "")).templatesImported == 1)
        #expect(try storedTemplate().name == "House Lager")
        #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 1)
    }

    @Test func oldFile_withoutProfileFields_leavesTheCurrentSettings() throws {
        let stored = UserProfile()
        stored.hiddenTypesRaw = "absinthe,beer"
        stored.templateLayoutRaw = "byCategory"
        stored.showsRecent = false
        context.insert(stored)

        try importFile(Self.oldFile())

        #expect(stored.bodyWeightKg == 61, "The other fields are taken from the file")
        #expect(stored.hiddenTypesRaw == "absinthe,beer")
        #expect(stored.templateLayoutRaw == "byCategory")
        #expect(!stored.showsRecent)
    }

    @Test func oldFile_intoAnEmptyApp_getsTheDefaultSettings() throws {
        try importFile(Self.oldFile())
        #expect(try storedProfile().hiddenTypesRaw == "")
        #expect(try storedProfile().templateLayoutRaw == "ownSection")
        #expect(try storedProfile().showsRecent)
    }

    // MARK: - Last writer wins

    @Test func newerRecord_withoutPrice_clearsThePrice() throws {
        let stored = Self.template(price: 4, currency: "EUR", notes: "Pub")
        context.insert(stored)
        let newer = Self.version(of: stored, Self.template("Pils"), at: Self.later)
        #expect(try importFile(Self.file(templates: [newer])).templatesImported == 1)
        #expect(stored.name == "Pils")
        #expect(stored.price == nil)
        #expect(stored.priceCurrency == nil)
        #expect(stored.notes == nil)
    }

    @Test func olderRecord_changesNothing() throws {
        let stored = Self.template(price: 4, currency: "EUR")
        context.insert(stored)
        let older = Self.version(of: stored, Self.template("Old", price: 1, currency: "PLN"), at: Self.date.addingTimeInterval(-60))
        #expect(try importFile(Self.file(templates: [older])).templatesSkipped == 1)
        #expect(StoredTemplateValues(stored) == StoredTemplateValues(Self.template(price: 4, currency: "EUR")))
        #expect(stored.modifiedDate == Self.date)
    }

    @Test func recordWithoutADate_isAdded_butNeverReplacesAStoredTemplate() throws {
        let text = String(decoding: Self.oldFile(), as: UTF8.self)
        let file = Data(text.replacing(#""modifiedDate" : "2026-12-30T10:00:00Z", "name""#, with: #""name""#).utf8)
        #expect(try importFile(file).templatesImported == 1)
        try storedTemplate().name = "Renamed"
        #expect(try importFile(file).templatesSkipped == 1)
        #expect(try storedTemplate().name == "Renamed")
    }

    // MARK: - Unusable values

    @Test(arguments: [-5, 1e300])
    func unusablePrice_isDropped_theTemplateImports(price: Double) throws {
        #expect(try importFile(Self.file(templates: [Self.template(price: price, currency: "EUR")])).templatesImported == 1)
        #expect(try storedTemplate().name == "Lager")
        #expect(try storedTemplate().price == nil)
        #expect(try storedTemplate().priceCurrency == nil)
    }

    @Test func newerRecord_withUnusablePrice_keepsTheStoredPrice() throws {
        let stored = Self.template(price: 4, currency: "EUR")
        context.insert(stored)
        let newer = Self.version(of: stored, Self.template("Pils", price: -5, currency: "PLN"), at: Self.later)
        try importFile(Self.file(templates: [newer]))
        #expect(stored.name == "Pils")
        #expect(stored.price == 4)
        #expect(stored.priceCurrency == "EUR")
    }

    @Test func currencyWithoutAPrice_isNotKept() throws {
        try importFile(Self.file(templates: [Self.template(currency: "EUR")]))
        #expect(try storedTemplate().priceCurrency == nil)
    }

    @Test func importResult_countsTemplates() throws {
        let stored = Self.template()
        context.insert(stored)
        let result = try importFile(Self.file(templates: [
            Self.template("New"), Self.version(of: stored, Self.template("Old"), at: .distantPast),
            Self.template("Broken", volumeMl: 0),
        ]))
        #expect(result.templatesImported == 1)
        #expect(result.templatesSkipped == 1)
        #expect(result.templatesFailed == 1)
        #expect(result.imported + result.skipped + result.failed == 0, "Templates are no drinks")
        let names = try context.fetch(FetchDescriptor<DrinkTemplate>()).map(\.name)
        #expect(Set(names) == ["Lager", "New"])
    }

    @Test func isUsable_needsAKnownCategory_aVolumeAndAStrength() {
        func isUsable(_ change: (inout TemplateRecord) -> Void) -> Bool {
            var record = TemplateRecord(from: Self.template())
            change(&record)
            return record.isUsable
        }
        #expect(isUsable { _ in })
        #expect(isUsable { $0.price = -5 }, "Only the price is dropped")
        #expect(!isUsable { $0.category = "mead" })
        #expect(!isUsable { $0.defaultVolumeMl = 0 })
        #expect(!isUsable { $0.defaultVolumeMl = .infinity })
        #expect(!isUsable { $0.abv = 1.5 })
    }

    // MARK: - Export

    /// One such value would make `JSONEncoder` throw, and no drink would be in a file at all.
    @Test func export_leavesOutATemplateWithInfiniteVolume_andCountsIt() throws {
        let drinks = [330.0, 500].map { ConsumptionEvent(volumeMl: $0, abv: 0.05, category: .beer, icon: "🍺") }
        let broken = Self.template("Broken", volumeMl: .infinity)
        let alsoBroken = Self.template("Broken")
        alsoBroken.abv = .nan
        let export = BackupExport(events: drinks, templates: [broken, Self.template(), alsoBroken], profile: nil)

        #expect(export.leftOutCount == 2)
        let data = try export.encoded()
        let result = try importFile(data)
        #expect(result.imported == 2)
        #expect(result.templatesImported == 1)
        #expect(try storedTemplate().name == "Lager")
    }

    @Test(arguments: [Double.infinity, .nan])
    func export_dropsAnInfiniteTemplatePrice(price: Double) throws {
        let export = BackupExport(events: [], templates: [Self.template(price: price, currency: "EUR")], profile: nil)
        #expect(export.leftOutCount == 0)
        #expect(export.templates.map(\.price) == [nil])
        #expect(export.templates.map(\.priceCurrency) == [nil])
        #expect(try importFile(export.encoded()).templatesImported == 1)
    }
}
