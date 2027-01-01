import SwiftUI

/// Knows whether a form is open in a sheet of a screen. A sheet of the shell would replace it without a
/// question, and what the user entered would be lost.
@MainActor
final class OpenForms {
    /// Stands for one form on screen; the form owns it.
    final class Form {}

    /// Weak, so that a form that goes away without `closed` cannot block Add Drink until the next start.
    private weak var form: Form?

    var isFormOpen: Bool { form != nil }

    func opened(_ form: Form) { self.form = form }

    /// Does nothing when another form has opened in the meantime.
    func closed(_ form: Form) {
        if self.form === form { self.form = nil }
    }
}

extension EnvironmentValues {
    /// Created by the shell and passed on through `ShellEnvironment`. Nil in previews.
    @Entry var openForms: OpenForms?
}

extension View {
    /// Put this on the root of a form that is shown in a sheet.
    func countsAsOpenForm() -> some View { modifier(OpenFormReport()) }
}

private struct OpenFormReport: ViewModifier {
    @Environment(\.openForms) private var openForms
    @State private var form = OpenForms.Form()

    func body(content: Content) -> some View {
        content
            .onAppear { openForms?.opened(form) }
            .onDisappear { openForms?.closed(form) }
    }
}
