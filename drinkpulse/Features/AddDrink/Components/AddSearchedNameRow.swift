import SwiftUI

/// The row below the results of a search that found something, but not exactly `name`. It opens the
/// type choice. Same rules as `DrinkTypeLabel`: primary ink, and no icon at accessibility sizes.
struct AddSearchedNameRow: View {
    let name: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Section {
            NavigationLink(value: AddDrinkRoute.typeChoice(name: name)) {
                if dynamicTypeSize.isAccessibilitySize {
                    title
                } else {
                    Label {
                        title
                    } icon: {
                        Image(systemName: "plus")
                            .foregroundStyle(Color.primary)
                            .accessibilityHidden(true)
                    }
                }
            }
            .accessibilityIdentifier("addDrink.addNamed")
        }
    }

    private var title: some View {
        Text(AddDrinkText.addNamed(name)).foregroundStyle(Color.primary)
    }
}

#Preview {
    NavigationStack {
        List { AddSearchedNameRow(name: "Żywiec").brandRowBackground() }
            .brandListBackground()
    }
}

#Preview("AX5") {
    NavigationStack {
        List { AddSearchedNameRow(name: "Żywiec Białe 5% *Vol*").brandRowBackground() }
            .brandListBackground()
    }
    .dynamicTypeSize(.accessibility5)
}
