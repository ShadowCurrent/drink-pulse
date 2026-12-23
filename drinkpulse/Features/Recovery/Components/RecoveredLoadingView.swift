import SwiftUI

/// While a copy is read. No number shows before the content is known.
struct RecoveredLoadingView: View {
    var body: some View {
        ProgressView { Text(String(localized: "recovered.loading")).foregroundStyle(Color.dpSecondaryText) }
            .multilineTextAlignment(.center)
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .brandBackground()
    }
}

#Preview("Light") { NavigationStack { RecoveredLoadingView() } }
#Preview("Dark, AX5") {
    NavigationStack { RecoveredLoadingView() }
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility5)
}
