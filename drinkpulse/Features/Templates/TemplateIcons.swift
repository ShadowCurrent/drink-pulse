import Foundation

/// The icons a template can have: a fixed set with the icon of every type, each with a spoken name.
enum TemplateIcons {
    static var all: [String] { names.map(\.icon) }

    /// The set, with `current` first when it is not part of it, which only an import can cause.
    static func choices(including current: String) -> [String] {
        all.contains(current) ? all : [current] + all
    }

    /// The name for VoiceOver. An icon outside the set has none, so it is spoken as the emoji it is.
    static func name(of icon: String) -> String {
        names.first { $0.icon == icon }.map { String(localized: $0.name) } ?? icon
    }

    private static let names: [(icon: String, name: String.LocalizationValue)] = [
        ("🍺", "templates.icon.beerMug"),
        ("🍻", "templates.icon.beerMugs"),
        ("🍷", "templates.icon.wineGlass"),
        ("🥂", "templates.icon.champagneGlasses"),
        ("🍾", "templates.icon.champagneBottle"),
        ("🍸", "templates.icon.martiniGlass"),
        ("🍹", "templates.icon.tropicalDrink"),
        ("🥃", "templates.icon.tumbler"),
        ("🍶", "templates.icon.sake"),
        ("🫗", "templates.icon.pouringGlass"),
        ("🥤", "templates.icon.cup"),
        ("☕", "templates.icon.hotDrink"),
        ("🫧", "templates.icon.bubbles"),
        ("🧊", "templates.icon.iceCube"),
        ("🍏", "templates.icon.apple"),
        ("🍇", "templates.icon.grapes"),
        ("🍋", "templates.icon.lemon"),
        ("🍒", "templates.icon.cherries"),
        ("🍑", "templates.icon.peach"),
        ("🥥", "templates.icon.coconut"),
        ("🌿", "templates.icon.herb"),
        ("🌾", "templates.icon.grain"),
        ("🌵", "templates.icon.cactus"),
        ("⚡️", "templates.icon.lightning"),
    ]
}
