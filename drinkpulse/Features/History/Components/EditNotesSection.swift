import SwiftUI

struct EditNotesSection: View {
    @Binding var notes: String
    var placeholder = String(localized: "editDrink.notesPlaceholder")
    var footer: String?
    var fieldIdentifier: String?

    @FocusState private var isFieldFocused: Bool

    private let maxLength = 500

    var body: some View {
        Section {
            TextField(
                placeholder,
                text: $notes,
                axis: .vertical
            )
            .lineLimit(3...6)
            .focused($isFieldFocused)
            .keyboardDismissButton($isFieldFocused)
            // A vertical-axis field reports its placeholder only while it is empty.
            .accessibilityLabel(String(localized: "editDrink.notes"))
            .accessibilityIdentifier(fieldIdentifier ?? "", isEnabled: fieldIdentifier != nil)
            .onChange(of: notes) { _, new in
                if new.count > maxLength {
                    notes = String(new.prefix(maxLength))
                }
            }
            if notes.count > 400 {
                HStack {
                    Spacer()
                    Text("\(notes.count)/\(maxLength)")
                        .font(.caption2)
                        .foregroundStyle(notes.count >= maxLength ? RiskLevel.exceeded.tone : .secondary)
                }
                .listRowSeparator(.hidden)
            }
        } header: {
            Text(String(localized: "editDrink.notes")).foregroundStyle(Color.dpSecondaryText)
        } footer: {
            if let footer { Text(footer).foregroundStyle(Color.dpSecondaryText) }
        }
    }
}

#Preview("Empty") {
    @Previewable @State var notes = ""
    return Form { EditNotesSection(notes: $notes) }
}

#Preview("Template form") {
    @Previewable @State var notes = ""
    return Form {
        EditNotesSection(
            notes: $notes, placeholder: TemplateText.notesPlaceholder, footer: TemplateText.optionalFooter)
    }
}

#Preview("With text") {
    @Previewable @State var notes = "Had a great evening with friends."
    return Form { EditNotesSection(notes: $notes) }
}
