import SwiftUI

/// The one pattern for a card that opens another screen (owner decision 2026-12-21; first used by
/// Insights "Your drinks"). Same anatomy as every card (`GroupBox` + `BrandCardStyle`), plus:
/// - title and a `chevron.forward` disclosure indicator in `Brand.accent`, the chevron at the
///   title's size (HIG Lists and tables: a chevron marks navigation to more content; HIG Buttons:
///   colour marks what acts), like the tappable cards in the Health Summary;
/// - the whole card is the hit area, with `CardPressStyle` press feedback;
/// - one accessibility element (the system adds the button trait); the caller sets the
///   identifier and, where needed, an accessibility label on its rows.
/// A `NavigationLink` needs a `NavigationStack` above it.
struct NavigationCard<Destination: View, Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let destination: () -> Destination
    @ViewBuilder let content: () -> Content

    init(
        _ title: LocalizedStringKey,
        @ViewBuilder destination: @escaping () -> Destination,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.destination = destination
        self.content = content
    }

    var body: some View {
        NavigationLink {
            destination()
        } label: {
            GroupBox {
                content()
            } label: {
                HStack {
                    CardTitle(title)
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .font(.headline.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .foregroundStyle(Brand.accent)
            }
            .contentShape(.rect)
        }
        .buttonStyle(CardPressStyle())
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            NavigationCard("insights.yourDrinks.title") {
                Text(verbatim: "Detail")
            } content: {
                Text(verbatim: "Lager  3×").frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
        }
        .brandBackground()
    }
}
