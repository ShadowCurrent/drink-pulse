import Foundation

/// The texts of the questions about unsaved changes in Add Drink and Edit Drink.
enum UnsavedChangesText {
    static var addTitle: String { String(localized: "unsaved.add.title") }
    static var addMessage: String { String(localized: "unsaved.add.message") }
    static var editTitle: String { String(localized: "unsaved.edit.title") }
    static var editMessage: String { String(localized: "unsaved.edit.message") }
    static var back: String { String(localized: "unsaved.back") }
    static var discard: String { String(localized: "unsaved.discard") }
}
