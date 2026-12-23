import SwiftUI

/// A symbol and text, never colour alone. One accessibility element.
struct RecoveredStatusLabel: View {
    let status: RecoveredStatus
    var identifier = "recovered.status"

    var body: some View {
        Label {
            Text(status.text).foregroundStyle(status.kind == .failure ? Color.dpDeniedText : Color.primary)
        } icon: {
            switch status.kind {
            case .success: Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.accent)
            case .failure: Image(systemName: "exclamationmark.circle").foregroundStyle(Color.dpDeniedText)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }
}

#Preview {
    VStack(alignment: .leading) {
        RecoveredStatusLabel(status: RecoveredStatus(kind: .success, text: RecoveredDataText.filesSaved))
        RecoveredStatusLabel(status: RecoveredStatus(kind: .failure, text: RecoveredDataText.filesFailed))
    }
    .padding()
}
