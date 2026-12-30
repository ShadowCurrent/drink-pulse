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
        hiddenTypesRaw = unknown.union(types.map(\.rawValue)).sorted().joined(separator: ",")
        touch()
    }

    /// An unknown stored value works as the default. Setting it does not `touch()`, like the stored
    /// properties: Settings writes through `touchingBinding`.
    var templateLayout: TemplateLayout {
        get { TemplateLayout(rawValue: templateLayoutRaw) ?? .ownSection }
        set { templateLayoutRaw = newValue.rawValue }
    }

    private var hiddenTypeValues: Set<String> {
        Set(hiddenTypesRaw.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
    }
}
