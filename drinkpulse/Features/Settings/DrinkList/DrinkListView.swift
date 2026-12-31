import SwiftUI
import SwiftData

/// Settings > Drink List: what Add Drink shows. A switch that is on means shown. The layout, Recent and
/// the types belong to the profile and are left out without one; templates do not depend on it.
struct DrinkListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query private var profiles: [UserProfile]
    @Query private var templates: [DrinkTemplate]

    @State private var form: TemplateFormStart?
    @State private var saveFailed = false

    var body: some View {
        let profile = profiles.first.ifNotRemoved
        Form {
            Group {
                if let profile { listSection(profile) }
                templateSection(profile)
                if let profile { typeSections(profile) }
            }
            .brandRowBackground()
        }
        .brandListBackground()
        .navigationTitle(TemplateText.drinkListTitle)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $form) { TemplateFormSheet(start: $0) }
        .alert(TemplateText.saveFailedTitle, isPresented: $saveFailed) {
            Button(String(localized: "action.ok"), role: .cancel) {}
        } message: {
            Text(TemplateText.saveFailedMessage)
        }
    }

    private func listSection(_ profile: UserProfile) -> some View {
        Section {
            PreferencePicker(
                title: TemplateText.layout,
                options: TemplateLayout.allCases.map { ServingOption(value: $0, label: TemplateText.layoutName($0)) },
                selection: profile.touchingBinding(\.templateLayout)
            )
            .accessibilityIdentifier("drinkList.layout")
            Toggle(TemplateText.recent, isOn: profile.touchingBinding(\.showsRecent))
                .accessibilityIdentifier("drinkList.recent")
        }
    }

    private func templateSection(_ profile: UserProfile?) -> some View {
        let unitSystem = profile?.unitSystem ?? .metric
        return Section {
            ForEach(TemplateValues.sorted(TemplateValues.all(templates))) { template in
                TemplateToggleRow(template: template, unitSystem: unitSystem, isShown: isShown(template)) {
                    form = .template(template)
                }
            }
            Button {
                form = .empty(unitSystem: unitSystem, abvStepPermille: profile?.abvStepPermille ?? 5)
            } label: {
                // As in `AddSearchedNameRow`: with the icon the audit reports `textClipped` on the text.
                if dynamicTypeSize.isAccessibilitySize {
                    Text(TemplateText.add)
                } else {
                    Label(TemplateText.add, systemImage: "plus")
                }
            }
            .accessibilityIdentifier("drinkList.add")
        } header: {
            Text(TemplateText.section).foregroundStyle(Color.dpSecondaryText)
        } footer: {
            Text(TemplateText.drinkListFooter).foregroundStyle(Color.dpSecondaryText)
        }
    }

    private func typeSections(_ profile: UserProfile) -> some View {
        DrinkTypeSections(query: "") { preset in
            Toggle(isOn: profile.shownBinding(for: preset.category)) { DrinkTypeLabel(preset: preset) }
                .accessibilityIdentifier("drinkList.type.\(preset.category.rawValue)")
        }
    }

    private func isShown(_ template: TemplateValues) -> Binding<Bool> {
        Binding(
            get: { !template.isHidden },
            set: { isShown in
                do {
                    try TemplateActions.setHidden(!isShown, template.uuid, in: modelContext)
                } catch {
                    // Logged by `TemplateActions`.
                    saveFailed = true
                }
            }
        )
    }
}

private struct DrinkListPreview: View {
    let container: ModelContainer

    init(hasProfile: Bool = true, hasTemplates: Bool = true) {
        container = try! ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        if hasProfile { container.mainContext.insert(UserProfile.preview) }
        guard hasTemplates else { return }
        for template in [DrinkTemplate.previewBeer, .previewWine, .previewSpirits] {
            container.mainContext.insert(template)
        }
    }

    var body: some View {
        NavigationStack { DrinkListView() }.modelContainer(container)
    }
}

#Preview("Light") { DrinkListPreview() }
#Preview("Dark") { DrinkListPreview().preferredColorScheme(.dark) }
#Preview("No profile, no templates") { DrinkListPreview(hasProfile: false, hasTemplates: false) }
#Preview("AX5") { DrinkListPreview().dynamicTypeSize(.accessibility5) }
