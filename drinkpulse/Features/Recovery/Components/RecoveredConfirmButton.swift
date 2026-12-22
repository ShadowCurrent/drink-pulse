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

    var body: some View {
        Button(title, role: role) { isConfirming = true }
            .accessibilityIdentifier(identifier)
            .confirmationDialog(question, isPresented: $isConfirming, titleVisibility: .visible) {
                Button(title, role: role, action: action).accessibilityIdentifier(identifier + ".confirm")
            } message: {
                Text(message)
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
