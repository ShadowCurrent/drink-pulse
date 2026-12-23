import SwiftUI

/// The text of a button that deletes data, for use as the label of the button. The red of the
/// system is below 4.5:1 on a white row; the failure red of the app is above it.
struct DestructiveLabel: View {
    let title: String

    @Environment(\.isEnabled) private var isEnabled

    /// A color set here does not dim by itself, so the disabled button keeps the style of the system.
    var body: some View {
        Text(title)
            .foregroundStyle(isEnabled ? AnyShapeStyle(Color.dpDeniedText) : AnyShapeStyle(.primary))
    }
}

#Preview {
    Form {
        Button(role: .destructive) {} label: { DestructiveLabel(title: "Delete All Data") }
        Button(role: .destructive) {} label: { DestructiveLabel(title: "Delete All Data") }.disabled(true)
    }
}
