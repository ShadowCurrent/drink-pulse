import SwiftUI

/// Press feedback for a card that is a whole `NavigationLink` (Insights "Your drinks"): while
/// pressed, a faint fill darkens the card in its `CardMetrics` shape, like the tappable cards in
/// the Health Summary. Only the fill changes, with no scale or offset, so there is no motion to
/// reduce (`ButtonStyleConfiguration.isPressed`, SwiftUI docs).
struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                if configuration.isPressed {
                    RoundedRectangle(cornerRadius: CardMetrics.cornerRadius)
                        .fill(Color(uiColor: .systemFill))
                        .allowsHitTesting(false)
                }
            }
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            NavigationLink { Text(verbatim: "Detail") } label: {
                GroupBox(label: CardTitle("insights.yourDrinks.title")) { Text(verbatim: "Lager  3×") }
            }
            .buttonStyle(CardPressStyle())
            .padding()
        }
        .brandBackground()
    }
}
