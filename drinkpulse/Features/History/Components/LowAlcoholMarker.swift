import SwiftUI

/// The small capsule next to the name of a drink with little or no alcohol. Grey, so it does not
/// look like a button. The row speaks the strength, so the capsule itself is not spoken.
struct LowAlcoholMarker: View {
    let choice: LowAlcoholChoice

    var body: some View {
        Text(choice.label)
            .font(.caption)
            .monospacedDigit()
            .foregroundStyle(Color.dpSecondaryText)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(Color(.tertiarySystemFill), in: .capsule)
            .fixedSize()
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        ForEach(LowAlcoholChoice.allCases, id: \.self) { LowAlcoholMarker(choice: $0) }
    }
}

#Preview("Dark · AX5") {
    VStack {
        ForEach(LowAlcoholChoice.allCases, id: \.self) { LowAlcoholMarker(choice: $0) }
    }
    .preferredColorScheme(.dark)
    .dynamicTypeSize(.accessibility5)
}
