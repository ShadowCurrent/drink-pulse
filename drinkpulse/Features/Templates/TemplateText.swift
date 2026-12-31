import Foundation

/// The texts of the drink templates and of the drink list in Settings.
enum TemplateText {
    static var section: String { String(localized: "templates.section") }
    /// For the swipe action of a History row, which has little room.
    static var shortAction: String { String(localized: "templates.action.short") }
    static var saveAction: String { String(localized: "templates.action.save") }

    static var add: String { String(localized: "templates.add") }
    static var new: String { String(localized: "templates.new") }
    static var edit: String { String(localized: "templates.edit") }

    static var name: String { String(localized: "templates.name") }
    static var namePlaceholder: String { String(localized: "templates.namePlaceholder") }
    static var icon: String { String(localized: "templates.icon") }
    static var notesPlaceholder: String { String(localized: "templates.notesPlaceholder") }
    static var optionalFooter: String { String(localized: "templates.optional.footer") }
    static var show: String { String(localized: "templates.show") }

    static var delete: String { String(localized: "templates.delete") }
    static var deleteTitle: String { String(localized: "templates.delete.title") }
    static var deleteMessage: String { String(localized: "templates.delete.message") }

    static var saveFailedTitle: String { String(localized: "templates.saveFailed.title") }
    static var saveFailedMessage: String { String(localized: "templates.saveFailed.message") }

    static var switchFooter: String { String(localized: "templates.switch.footer") }
    static var switchNeedsName: String { String(localized: "templates.switch.needsName") }

    /// After a drink was logged and its template was not saved, or only later by the context itself.
    static var switchFailedTitle: String { String(localized: "templates.switch.failed.title") }
    static var switchFailedMessage: String { String(localized: "templates.switch.failed.message") }

    static var drinkListTitle: String { String(localized: "drinkList.title") }
    static var drinkListFooter: String { String(localized: "drinkList.footer") }
    static var editHint: String { String(localized: "drinkList.template.editHint") }
    static var layout: String { String(localized: "drinkList.layout") }
    static func layoutName(_ layout: TemplateLayout) -> String {
        switch layout {
        case .ownSection: String(localized: "drinkList.layout.ownSection")
        case .byCategory: String(localized: "drinkList.layout.byCategory")
        }
    }
    static var recent: String { String(localized: "drinkList.recent") }

    /// For the Add Drink list when no type and no template is visible.
    static var allHidden: String { String(localized: "addDrink.allHidden") }
}
