import SwiftUI
import SwiftData

private struct TemplateFormPreview: View {
    let start: TemplateFormStart

    var body: some View {
        Color.clear
            .sheet(isPresented: .constant(true)) { TemplateFormSheet(start: start) }
            .modelContainer(
                for: [ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self], inMemory: true)
    }
}

private let saved = TemplateFormStart.template(TemplateValues(DrinkTemplate(
    name: "Cellar Red", category: .wine, defaultVolumeMl: 175, abv: 0.135, icon: "🍇",
    price: 7.5, priceCurrency: "EUR", notes: "Cellar")))

#Preview("New") { TemplateFormPreview(start: .empty(unitSystem: .metric, abvStepPermille: 5)) }

#Preview("From a drink") {
    TemplateFormPreview(start: .drink(
        category: .beer, icon: "🍺", volumeMl: 345, abv: 0.0537, name: "House Lager",
        unitSystem: .metric, abvStepPermille: 5))
}

#Preview("Saved, Dark") { TemplateFormPreview(start: saved).preferredColorScheme(.dark) }

#Preview("Saved, AX5") { TemplateFormPreview(start: saved).dynamicTypeSize(.accessibility5) }
