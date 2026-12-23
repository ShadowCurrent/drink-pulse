import SwiftUI

/// A readable copy: preview or summary, then what the user can do. It renders plain values only,
/// so a JSON backup can feed it in Phase 15.1 (D-01).
struct RecoveredDataForm: View {
    struct Content: Equatable {
        /// Nil while the app's own data could not be read; the actions stay available then.
        var preview: RecoveredPreview?
        /// Takes the place of the preview.
        var result: RestoreResult?
        var status: RecoveredStatus?
        var health = RecoveredHealthState.hidden
        /// All drinks of the copy.
        var drinks = 0
        var isHandled = false
        var deletedAfter: Date?
        var activity: RecoveredCopyState.Activity?
    }

    let content: Content
    let actions: RecoveredCopyActions

    private enum Anchor { case status, summary }

    @AccessibilityFocusState private var isSummaryFocused: Bool

    var body: some View {
        ScrollViewReader { scroll in
            Form {
                Group {
                    if let status = content.status {
                        RecoveredStatusSection(status: status).id(Anchor.status)
                    }
                    if let result = content.result {
                        RecoveredSummarySection(
                            result: result, deletedAfter: content.deletedAfter, isFocused: $isSummaryFocused
                        )
                        .id(Anchor.summary)
                        RecoveredHealthSection(
                            state: content.health, add: actions.addToHealth, decline: actions.declineHealth
                        )
                    } else if let preview = content.preview {
                        RecoveredPreviewSections(preview: preview)
                    }
                }
                .brandRowBackground()

                if content.result == nil, let preview = content.preview {
                    RecoveredRestoreSection(
                        offer: preview.offer, isRestoring: content.activity == .restoring,
                        isDisabled: content.activity != nil, restore: actions.restore
                    )
                }

                RecoveredActionsSection(
                    drinks: content.drinks, isHandled: content.isHandled,
                    deletedAfter: content.result == nil ? content.deletedAfter : nil,
                    canDelete: content.health != .writing, actions: actions
                )
                .brandRowBackground()
                .disabled(content.activity != nil)
            }
            .brandListBackground()
            // The button can be far below: show what came of it.
            .onChange(of: content.status) { _, new in if new != nil { scroll.scrollTo(Anchor.status) } }
            .onChange(of: content.result) { _, new in
                guard new != nil else { return }
                scroll.scrollTo(Anchor.summary)
                isSummaryFocused = true
            }
        }
    }
}

extension RecoveredDataForm.Content {
    /// Nil while there is nothing to show yet.
    init?(_ copy: RecoveredCopyState) {
        guard let records = copy.records, copy.activity != .reading, !copy.needsPreview else { return nil }
        self.init(
            preview: copy.preview, result: copy.result, status: copy.status, health: copy.health,
            drinks: records.events.count, isHandled: copy.entry.handledAt != nil, deletedAfter: copy.entry.deletedAfter, activity: copy.activity
        )
    }
}
