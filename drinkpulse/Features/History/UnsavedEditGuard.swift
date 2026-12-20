import SwiftUI

/// With unsaved changes, replaces the system Back button of Edit Drink with one that asks first.
/// Hiding the system button also disables both swipes back (from the edge and across the page), so
/// a swipe does nothing until the drink is saved or put back to its stored values.
struct UnsavedEditGuard: ViewModifier {
    let hasChanges: Bool
    /// True while a field of the form has the focus.
    let isTyping: FocusState<Bool>.Binding

    @Environment(\.historyNavigation) private var navigation
    @State private var asksToDiscard = false

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden(hasChanges)
            .toolbar {
                if hasChanges {
                    ToolbarItem(placement: .topBarLeading) { backButton }
                }
            }
    }

    private var backButton: some View {
        Button {
            // At AX5 the message does not fit above the keyboard.
            isTyping.wrappedValue = false
            asksToDiscard = true
        } label: {
            Label(UnsavedChangesText.back, systemImage: "chevron.backward")
        }
        .accessibilityIdentifier("editDrink.guardedBack")
        .confirmationDialog(
            UnsavedChangesText.editTitle,
            isPresented: $asksToDiscard,
            titleVisibility: .visible
        ) {
            Button(UnsavedChangesText.discard, role: .destructive) { navigation.pop() }
        } message: {
            Text(UnsavedChangesText.editMessage)
        }
    }
}

#Preview("With changes") {
    @Previewable @FocusState var isTyping: Bool
    NavigationStack {
        Form { Text(verbatim: "Edit Drink") }
            .navigationTitle(String(localized: "editDrink.title"))
            .navigationBarTitleDisplayMode(.inline)
            .modifier(UnsavedEditGuard(hasChanges: true, isTyping: $isTyping))
    }
}
