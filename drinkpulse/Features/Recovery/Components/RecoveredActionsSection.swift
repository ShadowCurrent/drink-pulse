import SwiftUI

/// Export, Dismiss and Delete of a readable copy, under the preview and under the summary.
struct RecoveredActionsSection: View {
    let drinks: Int
    let isHandled: Bool
    /// Nil when the summary above already names the date.
    let deletedAfter: Date?
    /// False while the restored drinks are written to Apple Health.
    var canDelete = true
    let actions: RecoveredCopyActions

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Section {
            Button(action: actions.export) {
                Label {
                    Text(String(localized: "recovered.action.export"))
                } icon: {
                    // Dropped at accessibility sizes, as in the drink type rows: beside large text it takes the width.
                    if !dynamicTypeSize.isAccessibilitySize { Image(systemName: "square.and.arrow.up") }
                }
                // A label with an icon does not dim by itself in a disabled row.
                .foregroundStyle(isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
            }
            .accessibilityIdentifier("recovered.export")
            if !isHandled { RecoveredConfirmButton(kind: .dismissNow, action: actions.dismiss) }
        } footer: {
            Text(String(localized: "settings.data.export.privacyNote")).foregroundStyle(Color.dpSecondaryText)
        }

        Section {
            RecoveredConfirmButton(kind: .delete(drinks: drinks), action: actions.delete).disabled(!canDelete)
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

#Preview("Disabled") {
    Form {
        RecoveredActionsSection(drinks: 142, isHandled: false, deletedAfter: nil, actions: RecoveredCopyActions())
        RecoveredActionsSection(drinks: 142, isHandled: false, deletedAfter: nil, actions: RecoveredCopyActions())
            .disabled(true)
    }
}
