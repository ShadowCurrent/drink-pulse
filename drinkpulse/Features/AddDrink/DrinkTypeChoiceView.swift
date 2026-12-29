import SwiftUI

/// The types to log the searched name as, opened from `AddSearchedNameRow`. Like step 2 it has only
/// Back in its bar.
struct DrinkTypeChoiceView: View {
    let name: String

    @Environment(AddDrinkDraft.self) private var draft: AddDrinkDraft?

    var body: some View {
        List {
            LogAsTypeSection(name: name).brandRowBackground()
        }
        .brandListBackground()
        .navigationTitle(AddDrinkText.typeChoiceTitle)
        .navigationBarTitleDisplayMode(.inline)
        .blocksSwipeToClose(draft)
    }
}

#Preview("Light") {
    NavigationStack { DrinkTypeChoiceView(name: "Żywiec") }
}

#Preview("Dark") {
    NavigationStack { DrinkTypeChoiceView(name: "Żywiec") }.preferredColorScheme(.dark)
}

#Preview("AX5") {
    NavigationStack { DrinkTypeChoiceView(name: "Żywiec Białe Niefiltrowane 5% *Vol*") }
        .dynamicTypeSize(.accessibility5)
}
