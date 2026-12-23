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
struct NavigationCard<Value: Hashable, Destination: View, Content: View>: View {
    private enum Target {
        case destination(() -> Destination)
        case value(Value)
    }

    private let title: LocalizedStringKey
    private let target: Target
    private let content: () -> Content

    /// Opens a view that belongs to the card.
    init(
        _ title: LocalizedStringKey,
        @ViewBuilder destination: @escaping () -> Destination,
        @ViewBuilder content: @escaping () -> Content
    ) where Value == Never {
        self.title = title
        target = .destination(destination)
        self.content = content
    }

    /// Pushes a value, for a card that can go away while its screen is open. The matching
    /// `navigationDestination(for:)` must stand outside of the card.
    init(
        _ title: LocalizedStringKey, value: Value, @ViewBuilder content: @escaping () -> Content
    ) where Destination == Never {
        self.title = title
        target = .value(value)
        self.content = content
    }

    var body: some View {
        link
            .buttonStyle(CardPressStyle())
            .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var link: some View {
        switch target {
        case .destination(let destination): NavigationLink(destination: destination) { label }
        case .value(let value): NavigationLink(value: value) { label }
        }
    }

    private var label: some View {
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
}

#Preview {
    NavigationStack {
        ScrollView {
            NavigationCard("insights.yourDrinks.title") {
                Text(verbatim: "Detail")
            } content: {
                Text(verbatim: "Lager  3×").frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding([.horizontal, .top])
            NavigationCard("recovered.title", value: 1) {
                Text(verbatim: "Opened by value").frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal)
        }
        .navigationDestination(for: Int.self) { _ in Text(verbatim: "Detail") }
        .brandBackground()
    }
}
