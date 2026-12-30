import Foundation
import SwiftData
import Testing
@testable import drinkpulse

@MainActor
struct TemplateActionsTests {

    private struct SaveError: Error {}

    private let container: ModelContainer
    private let longAgo = Date(timeIntervalSince1970: 1_000_000)
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func content(_ name: String = "Porter") -> TemplateContent {
        TemplateContent(name: name, category: .beer, icon: "🍻", volumeMl: 345, abv: 0.0537,
                        price: 4.5, priceCurrency: "EUR", notes: "Cold", isHidden: false)
    }

    /// A saved template, last changed long ago, with one drink logged from it.
    private func seed(name: String = "House Lager", isHidden: Bool = false) throws -> (DrinkTemplate, ConsumptionEvent) {
        let template = DrinkTemplate(
            name: name, category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺", isArchived: isHidden)
        template.modifiedDate = longAgo
        context.insert(template)
        let drink = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺",
                                     template: template, customName: name)
        drink.modifiedDate = longAgo
        context.insert(drink)
        try context.save()
        return (template, drink)
    }

    private func templates(in context: ModelContext? = nil) throws -> [DrinkTemplate] {
        try (context ?? self.context).fetch(FetchDescriptor<DrinkTemplate>())
    }

    /// What is saved, seen by a context without pending changes.
    private func savedTemplates() throws -> [TemplateValues] {
        try templates(in: ModelContext(container)).map(TemplateValues.init)
    }

    // MARK: - Create

    @Test func create_storesEverything_andTouches() throws {
        let start = Date.now
        var hidden = content()
        hidden.isHidden = true
        try TemplateActions.create(hidden, in: context)

        let saved = try #require(try savedTemplates().first)
        #expect(TemplateContent(saved) == hidden)
        #expect(try templates().first?.modifiedDate ?? .distantPast >= start)
        #expect(!context.hasChanges)
    }

    @Test func create_trimsTheName_andDropsBlankNotesAndACurrencyWithoutPrice() throws {
        var entered = content("  Porter\n")
        entered.notes = " \n"
        entered.price = nil
        try TemplateActions.create(entered, in: context)

        let saved = try #require(try savedTemplates().first)
        #expect(saved.name == "Porter")
        #expect(saved.notes == nil)
        #expect(saved.priceCurrency == nil)
    }

    // MARK: - Update

    @Test func update_changesOnlyTheTemplate_notItsDrinks() throws {
        let (template, drink) = try seed()
        try TemplateActions.update(template.uuid, with: content(), in: context)

        #expect(TemplateContent(TemplateValues(template)) == content())
        #expect(template.modifiedDate > longAgo)
        #expect(!context.hasChanges)
        #expect(drink.customName == "House Lager")
        #expect(drink.volumeMl == 500)
        #expect(drink.abv == 0.05)
        #expect(drink.icon == "🍺")
        #expect(drink.price == nil)
        #expect(drink.notes == nil)
        #expect(drink.modifiedDate == longAgo)
        #expect(drink.template?.uuid == template.uuid)
    }

    @Test func update_withTheStoredValues_doesNotTouch() throws {
        let (template, _) = try seed()
        var same = TemplateContent(TemplateValues(template))
        same.name = " House Lager "
        same.notes = " "
        same.priceCurrency = "EUR"
        try TemplateActions.update(template.uuid, with: same, in: context)
        #expect(template.modifiedDate == longAgo)
        #expect(!context.hasChanges)
    }

