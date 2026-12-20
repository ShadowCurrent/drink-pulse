import SwiftUI

extension EnvironmentValues {
    /// True for the content of a sheet. Set it on the `NavigationStack` of every sheet that uses the
    /// Frost background: SwiftUI has no value for the elevated level (checked 2026-12-20).
    @Entry var isInSheet = false
}

/// Frost tint behind every screen, sheets too (`Brand.page`). Placed with
/// `containerBackground(for: .navigation)`, which fills the enclosing NavigationStack (SwiftUI docs,
/// `ContainerBackgroundPlacement.navigation`).
struct BrandBackdrop: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.isInSheet) private var isInSheet

    var body: some View {
        Brand.page(scheme: scheme, contrast: contrast, isInSheet: isInSheet)
    }
}

/// Card / row surface on the tinted page (`Brand.surface`). Shared by cards (`BrandCardStyle`) and
/// List rows.
struct BrandSurface: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Brand.surface(scheme: scheme, contrast: contrast)
    }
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
