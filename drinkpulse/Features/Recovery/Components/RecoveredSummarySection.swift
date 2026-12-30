import SwiftUI

/// What a restore did, with the numbers of the saved merge (D-13). It replaces the preview on the
/// same screen; there is no alert.
struct RecoveredSummarySection: View {
    let result: RestoreResult
    let deletedAfter: Date?
    let isFocused: AccessibilityFocusState<Bool>.Binding

    var body: some View {
        Section {
            RecoveredValueRow(
                String(localized: "recovered.summary.added"), count: result.added, isEmphasized: true,
                identifier: "recovered.added"
            )
            RecoveredValueRow(
                String(localized: "recovered.summary.skippedCount"), count: result.skipped,
                identifier: "recovered.skipped"
            )
            if result.rejected > 0 {
                RecoveredValueRow(
                    String(localized: "recovered.preview.rejected"), count: result.rejected,
                    identifier: "recovered.rejected"
                )
            }
            if result.rejectedTemplates > 0 {
                RecoveredValueRow(
                    String(localized: "recovered.preview.rejectedTemplates"), count: result.rejectedTemplates,
                    identifier: "recovered.rejectedTemplates"
                )
            }
            if result.profileRestored {
                RecoveredValueRow(
                    title: String(localized: "recovered.preview.profile"),
                    value: String(localized: "recovered.summary.profileRestored"), identifier: "recovered.profile"
                )
            }
        } header: {
            Label {
                Text(String(localized: "recovered.summary.title")).foregroundStyle(Color.dpSecondaryText)
            } icon: {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Brand.accent)
            }
            .accessibilityFocused(isFocused)
        } footer: {
            Text(RecoveredDataText().summaryFooter(result, deletedAfter: deletedAfter))
                .foregroundStyle(Color.dpSecondaryText)
        }
    }
}

#if DEBUG
#Preview {
    @Previewable @AccessibilityFocusState var isFocused: Bool
    Form { RecoveredSummarySection(result: .sample(), deletedAfter: .now, isFocused: $isFocused) }
}
#endif
