import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// The notes field shortens notes over 500 characters when they change. A template with longer notes, which
/// only an import can bring, must not have its form count that as an edit: the draft would then carry the
/// notes to the next drink. The rule is in the view, so the test shows the real form.
@MainActor
@Suite struct DrinkDetailInputTemplateNotesTests {
    private struct Page: View {
        @Environment(\.dismiss) private var dismiss
        let template: TemplateValues

        var body: some View {
            NavigationStack {
                DrinkDetailInputView(
                    preset: .preset(for: template.category), source: .template(template), dismissSheet: dismiss)
            }
        }
    }

    @Test func longNotesOfATemplate_doNotReachAnotherDrink() async throws {
        let notes = String(repeating: "n", count: 600)
        let template = AddDrinkDraftTemplateTests.template("Cellar Red", notes: notes)
        let draft = AddDrinkDraft()
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        // High enough for the whole form: a form builds only the rows on the screen.
        window.frame = CGRect(x: 0, y: 0, width: 402, height: 2400)
        window.rootViewController = UIHostingController(
            rootView: Page(template: template).environment(draft).modelContainer(container))
        window.isHidden = false
        defer { window.isHidden = true }

        var shown: String?
        for _ in 0..<50 where shown == nil {
            try await Task.sleep(for: .milliseconds(100))
            shown = notesText(in: window)
        }
        // Time for a change that the field would make after it appeared.
        try await Task.sleep(for: .milliseconds(500))
        #expect(notesText(in: window) == notes, "The form shows the notes as they are stored")
        #expect(!draft.hasChanges)
        #expect(draft.visit(.beer).notes.isEmpty)
    }

    private func notesText(in view: UIView) -> String? {
        let text = (view as? UITextView)?.text ?? (view as? UITextField)?.text
        if let text, text.hasPrefix("nnn") { return text }
        return view.subviews.lazy.compactMap { notesText(in: $0) }.first
    }
}
