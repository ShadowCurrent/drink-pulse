import SwiftUI

/// Page colour behind every screen, sheets too. Placed with `containerBackground(for: .navigation)`,
/// which fills the enclosing NavigationStack (SwiftUI docs, `ContainerBackgroundPlacement.navigation`).
/// `Brand.page` picks the brighter value for sheets itself, from the interface level.
struct BrandBackdrop: View {
    var body: some View { Brand.page }
}

/// Card / row surface on the page. Shared by cards (`BrandCardStyle`) and List rows.
struct BrandSurface: View {
    var body: some View { Brand.surface }
}

extension View {
    /// Card screens (Today, Insights): tinted page + `BrandCardStyle` for every GroupBox.
    func brandBackground() -> some View {
        containerBackground(for: .navigation) { BrandBackdrop() }
            .groupBoxStyle(BrandCardStyle())
    }

    /// `List` / `Form` screens (History, Settings): `scrollContentBackground(.hidden)` removes
    /// the system grey so the navigation container background shows through (SwiftUI docs).
    func brandListBackground() -> some View {
        scrollContentBackground(.hidden)
            .containerBackground(for: .navigation) { BrandBackdrop() }
    }

    /// Row surface matching the cards. Apply to the rows (a `Group` of sections works).
    func brandRowBackground() -> some View { listRowBackground(BrandSurface()) }
}

private struct BrandBackgroundPreview: View {
    var body: some View {
        TabView {
            Tab("Cards", systemImage: "square.grid.2x2") {
                NavigationStack {
                    ScrollView {
                        GroupBox("Card") { Text(verbatim: "Content on the brand surface") }
                            .padding()
                    }
                    .navigationTitle(Text(verbatim: "Cards"))
                    .brandBackground()
                }
            }
            Tab("List", systemImage: "list.bullet") {
                NavigationStack {
                    List {
                        Section("Section") {
                            Text(verbatim: "Row one")
                            Text(verbatim: "Row two")
                        }
                        .brandRowBackground()
                    }
                    .navigationTitle(Text(verbatim: "List"))
                    .brandListBackground()
                }
            }
        }
    }
}

#Preview("Light") { BrandBackgroundPreview() }
#Preview("Dark") { BrandBackgroundPreview().preferredColorScheme(.dark) }
