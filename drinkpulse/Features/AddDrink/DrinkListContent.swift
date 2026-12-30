import Foundation

/// The rows of the Add Drink list without a search, from what the user chose in `DrinkListSettings`.
struct DrinkListContent: Equatable {
    enum Row: Hashable, Identifiable {
        case type(DrinkTypePreset)
        case template(TemplateValues)

        enum ID: Hashable {
            case type(DrinkCategory)
            case template(UUID)
        }

        /// A template's own id and not its `DrinkIdentity`: two templates may be equal.
        var id: ID {
            switch self {
            case .type(let preset): .type(preset.id)
            case .template(let template): .template(template.id)
            }
        }
    }

    let recent: [RecentDrink]
    /// The rows of My Templates; empty in the layout `byCategory`.
    let templates: [TemplateValues]
    /// Nothing but Recent is left. Recent does not count: the types are what the user would miss.
    let showsHint: Bool
    private let rows: [DrinkTypeGroup: [Row]]

    func rows(in group: DrinkTypeGroup) -> [Row] { rows[group] ?? [] }

    static func make(
        events: [ConsumptionEvent], templates: [TemplateValues], settings: DrinkListSettings
    ) -> DrinkListContent {
        let visible = TemplateValues.sorted(templates.filter { !$0.isHidden })
        // Grouped once. A Cognac template belongs to the shared Brandy & Cognac row.
        let byType = settings.layout == .byCategory
            ? Dictionary(grouping: visible) { DrinkTypeGroup.pickerCategory(for: $0.category) }
            : [:]
        var rows: [DrinkTypeGroup: [Row]] = [:]
        for group in DrinkTypeGroup.allCases {
            rows[group] = group.presets.flatMap { preset -> [Row] in
                let type: [Row] = settings.hiddenTypes.contains(preset.category) ? [] : [.type(preset)]
                return type + (byType[preset.category] ?? []).map(Row.template)
            }
        }
        return DrinkListContent(
            recent: settings.showsRecent
                ? RecentDrinks.make(from: events, excluding: Set(visible.map(\.identity)))
                : [],
            templates: settings.layout == .ownSection ? visible : [],
            showsHint: visible.isEmpty && rows.values.allSatisfy(\.isEmpty),
            rows: rows
        )
    }

    /// The templates for a search, sorted like the list. Hidden ones too: the search finds everything.
    static func templates(_ templates: [TemplateValues], matching query: String) -> [TemplateValues] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return TemplateValues.sorted(templates.filter { SearchTextMatcher.matches($0.displayName, query: query) })
    }

    /// The past drinks for a search, without those equal to one of `templates`, the templates it lists.
    /// A hidden one counts too: its row is in the results.
    static func pastDrinks(
        from matches: [ConsumptionEvent], query: String, besides templates: [TemplateValues]
    ) -> [RecentDrink] {
        HistoryDrinkMatches.make(from: matches, query: query, excluding: Set(templates.map(\.identity)))
    }
}
