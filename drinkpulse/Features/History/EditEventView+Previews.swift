import SwiftUI
import SwiftData

#Preview("Light") {
    EditPreviewHost()
}

#Preview("Dark") {
    EditPreviewHost().preferredColorScheme(.dark)
}

#Preview("AX5") {
    EditPreviewHost().dynamicTypeSize(.accessibility5)
}

private struct EditPreviewHost: View {
    let container: ModelContainer
    let event: ConsumptionEvent

    init() {
        container = try! ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        container.mainContext.insert(UserProfile.preview)
        event = ConsumptionEvent(volumeMl: 330, abv: 0.06, category: .beer, icon: "🍺", customName: "Craft IPA")
        container.mainContext.insert(event)
    }

    var body: some View {
        NavigationStack { EditEventView(event: event) }
            .modelContainer(container)
    }
}
