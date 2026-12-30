import SwiftUI

/// The icons of a template as a grid in one card, pushed by the template form. A tap picks an icon; the
/// caller closes the page, as with the type list.
///
/// A `LazyVGrid` because only it has adaptive columns: six at the default text size, fewer and larger
/// ones at the accessibility sizes.
struct TemplateIconPicker: View {
    let current: String
    let onSelect: (String) -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var cellSize: CGFloat = 48

    var body: some View {
        Form {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: cellSize), spacing: 8)], spacing: 8) {
                ForEach(TemplateIcons.choices(including: current), id: \.self) { cell($0) }
            }
            .padding(.vertical, 4)
            .brandRowBackground()
        }
        .brandListBackground()
        .navigationTitle(TemplateText.icon)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The ring marks the current icon by shape too, not only by colour.
    private func cell(_ icon: String) -> some View {
        let isSelected = icon == current
        let shape = RoundedRectangle(cornerRadius: 12)
        return Button {
            onSelect(icon)
        } label: {
            DecorativeEmoji(emoji: icon, baseSize: 30)
                .frame(maxWidth: .infinity, minHeight: cellSize)
                .background(isSelected ? AnyShapeStyle(.tint.opacity(0.15)) : AnyShapeStyle(.clear), in: shape)
                .overlay { if isSelected { shape.strokeBorder(.tint, lineWidth: 3) } }
                .contentShape(shape)
        }
        // Several buttons in one row: without a style of its own a tap on the row would press them all.
        .buttonStyle(.plain)
        .accessibilityLabel(TemplateIcons.name(of: icon))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("templateForm.icon.option")
    }
}

private struct TemplateIconPickerPreview: View {
    @State var icon = "🍷"

    var body: some View {
        NavigationStack { TemplateIconPicker(current: icon) { icon = $0 } }
    }
}

#Preview("Light") { TemplateIconPickerPreview() }
#Preview("Dark") { TemplateIconPickerPreview().preferredColorScheme(.dark) }
#Preview("Icon from an import") { TemplateIconPickerPreview(icon: "🐻") }
#Preview("AX5") { TemplateIconPickerPreview().dynamicTypeSize(.accessibility5) }
