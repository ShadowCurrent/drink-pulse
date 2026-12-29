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
#Preview("No Recent") { ListPreviewHost().modelContainer(previewContainer(withHistory: false)) }
