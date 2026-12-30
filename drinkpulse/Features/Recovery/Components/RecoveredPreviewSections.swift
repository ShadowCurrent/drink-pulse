import SwiftUI

/// What the copy holds, and how it compares with the data in the app (D-10): numbers only.
struct RecoveredPreviewSections: View {
    let preview: RecoveredPreview

    private let text = RecoveredDataText()

    var body: some View {
        Section {
            RecoveredValueRow(
                String(localized: "recovered.preview.drinks"), count: preview.drinks, identifier: "recovered.drinks"
            )
            if let range = preview.dateRange {
                let dates = text.dates(range)
                RecoveredValueRow(
                    title: String(localized: "recovered.preview.dates"), value: dates.shown, spokenValue: dates.spoken,
                    identifier: "recovered.dates"
                )
            }
            if preview.drinks == 0, preview.templates > 0 {
                RecoveredValueRow(
                    String(localized: "recovered.preview.templates"), count: preview.templates,
                    identifier: "recovered.templates"
                )
            }
            RecoveredValueRow(
                title: String(localized: "recovered.preview.profile"),
                value: preview.hasProfile
                    ? String(localized: "recovered.preview.profile.included")
                    : String(localized: "recovered.preview.profile.notIncluded"),
                identifier: "recovered.profile"
            )
        } header: {
            header(String(localized: "recovered.preview.contents"))
        }

        Section {
            RecoveredValueRow(
                String(localized: "recovered.preview.new"), count: preview.new, isEmphasized: true,
                identifier: "recovered.new"
            )
            RecoveredValueRow(
                String(localized: "recovered.preview.existing"), count: preview.existing, identifier: "recovered.existing"
            )
            if preview.rejected > 0 {
                RecoveredValueRow(
                    String(localized: "recovered.preview.rejected"), count: preview.rejected,
                    identifier: "recovered.rejected"
                )
            }
            if preview.rejectedTemplates > 0 {
                RecoveredValueRow(
                    String(localized: "recovered.preview.rejectedTemplates"), count: preview.rejectedTemplates,
                    identifier: "recovered.rejectedTemplates"
                )
            }
        } header: {
            header(String(localized: "recovered.preview.comparison"))
        } footer: {
            Text(text.comparisonFooter(preview)).foregroundStyle(Color.dpSecondaryText)
        }
    }

    private func header(_ title: String) -> some View {
        Text(title).foregroundStyle(Color.dpSecondaryText)
    }
}

#if DEBUG
#Preview { Form { RecoveredPreviewSections(preview: .sample()) } }
#endif
