import SwiftUI

/// Export, Dismiss and Delete of a readable copy, under the preview and under the summary.
struct RecoveredActionsSection: View {
    let drinks: Int
    let isHandled: Bool
    /// Nil when the summary above already names the date.
    let deletedAfter: Date?
    let actions: RecoveredCopyActions

    var body: some View {
        Section {
            Button(action: actions.export) {
                Label(String(localized: "recovered.action.export"), systemImage: "square.and.arrow.up")
            }
            .accessibilityIdentifier("recovered.export")
            if !isHandled { RecoveredConfirmButton(kind: .dismissNow, action: actions.dismiss) }
        } footer: {
            Text(String(localized: "settings.data.export.privacyNote")).foregroundStyle(Color.dpSecondaryText)
        }

        Section {
            RecoveredConfirmButton(kind: .delete(drinks: drinks), action: actions.delete)
        } footer: {
            if let deletedAfter {
                Text(RecoveredDataText().deletedAfterFooter(deletedAfter)).foregroundStyle(Color.dpSecondaryText)
            }
        }
    }
}

#Preview {
    Form {
        RecoveredActionsSection(drinks: 142, isHandled: false, deletedAfter: nil, actions: RecoveredCopyActions())
    }
}

#Preview("Handled") {
    Form {
        RecoveredActionsSection(drinks: 142, isHandled: true, deletedAfter: .now, actions: RecoveredCopyActions())
    }
}
