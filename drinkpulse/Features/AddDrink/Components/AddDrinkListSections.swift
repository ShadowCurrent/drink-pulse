import SwiftUI

/// The Add Drink list without a search: Recent, My Templates, then the types in their family sections,
/// with the templates among them in the layout `byCategory`. A section without rows is not shown.
///
/// The type sections are written out: a `ForEach` over `Section`s crashed the List (see
/// `DrinkTypeSections`).
struct AddDrinkListSections: View {
    let content: DrinkListContent
    let unitSystem: UnitSystem

    var body: some View {
        recentSection
        TemplateRowsSection(templates: content.templates, unitSystem: unitSystem)
        if content.showsHint { AllHiddenHint() }
        section(.beerCider, id: "beerCider")
        section(.wine, id: "wine")
        section(.spirits, id: "spirits")
        section(.mixed, id: "mixed")
    }

    @ViewBuilder
    private var recentSection: some View {
        if !content.recent.isEmpty {
            Section {
                ForEach(content.recent) { drink in
                    NavigationLink(value: AddDrinkRoute.recent(drink)) {
                        RecentDrinkRow(drink: drink, unitSystem: unitSystem)
                    }
                    .accessibilityIdentifier("addDrink.recentRow")
                }
            } header: {
                Text(String(localized: "addDrink.recent"))
                    .foregroundStyle(Color.dpSecondaryText)
                    .accessibilityIdentifier("addDrink.section.recent")
            }
        }
    }

    @ViewBuilder
    private func section(_ group: DrinkTypeGroup, id: String) -> some View {
        let rows = content.rows(in: group)
        if !rows.isEmpty {
            Section {
                ForEach(rows) { row in
                    switch row {
                    case .type(let preset):
                        NavigationLink(value: AddDrinkRoute.preset(preset.category)) {
                            DrinkTypeLabel(preset: preset)
                        }
                        .accessibilityIdentifier("addDrink.type.\(preset.category.rawValue)")
                    case .template(let template):
                        TemplateRow(template: template, unitSystem: unitSystem)
                    }
                }
            } header: {
                Text(group.title)
                    .foregroundStyle(Color.dpSecondaryText)
                    .accessibilityIdentifier("addDrink.section.\(id)")
            }
        }
    }
}

/// My Templates, in the list and in the search results. Nothing without a template.
struct TemplateRowsSection: View {
    let templates: [TemplateValues]
    let unitSystem: UnitSystem
    var searchQuery = ""

    var body: some View {
        if !templates.isEmpty {
            Section {
                ForEach(templates) { template in
                    TemplateRow(template: template, unitSystem: unitSystem, searchQuery: searchQuery)
                }
            } header: {
                Text(TemplateText.section)
                    .foregroundStyle(Color.dpSecondaryText)
                    .accessibilityIdentifier("addDrink.section.templates")
            }
        }
    }
}

private struct TemplateRow: View {
    let template: TemplateValues
    let unitSystem: UnitSystem
    var searchQuery = ""

    var body: some View {
        NavigationLink(value: AddDrinkRoute.template(template)) {
            RecentDrinkRow(drink: RecentDrink(template), unitSystem: unitSystem, searchQuery: searchQuery)
        }
        .accessibilityIdentifier("addDrink.templateRow")
    }
}

@MainActor private let previewTemplates = [
    DrinkTemplate(name: "House Lager", category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺"),
    DrinkTemplate(name: "Cellar Red", category: .wine, defaultVolumeMl: 175, abv: 0.135, icon: "🍷"),
].map { TemplateValues($0) }

@MainActor private func sectionsPreview(_ layout: TemplateLayout) -> some View {
    NavigationStack {
        List {
            AddDrinkListSections(
                content: .make(events: [], templates: previewTemplates, settings: DrinkListSettings(layout: layout)),
                unitSystem: .metric
            )
            .brandRowBackground()
        }
        .brandListBackground()
    }
}

#Preview("Own Section") { sectionsPreview(.ownSection) }
#Preview("By Category") { sectionsPreview(.byCategory) }
#Preview("By Category · AX5") { sectionsPreview(.byCategory).dynamicTypeSize(.accessibility5) }
