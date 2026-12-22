import SwiftUI

/// The last result of an action, first on the screen. A symbol and text, never colour alone.
struct RecoveredStatusSection: View {
    let status: RecoveredStatus

    var body: some View {
        Section {
            Label {
                Text(status.text).foregroundStyle(status.kind == .failure ? Color.dpDeniedText : Color.primary)
            } icon: {
                switch status.kind {
                case .success: Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.accent)
                case .failure: Image(systemName: "exclamationmark.circle").foregroundStyle(Color.dpDeniedText)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("recovered.status")
        }
    }
}

#Preview {
    Form {
        RecoveredStatusSection(status: RecoveredStatus(kind: .success, text: "Backup saved."))
        RecoveredStatusSection(status: RecoveredStatus(kind: .failure, text: RecoveredDataText.restoreFailed))
    }
}
