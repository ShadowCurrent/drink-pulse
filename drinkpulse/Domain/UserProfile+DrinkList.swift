import Foundation

extension UserProfile {
    /// The built-in types that Add Drink does not list, as the categories of their rows: a stored
    /// `cognac` (from an imported file) counts as `brandy`, or no switch could show it again. Unknown
    /// values are ignored here and kept by `setHidden`.
    var hiddenTypes: Set<DrinkCategory> {
        Set(hiddenTypeValues.compactMap(DrinkCategory.init(rawValue:)).map(DrinkTypeGroup.pickerCategory(for:)))
    }

    /// Changes nothing, not even the clock, when the type already is as asked.
    func setHidden(_ isHidden: Bool, type: DrinkCategory) {
        let row = DrinkTypeGroup.pickerCategory(for: type)
        var types = hiddenTypes
        guard types.contains(row) != isHidden else { return }
        if isHidden { types.insert(row) } else { types.remove(row) }
        let unknown = hiddenTypeValues.filter { DrinkCategory(rawValue: $0) == nil }
        hiddenTypeValues = unknown.union(types.map(\.rawValue))
        touch()
    }

    /// An unknown stored value works as the default. Setting it does not `touch()`, like the stored
    /// properties: Settings writes through `touchingBinding`.
    var templateLayout: TemplateLayout {
        get { TemplateLayout(rawValue: templateLayoutRaw) ?? .ownSection }
        set { templateLayoutRaw = newValue.rawValue }
    }

    /// Every stored value, unknown ones included, as a backup file holds them. Setting them does not
    /// `touch()`. New values go through the same parser, so a separator in one cannot spoil the list.
    var hiddenTypeValues: Set<String> {
        get { Self.hiddenTypeValues(in: hiddenTypesRaw) }
        set { hiddenTypesRaw = Self.hiddenTypeValues(in: newValue.joined(separator: ",")).sorted().joined(separator: ",") }
    }

    private static func hiddenTypeValues(in raw: String) -> Set<String> {
        Set(raw.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
    }
}
