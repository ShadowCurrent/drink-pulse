import SwiftUI

extension View {
    /// Adds a hide-keyboard button above the software keyboard while `isFocused` is true.
    /// Each field owns its focus state, so only the focused field contributes the button.
    func keyboardDismissButton(_ isFocused: FocusState<Bool>.Binding) -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                if isFocused.wrappedValue {
                    Spacer()
                    Button(String(localized: "keyboard.hide"),
                           systemImage: "keyboard.chevron.compact.down") {
                        isFocused.wrappedValue = false
                    }
                    .labelStyle(.iconOnly)
                    .tint(.primary)
                    .accessibilityIdentifier("keyboard.hide")
                }
            }
        }
    }
}
