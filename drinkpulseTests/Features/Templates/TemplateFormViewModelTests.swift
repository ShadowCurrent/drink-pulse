import Foundation
import SwiftData
import Testing
@testable import drinkpulse

@MainActor
struct TemplateFormViewModelTests {
    private struct SaveError: Error {}

    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func newForm(name: String = "Ale") -> TemplateFormViewModel {
        let vm = TemplateFormViewModel(start: .empty(unitSystem: .metric, abvStepPermille: 5))
        vm.values.name = name
        return vm
    }

    private func storedTemplate() throws -> DrinkTemplate {
        let template = DrinkTemplate(name: "Pils", category: .beer, defaultVolumeMl: 330, abv: 0.052, icon: "🍺")
        context.insert(template)
        try context.save()
        return template
    }

    private func names() throws -> [String] {
        try context.fetch(FetchDescriptor<DrinkTemplate>()).map(\.name).sorted()
    }

    @Test func save_twice_createsOneTemplate() throws {
        let vm = newForm()
        vm.save(in: context)
        vm.save(in: context)
        #expect(try names() == ["Ale"])
        #expect(vm.isFinished)
        #expect(!vm.saveFailed)
    }

    @Test func save_withoutAName_doesNothing() throws {
        let vm = newForm(name: " ")
        vm.save(in: context)
        #expect(try names().isEmpty)
        #expect(!vm.isFinished)
    }

    @Test func failedSave_keepsTheForm_andCanBeRepeated() throws {
        let vm = newForm()
        vm.save(in: context) { _ in throw SaveError() }
        #expect(vm.saveFailed)
        #expect(!vm.isFinished)
        #expect(vm.hasChanges)
        #expect(vm.values.name == "Ale")
        #expect(try names().isEmpty)

        vm.saveFailed = false
        vm.save(in: context)
        #expect(try names() == ["Ale"])
        #expect(vm.isFinished)
    }

    @Test func save_ofASavedTemplate_updatesIt() throws {
        let template = try storedTemplate()
        let vm = TemplateFormViewModel(start: .template(TemplateValues(template)))
        vm.values.name = "Export"
        vm.values.isHidden = true
        vm.save(in: context)
        #expect(try names() == ["Export"])
        #expect(template.isArchived)
        #expect(template.abv == 0.052)
    }

    @Test func save_ofATemplateThatIsGone_failsAndKeepsTheForm() throws {
        let template = try storedTemplate()
        let vm = TemplateFormViewModel(start: .template(TemplateValues(template)))
        context.delete(template)
        try context.save()
        vm.values.name = "Export"
        vm.save(in: context)
        #expect(vm.saveFailed)
        #expect(!vm.isFinished)
        #expect(try names().isEmpty)
    }

    @Test func delete_removesTheTemplate_andFinishes() throws {
        let vm = TemplateFormViewModel(start: .template(TemplateValues(try storedTemplate())))
        vm.delete(in: context)
        #expect(try names().isEmpty)
        #expect(vm.isFinished)
        vm.values.name = "Export"
        vm.save(in: context)
        #expect(!vm.saveFailed, "Nothing happens any more once the form is finished")
    }

    @Test func failedDelete_keepsTheTemplate_andTheForm() throws {
        let vm = TemplateFormViewModel(start: .template(TemplateValues(try storedTemplate())))
        vm.delete(in: context) { _ in throw SaveError() }
        #expect(try names() == ["Pils"])
        #expect(vm.saveFailed)
        #expect(!vm.isFinished)
    }

    @Test func delete_ofANewTemplate_doesNothing() throws {
        let vm = newForm()
        vm.delete(in: context)
        #expect(!vm.isFinished)
    }

    @Test func hasChanges_onlyWithSomethingToLose() throws {
        let vm = newForm(name: "")
        #expect(!vm.hasChanges)
        vm.values.name = "Ale"
        #expect(vm.hasChanges)
        vm.save(in: context)
        #expect(!vm.hasChanges, "A saved form closes without a question")
    }

    @Test func isNew_isFalseOnlyForASavedTemplate() throws {
        #expect(newForm().isNew)
        #expect(TemplateFormViewModel(start: .drink(
            category: .beer, icon: "🍺", volumeMl: 500, abv: 0.05, name: nil,
            unitSystem: .metric, abvStepPermille: 5)).isNew)
        #expect(!TemplateFormViewModel(start: .template(TemplateValues(try storedTemplate()))).isNew)
    }
}
