import Foundation
import Testing
@testable import drinkpulse

/// Every text of the feature exists in the catalog. A missing key would show the key itself.
@MainActor
struct TemplateTextTests {

    @Test func texts_equalTheTable() {
        let texts: [(String, String)] = [
            (TemplateText.section, "My Templates"),
            (TemplateText.shortAction, "Template"),
            (TemplateText.saveAction, "Save as Template"),
            (TemplateText.add, "Add Template"),
            (TemplateText.new, "New Template"),
            (TemplateText.edit, "Edit Template"),
            (TemplateText.name, "Name"),
            (TemplateText.namePlaceholder, "Required"),
            (TemplateText.icon, "Icon"),
            (TemplateText.notesPlaceholder, "e.g. From the shop on the corner"),
            (TemplateText.optionalFooter, "Price and notes are filled in every time you log this drink."),
            (TemplateText.show, "Show in Add Drink"),
            (TemplateText.delete, "Delete Template"),
            (TemplateText.deleteTitle, "Delete This Template?"),
            (TemplateText.deleteMessage, "Drinks you logged with it stay in your history."),
            (TemplateText.saveFailedTitle, "Couldn't Save"),
            (TemplateText.saveFailedMessage, "The change was not saved. Please try again."),
            (TemplateText.switchFooter, "Saves this drink to My Templates too. Price and notes are not included."),
            (TemplateText.switchNeedsName, "Enter a name to save this drink as a template."),
            (TemplateText.switchFailedTitle, "Couldn't Save Template"),
            (TemplateText.switchFailedMessage,
             "The template may not have been saved. If it isn't in My Templates, "
                + "you can create it from this drink in History."),
            (UnsavedChangesText.editTitle, "Discard Your Changes?"),
            (UnsavedChangesText.templateMessage, "The changes to this template haven’t been saved."),
            (TemplateText.drinkListTitle, "Drink List"),
            (TemplateText.drinkListFooter,
             "Hidden types and templates can still appear in Recent and in search results."),
            (TemplateText.editHint, "Opens the template editor"),
            (TemplateText.layout, "Show Templates"),
            (TemplateText.layoutName(.ownSection), "In Their Own Section"),
            (TemplateText.layoutName(.byCategory), "By Category"),
            (TemplateText.recent, "Recent"),
            (TemplateText.allHidden,
             "All types and templates are hidden. Search for a drink, or show them again in Settings > Drink List."),
        ]
        for (text, expected) in texts { #expect(text == expected) }
    }

    @Test(arguments: [
        ("beerMug", "Beer mug"), ("beerMugs", "Beer mugs"), ("wineGlass", "Wine glass"),
        ("champagneGlasses", "Champagne glasses"), ("champagneBottle", "Bottle with popping cork"),
        ("martiniGlass", "Martini glass"), ("tropicalDrink", "Tropical drink"), ("tumbler", "Tumbler glass"),
        ("sake", "Sake bottle and cup"), ("pouringGlass", "Pouring glass"), ("cup", "Cup with straw"),
        ("hotDrink", "Hot drink"), ("bubbles", "Bubbles"), ("iceCube", "Ice cube"), ("apple", "Green apple"),
        ("grapes", "Grapes"), ("lemon", "Lemon"), ("cherries", "Cherries"), ("peach", "Peach"),
        ("coconut", "Coconut"), ("herb", "Herb"), ("grain", "Grain"), ("cactus", "Cactus"),
        ("lightning", "Lightning bolt"),
    ])
    func iconName_existsInTheCatalog(id: String, name: String) {
        #expect(Bundle.main.localizedString(forKey: "templates.icon.\(id)", value: nil, table: nil) == name)
    }
}
