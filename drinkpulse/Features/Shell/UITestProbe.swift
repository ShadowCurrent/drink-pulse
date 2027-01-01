import SwiftUI

/// A value of the shell that UI tests read from the label. Shown only with `UITestSeed.isActive`.
/// One point, non-text element: a 1 point Text is reported by the accessibility audit (contrast,
/// dynamicType).
struct UITestProbe: View {
    let identifier: String
    let label: String

    var body: some View {
        Color.clear
            .frame(width: 1, height: 1)
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier(identifier)
            .accessibilityLabel(label)
    }
}

#Preview { UITestProbe(identifier: "probe", label: "1") }
