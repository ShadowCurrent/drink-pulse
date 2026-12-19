import SwiftUI

/// Two shortcuts under the serving wheels. At most one is on; a tap on that one turns it off. Off
/// they look like the date capsules below, on like `ReminderDaysRow`. At accessibility sizes they
/// are stacked, with a checkmark.
struct LowAlcoholRow: View {
    let selection: LowAlcoholChoice?
    let onTap: (LowAlcoholChoice) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // One title in both layouts: swapping it made the audit report `dynamicType`.
        DPAdaptiveStack(spacing: typeSize.isAccessibilitySize ? 8 : 6) {
            Text(String(localized: "addDrink.lowAlcohol"))
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(LowAlcoholChoice.allCases, id: \.self) { button($0) }
        }
        .padding(.vertical, typeSize.isAccessibilitySize ? 4 : 0)
        .accessibilityElement(children: .contain)
    }

    private func label(_ choice: LowAlcoholChoice) -> some View {
        HStack {
            Text(choice.label).monospacedDigit().fixedSize()
            if typeSize.isAccessibilitySize {
                Spacer(minLength: 8)
                // Keeps its space when hidden, so a tap never reflows the text.
                Image(systemName: "checkmark")
                    .imageScale(.small)
                    .opacity(selection == choice ? 1 : 0)
            }
        }
        .padding(.horizontal, typeSize.isAccessibilitySize ? 20 : 12)
        .padding(.vertical, typeSize.isAccessibilitySize ? 8 : 6)
    }

    private func button(_ choice: LowAlcoholChoice) -> some View {
        let isOn = selection == choice
        return Button {
            onTap(choice)
        } label: {
            label(choice)
                .foregroundStyle(isOn ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
                .background(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.tertiarySystemFill)), in: .capsule)
                // The capsule is as low as the date capsules; the tap area is not.
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.spokenLabel)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier(choice == .zero ? "drinkForm.zero" : "drinkForm.low")
    }
}

private struct LowAlcoholRowPreview: View {
    @State var selection: LowAlcoholChoice?

    var body: some View {
        Form {
            LowAlcoholRow(selection: selection) { selection = selection == $0 ? nil : $0 }
                .brandRowBackground()
        }
        .brandListBackground()
    }
}

#Preview("None on") { LowAlcoholRowPreview() }
#Preview("0.0% · Dark") { LowAlcoholRowPreview(selection: .zero).preferredColorScheme(.dark) }
#Preview("Up to 0.5% · AX5") { LowAlcoholRowPreview(selection: .low).dynamicTypeSize(.accessibility5) }
