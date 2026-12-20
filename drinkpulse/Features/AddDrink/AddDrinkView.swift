import SwiftUI
import SwiftData

struct AddDrinkView: View {
    @Environment(\.dismiss) private var dismissSheet
    @State private var draft = AddDrinkDraft()

    var body: some View {
        NavigationStack {
            DrinkTypeListView(dismissSheet: dismissSheet)
                .blocksSwipeToClose(draft)
                // Presented from RootShellView. With these modifiers on the NavigationStack, closing and
                // quickly reopening the sheet sometimes lost the grabber (seen on a physical device).
                // On the root content view inside the stack, with an explicit large detent, it stays
                // (verified on device). Empirical: Apple docs for presentationDetents(_:) ("By default,
                // sheets support the large detent") and presentationDragIndicator(_:) don't cover the race.
                .presentationDetents([.large])
                // `.automatic` hides the grabber on a large-only sheet; show it, as Edit Drink does,
                // so swipe-to-dismiss is discoverable on both steps.
                .presentationDragIndicator(.visible)
        }
        .environment(draft)
        .environment(\.isInSheet, true)
    }
}

#Preview {
    AddDrinkView()
        .modelContainer(
            for: [ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self],
            inMemory: true
        )
}
