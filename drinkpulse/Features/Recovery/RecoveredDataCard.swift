import SwiftUI

/// The first card of Today while a recovered copy waits for the user (REC-07, D-02 to D-04). One
/// card for all copies, so the hero stays near the top. It has no close button: it goes away when
/// the last copy is handled. The screen it opens is registered outside of it, in `DashboardView`.
struct RecoveredDataCard: View {
    @Environment(\.recoveredData) private var model

    var body: some View {
        if let copies = model?.unhandled, let first = copies.first,
           let text = RecoveredDataText().cardText(for: copies.compactMap(\.content)) {
            NavigationCard("recovered.title", value: copies.count == 1 ? RecoveredDataRoute.copy(first.id) : .list) {
                DPAdaptiveStack(spacing: 12) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.title2)
                        .foregroundStyle(Color.dpSecondaryText)
                        .accessibilityHidden(true)
                    Text(text)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .accessibilityIdentifier("today.recoveredData")
        }
    }
}

#if DEBUG
@MainActor
private func cards() -> some View {
    let situations: [[RecoveredCopyState]] = [
        [.sample()], [.sample(drinks: 0)], [.unreadableSample()], [.sample(), .unreadableSample()],
    ]
    return NavigationStack {
        ScrollView {
            VStack(spacing: 16) {
                ForEach(situations.indices, id: \.self) { index in
                    RecoveredDataCard().environment(\.recoveredData, RecoveredDataModel(previewCopies: situations[index]))
                }
            }
            .padding()
        }
        .brandBackground()
    }
}

#Preview("Every situation") { cards() }

#Preview("Every situation, Dark") { cards().preferredColorScheme(.dark) }

#Preview("12,345 drinks, AX5") {
    ScrollView { RecoveredDataCard().padding() }
        .brandBackground()
        .environment(\.recoveredData, RecoveredDataModel(previewCopies: [.sample(drinks: 12_345)]))
        .dynamicTypeSize(.accessibility5)
}
#endif
