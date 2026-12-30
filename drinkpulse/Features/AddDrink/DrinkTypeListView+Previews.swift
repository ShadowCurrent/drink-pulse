import SwiftUI
import SwiftData

private struct ListPreviewHost: View {
    @Environment(\.dismiss) private var dismiss
    var search = ""

    var body: some View {
        NavigationStack { DrinkTypeListView(dismissSheet: dismiss, search: search) }
    }
}

@MainActor private func previewContainer(withHistory: Bool) -> ModelContainer {
    let container = try! ModelContainer(
        for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    if withHistory {
        container.mainContext.insert(ConsumptionEvent(
            volumeMl: 660, abv: 0.055, category: .beer, icon: "🍺", customName: "Hazy IPA"))
        container.mainContext.insert(ConsumptionEvent(
            consumptionDate: .now.addingTimeInterval(-3600),
            volumeMl: 175, abv: 0.13, category: .wine, icon: "🍷"))
    }
    return container
}

#Preview("Light") { ListPreviewHost().modelContainer(previewContainer(withHistory: true)) }
#Preview("Dark") {
    ListPreviewHost().modelContainer(previewContainer(withHistory: true)).preferredColorScheme(.dark)
}
#Preview("AX5") {
    ListPreviewHost().modelContainer(previewContainer(withHistory: true))
        .dynamicTypeSize(.accessibility5)
}
#Preview("Search") {
    ListPreviewHost(search: "w").modelContainer(previewContainer(withHistory: true))
}
#if DEBUG // The seed compiles in Debug only.
#Preview("Exact Match") { searchPreview("tyskie") }
#Preview("No Match") { searchPreview("Żubr") }
#Preview("No Match · Dark") { searchPreview("Żubr").preferredColorScheme(.dark) }
#Preview("No Match · AX5") {
    searchPreview("Żubr Białe Niefiltrowane 5% *Vol*").dynamicTypeSize(.accessibility5)
}
#Preview("Partial Match") { searchPreview("Tysk") }
#Preview("Partial Match · Dark") { searchPreview("Tysk").preferredColorScheme(.dark) }
#Preview("Partial Match · AX5") { searchPreview("Pil").dynamicTypeSize(.accessibility5) }

@MainActor private func searchPreview(_ search: String) -> some View {
    let container = previewContainer(withHistory: false)
    UITestSeed.seedHistorySearch(into: container.mainContext)
    return ListPreviewHost(search: search).modelContainer(container)
}
#endif
#Preview("Templates") { templatePreview() }
#Preview("Templates · Dark") { templatePreview().preferredColorScheme(.dark) }
#Preview("Templates · AX5") { templatePreview().dynamicTypeSize(.accessibility5) }
#Preview("By Category") { templatePreview(layout: .byCategory) }
#Preview("By Category · Dark") { templatePreview(layout: .byCategory).preferredColorScheme(.dark) }
#Preview("By Category · AX5") { templatePreview(layout: .byCategory).dynamicTypeSize(.accessibility5) }
#Preview("Templates · Search") { templatePreview(search: "er") }
#Preview("All Hidden") { allHiddenPreview() }
#Preview("All Hidden · Dark") { allHiddenPreview().preferredColorScheme(.dark) }
#Preview("All Hidden · AX5") { allHiddenPreview().dynamicTypeSize(.accessibility5) }

@MainActor private func templatePreview(layout: TemplateLayout = .ownSection, search: String = "") -> some View {
    let container = previewContainer(withHistory: true)
    let profile = UserProfile()
    profile.templateLayout = layout
    container.mainContext.insert(profile)
    container.mainContext.insert(DrinkTemplate(
        name: "House Lager", category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "🍺"))
    container.mainContext.insert(DrinkTemplate(
        name: "Cellar Red", category: .wine, defaultVolumeMl: 175, abv: 0.135, icon: "🍷"))
    container.mainContext.insert(DrinkTemplate(
        name: "Winter Porter", category: .beer, defaultVolumeMl: 330, abv: 0.09, icon: "🍺", isArchived: true))
    return ListPreviewHost(search: search).modelContainer(container)
}

@MainActor private func allHiddenPreview() -> some View {
    let container = previewContainer(withHistory: true)
    let profile = UserProfile()
    for type in DrinkCategory.allCases { profile.setHidden(true, type: type) }
    container.mainContext.insert(profile)
    return ListPreviewHost().modelContainer(container)
}

#Preview("No Recent") { ListPreviewHost().modelContainer(previewContainer(withHistory: false)) }
