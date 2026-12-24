import SwiftUI

/// A copy that cannot be read (D-08): what the user can still do with its files. It names no
/// cause, because the app does not know one, and shows no numbers.
struct RecoveredUnreadableView: View {
    let isHandled: Bool
    var status: RecoveredStatus?
    let isBusy: Bool
    let actions: RecoveredCopyActions

    private enum Anchor { case status }

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView {
                if let status {
                    GroupBox {
                        RecoveredStatusLabel(status: status).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal)
                    .id(Anchor.status)
                }
                ContentUnavailableView {
                    Label(String(localized: "recovered.unreadable.title"), systemImage: "questionmark.folder")
                } description: {
                    Text(String(localized: "recovered.unreadable.message")).foregroundStyle(Color.dpSecondaryText)
                } actions: {
                    buttons.font(.headline).controlSize(.large).disabled(isBusy)
                }
            }
            .brandBackground()
            .onChange(of: status) { _, new in if new != nil { scroll.scrollTo(Anchor.status) } }
        }
    }

    @ViewBuilder private var buttons: some View {
        Button(String(localized: "recovered.action.saveFiles"), action: actions.saveFiles)
            .buttonStyle(.borderedProminent)
            .tint(Brand.accentFill)
            .accessibilityIdentifier("recovered.saveFiles")
        Group {
            Button(String(localized: "recovered.action.retry"), action: actions.retry)
                .accessibilityIdentifier("recovered.retry")
            if !isHandled { RecoveredConfirmButton(kind: .dismissNow, action: actions.dismiss) }
            RecoveredConfirmButton(kind: .delete(drinks: nil), action: actions.delete)
        }
        .buttonStyle(.bordered)
    }
}

extension RecoveredUnreadableView {
    /// Nil for a readable copy, and while the copy is read.
    init?(_ copy: RecoveredCopyState, actions: RecoveredCopyActions) {
        guard case .unreadable = copy.content, copy.activity != .reading else { return nil }
        self.init(
            isHandled: copy.entry.handledAt != nil, status: copy.status, isBusy: copy.activity != nil, actions: actions
        )
    }
}
