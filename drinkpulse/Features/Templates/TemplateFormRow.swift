import SwiftUI

/// A row of the template form that opens a page, with the look of the type row in Edit Drink. With an
/// `icon` it shows that instead of the value, which is then only spoken.
struct TemplateFormRow: View {
    let title: String
    let value: String
    var icon: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            LabeledContent(title) {
                HStack {
                    if let icon {
                        DecorativeEmoji(emoji: icon, baseSize: 22, relativeTo: .body)
                    } else {
                        Text(value)
                    }
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(Color.primary)
        }
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}

private struct TemplateFormRowPreview: View {
    var body: some View {
        Form {
            Group {
                TemplateFormRow(title: "Type", value: "Fortified Wine") {}
                TemplateFormRow(title: "Icon", value: "Wine glass", icon: "🍷") {}
            }
            .brandRowBackground()
        }
        .brandListBackground()
    }
}

#Preview("Light") { TemplateFormRowPreview() }
#Preview("Dark") { TemplateFormRowPreview().preferredColorScheme(.dark) }
#Preview("AX5") { TemplateFormRowPreview().dynamicTypeSize(.accessibility5) }