    @Test func update_missingTemplate_throws() throws {
        _ = try seed()
        #expect(throws: TemplateActions.Failure.saveFailed) {
            try TemplateActions.update(UUID(), with: content(), in: context)
        }
        #expect(try savedTemplates().map(\.name) == ["House Lager"])
    }

    // MARK: - Hide

    @Test func setHidden_changesTheFlag_andTouches() throws {
        let (template, _) = try seed()
        try TemplateActions.setHidden(true, template.uuid, in: context)
        #expect(try savedTemplates().map(\.isHidden) == [true])
        #expect(template.modifiedDate > longAgo)
    }

    @Test func setHidden_sameValue_doesNotTouch() throws {
        let (template, _) = try seed()
        try TemplateActions.setHidden(false, template.uuid, in: context)
        #expect(template.modifiedDate == longAgo)
        #expect(!context.hasChanges)
    }

    @Test func setHidden_missingTemplate_throws() {
        #expect(throws: TemplateActions.Failure.saveFailed) {
            try TemplateActions.setHidden(true, UUID(), in: context)
        }
    }

    // MARK: - Delete

    @Test func delete_keepsTheDrinks() throws {
        let (template, drink) = try seed()
        try TemplateActions.delete(template.uuid, in: context)
        #expect(try savedTemplates().isEmpty)
        #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 1)
        #expect(drink.customName == "House Lager")
        #expect(drink.template == nil)
    }

    @Test func delete_missingTemplate_isNoFailure() throws {
        _ = try seed()
        try TemplateActions.delete(UUID(), in: context)
        #expect(try savedTemplates().count == 1)
    }

    // MARK: - Failures

    enum Change: CaseIterable { case create, update, setHidden, delete }

    private func run(_ change: Change, on uuid: UUID, save: (ModelContext) throws -> Void) throws {
        switch change {
        case .create: try TemplateActions.create(content(), in: context, save: save)
        case .update: try TemplateActions.update(uuid, with: content(), in: context, save: save)
        case .setHidden: try TemplateActions.setHidden(true, uuid, in: context, save: save)
        case .delete: try TemplateActions.delete(uuid, in: context, save: save)
        }
    }

    @Test(arguments: Change.allCases)
    func failedSave_rollsBackTheChange_andKeepsEarlierEdits(change: Change) throws {
        let (template, drink) = try seed()
        let before = TemplateValues(template)
        drink.notes = "Earlier edit"
        let newDrink = ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺", notes: "New drink")
        context.insert(newDrink)
        var saves = 0
        #expect(throws: TemplateActions.Failure.saveFailed) {
            try run(change, on: template.uuid) { context in
                saves += 1
                if saves == 2 { throw SaveError() }
                try context.save()
            }
        }
        #expect(saves == 2)
        #expect(!context.hasChanges)
        #expect(try templates().map(TemplateValues.init) == [before])
        #expect(try savedTemplates() == [before])
        // A rolled-back delete must not keep the template out of the lists.
        #expect(TemplateValues.all([template]) == [before])
        #expect(template.modifiedDate == longAgo)
        #expect(drink.template?.uuid == before.uuid)
        #expect(drink.notes == "Earlier edit")
        let savedDrinks = try ModelContext(container).fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(Set(savedDrinks.map(\.notes)) == ["Earlier edit", "New drink"])
        #expect(!newDrink.isDetached)
    }

    /// The earlier edits are not part of the change, so nothing may discard them.
    @Test(arguments: Change.allCases)
    func failedSaveOfEarlierEdits_leavesThemPending_andChangesNothing(change: Change) throws {
        let (template, drink) = try seed()
        let before = TemplateValues(template)
        drink.notes = "Earlier edit"
        let newDrink = ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺", notes: "New drink")
        context.insert(newDrink)
        #expect(throws: TemplateActions.Failure.saveFailed) {
            try run(change, on: template.uuid) { _ in throw SaveError() }
        }
        #expect(context.hasChanges)
        #expect(drink.notes == "Earlier edit")
        #expect(!newDrink.isDetached)
        let drinks = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        #expect(Set(drinks.map(\.notes)) == ["Earlier edit", "New drink"])
        #expect(try templates().map(TemplateValues.init) == [before])
    }

    // MARK: - Add Drink

    @Test func addOrShow_new_inserts() throws {
        _ = try seed()
        try TemplateActions.addOrShow(content(" Porter "), in: context)
        #expect(try templates().map(\.name).sorted() == ["House Lager", "Porter"])
    }

    @Test func addOrShow_equalVisible_doesNothing() throws {
        let (visible, _) = try seed()
        let (hidden, _) = try seed(isHidden: true)
        try TemplateActions.addOrShow(equalContent, in: context)
        #expect(!context.hasChanges)
        #expect(!visible.isArchived)
        #expect(hidden.isArchived)
        #expect(try templates().count == 2)
    }

    @Test func addOrShow_equalHidden_showsItAgain() throws {
        let (hidden, _) = try seed(isHidden: true)
        try TemplateActions.addOrShow(equalContent, in: context)
        #expect(!hidden.isArchived)
        #expect(hidden.modifiedDate > longAgo)
        #expect(hidden.icon == "🍺")
        #expect(try templates().count == 1)
    }

    @Test func addOrShow_neverSaves() throws {
        let (hidden, _) = try seed(isHidden: true)
        let drink = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
        context.insert(drink)
        try TemplateActions.addOrShow(content(), in: context)
        try TemplateActions.addOrShow(equalContent, in: context)

        #expect(context.hasChanges)
        #expect(!drink.isDetached)
        #expect(try savedTemplates().map(\.id) == [hidden.uuid])
        #expect(try savedTemplates().map(\.isHidden) == [true])
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<ConsumptionEvent>()) == 1)
    }

    /// The fetch leaves out a deleted template, also before the delete is saved.
    @Test(arguments: [true, false])
    func deletedTemplate_isNotFound_andAddOrShowInsertsANewOne(deleteIsSaved: Bool) throws {
        let (deleted, _) = try seed(isHidden: true)
        let uuid = deleted.uuid
        context.delete(deleted)
        if deleteIsSaved { try context.save() }

        #expect(try TemplateActions.template(uuid, in: context) == nil)
        try TemplateActions.addOrShow(equalContent, in: context)
        let remaining = try templates()
        #expect(remaining.count == 1)
        #expect(remaining.first?.uuid != uuid)
    }

    /// Equal to House Lager by `DrinkIdentity`, with another icon.
    private var equalContent: TemplateContent {
        TemplateContent(name: " house LAGER ", category: .beer, icon: "🍻", volumeMl: 500, abv: 0.05.nextUp)
    }

    // MARK: - Lookup

    @Test func template_isFoundByItsID_alsoBeforeASave() throws {
        let (saved, _) = try seed()
        let pending = DrinkTemplate.previewWine
        context.insert(pending)
        #expect(try TemplateActions.template(saved.uuid, in: context) === saved)
        #expect(try TemplateActions.template(pending.uuid, in: context) === pending)
        #expect(try TemplateActions.template(UUID(), in: context) == nil)
    }
}
