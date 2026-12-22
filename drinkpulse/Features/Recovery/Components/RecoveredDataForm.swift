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
        var deletedAfter: Date?
        var activity: RecoveredCopyState.Activity?
    }

    let content: Content
    let restore: () -> Void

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
                    } else if let preview = content.preview {
                        RecoveredPreviewSections(preview: preview)
                    }
                }
                .brandRowBackground()

                if content.result == nil, let preview = content.preview {
                    RecoveredRestoreSection(
                        offer: preview.offer, isRestoring: content.activity == .restoring,
                        isDisabled: content.activity != nil, restore: restore
                    )
                }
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
        guard copy.records != nil, copy.activity != .reading, !copy.needsPreview else { return nil }
        self.init(
            preview: copy.preview, result: copy.result, status: copy.status,
            deletedAfter: copy.entry.deletedAfter, activity: copy.activity
        )
    }
}
