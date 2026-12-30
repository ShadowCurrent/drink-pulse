import SwiftUI

/// The drink types in their four family sections (D0047-1), filtered by `query`. Shared by the Add
/// Drink search and Edit Drink's type list; the caller builds each row.
struct DrinkTypeSections<Row: View>: View {
    let query: String
    @ViewBuilder let row: (DrinkTypePreset) -> Row

    var body: some View {
        DrinkTypeGroupSections(items: { $0.presets(matching: query) }, row: row)
    }
}

/// One section per family with the given items; a family without items has none.
///
/// Each section is written out on its own: a `ForEach` over `Section`s crashed the List in the
/// iOS 27.2 preview ("Could not cast UICollectionViewCell to AnyListCollectionViewCell",
/// prototype round 22).
struct DrinkTypeGroupSections<Item: Identifiable, Row: View>: View {
    let items: (DrinkTypeGroup) -> [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        section(.beerCider, id: "beerCider")
        section(.wine, id: "wine")
        section(.spirits, id: "spirits")
        section(.mixed, id: "mixed")
    }

    @ViewBuilder
    private func section(_ group: DrinkTypeGroup, id: String) -> some View {
        let items = items(group)
        if !items.isEmpty {
            Section {
                ForEach(items) { row($0) }
            } header: {
                AddDrinkSectionHeader(title: group.title, id: id)
            }
        }
    }
}

struct AddDrinkSectionHeader: View {
    let title: String
    let id: String

    var body: some View {
        Text(title)
            .foregroundStyle(Color.dpSecondaryText)
            .accessibilityIdentifier("addDrink.section.\(id)")
    }
}

/// A type's row in Add Drink, in the list and in the search results. It opens step 2 with the type's
/// defaults.
struct DrinkTypeRow: View {
    let preset: DrinkTypePreset
    var searchQuery = ""

    var body: some View {
        NavigationLink(value: AddDrinkRoute.preset(preset.category)) {
            DrinkTypeLabel(preset: preset, searchQuery: searchQuery)
        }
        .accessibilityIdentifier("addDrink.type.\(preset.category.rawValue)")
    }
}

/// A preset row's label: decorative emoji and name, no serving (round 22). The accessibility
/// label is the name alone.
///
/// - Primary ink is explicit: without it the row text in this sheet's List failed the light
///   and dark `contrast` audits (plan 0047 Task 6).
/// - At accessibility sizes the row shows the name only: the emoji image in a List label icon
///   produced element-less `textClipped` / `dynamicType` findings at AX5, and the name alone
///   carries the meaning.
struct DrinkTypeLabel: View {
    let preset: DrinkTypePreset
    /// The active search; its match in the name is drawn in bold.
    var searchQuery = ""

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Text(AttributedString(preset.name, emphasizing: searchQuery)).foregroundStyle(Color.primary)
        } else {
            Label {
                Text(AttributedString(preset.name, emphasizing: searchQuery)).foregroundStyle(Color.primary)
            } icon: {
                DecorativeEmoji(emoji: preset.icon, baseSize: 22, relativeTo: .body)
            }
        }
    }
}

#Preview {
    NavigationStack {
        List {
            DrinkTypeSections(query: "") { preset in
                NavigationLink(value: preset.category) { DrinkTypeLabel(preset: preset) }
                    .brandRowBackground()
            }
        }
        .brandListBackground()
    }
}

#Preview("Search · AX5") {
    NavigationStack {
        List {
            DrinkTypeSections(query: "w") { preset in
                NavigationLink(value: preset.category) { DrinkTypeLabel(preset: preset, searchQuery: "w") }
                    .brandRowBackground()
            }
        }
        .brandListBackground()
    }
    .dynamicTypeSize(.accessibility5)
}
