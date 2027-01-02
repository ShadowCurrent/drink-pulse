import AppIntents

/// What the user picks in Edit Widget. It is compiled into the extension only, so the app offers nothing to Siri
/// or Shortcuts. App Intents reads the texts at build time and accepts only literals.
///
/// Apple sources (Xcode DocumentationSearch, 2027-01-02): `WidgetConfigurationIntent` (iOS 17+), `AppEnum` and
/// `AppIntent.isDiscoverable` (iOS 16+), "Making a configurable widget".
struct DrinksByDayIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "widget.drinksByDay.title"
    static let description = IntentDescription("widget.drinksByDay.description")
    static let isDiscoverable = false

    // The defaults are those of `DrinksByDayChoice.standard`.
    @Parameter(title: "insights.yourDrinks.axis.drinks", default: .all) var type: WidgetDrinkType
    @Parameter(title: "insights.yourDrinks.axis.days", default: .everyDay) var days: WidgetDays
    @Parameter(title: "insights.section.period", default: .last90Days) var period: WidgetPeriod

    var choice: DrinksByDayChoice {
        DrinksByDayChoice(type: type.group, days: days.days, period: period.period)
    }
}

// The system stores the raw values with each widget, so they must not change.

enum WidgetDrinkType: String, AppEnum {
    case all, beer, wine, spirits, mixed

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "insights.yourDrinks.axis.drinks"
    static let caseDisplayRepresentations: [WidgetDrinkType: DisplayRepresentation] = [
        .all: "history.search.scope.all",
        .beer: "insights.yourDrinks.type.beer",
        .wine: "insights.yourDrinks.type.wine",
        .spirits: "insights.yourDrinks.type.spirits",
        .mixed: "insights.yourDrinks.type.mixed",
    ]

    var group: DrinkTypeGroup? {
        switch self {
        case .all: nil
        case .beer: .beerCider
        case .wine: .wine
        case .spirits: .spirits
        case .mixed: .mixed
        }
    }
}

enum WidgetDays: String, AppEnum {
    case everyDay, weekends, mondayToThursday

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "insights.yourDrinks.axis.days"
    static let caseDisplayRepresentations: [WidgetDays: DisplayRepresentation] = [
        .everyDay: "settings.reminder.days.everyDay",
        .weekends: DisplayRepresentation(title: "widget.drinksByDay.days.weekends",
                                         subtitle: "insights.yourDrinks.weekend.unit"),
        .mondayToThursday: "widget.drinksByDay.days.mondayToThursday",
    ]

    var days: DrinksByDayChoice.Days {
        switch self {
        case .everyDay: .everyDay
        case .weekends: .weekends
        case .mondayToThursday: .mondayToThursday
        }
    }
}

enum WidgetPeriod: String, AppEnum {
    case thisMonth, last30Days, last90Days, thisYear

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "insights.section.period"
    static let caseDisplayRepresentations: [WidgetPeriod: DisplayRepresentation] = [
        .thisMonth: "widget.drinksByDay.period.thisMonth",
        .last30Days: "widget.drinksByDay.period.last30Days",
        .last90Days: "widget.drinksByDay.period.last90Days",
        .thisYear: "widget.drinksByDay.period.thisYear",
    ]

    var period: DrinksByDayChoice.Period {
        switch self {
        case .thisMonth: .thisMonth
        case .last30Days: .last30Days
        case .last90Days: .last90Days
        case .thisYear: .thisYear
        }
    }
}
