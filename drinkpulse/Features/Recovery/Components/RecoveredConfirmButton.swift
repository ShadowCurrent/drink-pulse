import SwiftUI

/// Dismiss or Delete: a button with its confirmation. The dialog belongs to the control that opens
/// it (HIG Action sheets), so Cancel comes from the system.
struct RecoveredConfirmButton: View {
    enum Kind {
        /// The date the copy would be deleted after.
        case dismiss(deletedAfter: Date)
        /// The number of drinks in the copy, nil when it is not known.
        case delete(drinks: Int?)
    }

    let kind: Kind
    let action: () -> Void

    @State private var isConfirming = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(role: role) { isConfirming = true } label: { label }
            .accessibilityIdentifier(identifier)
            .confirmationDialog(question, isPresented: $isConfirming, titleVisibility: .visible) {
                Button(title, role: role, action: action).accessibilityIdentifier(identifier + ".confirm")
            } message: {
                Text(message)
            }
    }

    /// The red of the system is below 4.5:1 on a white row; the failure red of the app is above it.
    /// A color set here does not dim by itself, so the disabled button keeps the style of the system.
    @ViewBuilder private var label: some View {
        switch kind {
        case .dismiss: Text(title)
        case .delete: Text(title).foregroundStyle(isEnabled ? AnyShapeStyle(Color.dpDeniedText) : AnyShapeStyle(.primary))
        }
    }

    private var title: String {
        switch kind {
        case .dismiss: String(localized: "recovered.action.dismiss")
        case .delete: String(localized: "recovered.action.delete")
        }
    }

    private var question: String {
        switch kind {
        case .dismiss: String(localized: "recovered.dismiss.title")
        case .delete: String(localized: "recovered.delete.title")
        }
    }

    private var message: String {
        switch kind {
        case .dismiss(let date): RecoveredDataText().dismissMessage(deletedAfter: date)
        case .delete(let drinks): RecoveredDataText().deleteMessage(drinks: drinks)
        }
    }

    private var role: ButtonRole? {
        if case .delete = kind { .destructive } else { nil }
    }

    private var identifier: String {
        switch kind {
        case .dismiss: "recovered.dismiss"
        case .delete: "recovered.delete"
        }
    }
}

extension RecoveredConfirmButton.Kind {
    /// Dismissing starts the 30 days now.
    static var dismissNow: Self { .dismiss(deletedAfter: .now.addingTimeInterval(RecoveryRetention.snapshotRetention)) }
}

#Preview {
    Form {
        RecoveredConfirmButton(kind: .dismissNow) {}
        RecoveredConfirmButton(kind: .delete(drinks: 142)) {}
    }
}

#Preview("Disabled") {
    Form {
        RecoveredConfirmButton(kind: .dismissNow) {}
        RecoveredConfirmButton(kind: .delete(drinks: 142)) {}
        Group {
            RecoveredConfirmButton(kind: .dismissNow) {}
            RecoveredConfirmButton(kind: .delete(drinks: 142)) {}
        }
        .disabled(true)
        Section {
            RecoveredConfirmButton(kind: .delete(drinks: 142)) {}
            RecoveredConfirmButton(kind: .delete(drinks: 142)) {}.disabled(true)
        }
        .buttonStyle(.bordered)
    }
}
