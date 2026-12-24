import SwiftUI

/// The one prominent button of the screen. It starts at once, because a restore only adds data.
/// Without anything to add there is no button.
struct RecoveredRestoreSection: View {
    let offer: RecoveredPreview.Offer
    let isRestoring: Bool
    let isDisabled: Bool
    let restore: () -> Void

    var body: some View {
        if let label = RecoveredDataText().restoreLabel(offer) {
            Section {
                Button(action: restore) {
                    HStack(spacing: 8) {
                        if isRestoring { ProgressView().accessibilityHidden(true) }
                        Text(isRestoring ? String(localized: "recovered.restore.inProgress") : label)
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Brand.accentFill)
                .controlSize(.large)
                .disabled(isDisabled)
                .accessibilityLabel(isRestoring ? String(localized: "recovered.restore.inProgress.spoken") : label)
                .accessibilityIdentifier("recovered.restore")
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
    }
}

#Preview {
    Form {
        RecoveredRestoreSection(offer: .drinks(37), isRestoring: false, isDisabled: false) {}
        RecoveredRestoreSection(offer: .drinks(37), isRestoring: true, isDisabled: true) {}
        RecoveredRestoreSection(offer: .profile, isRestoring: false, isDisabled: true) {}
    }
    .brandListBackground()
}
