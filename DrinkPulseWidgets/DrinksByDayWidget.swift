import AppIntents
import SwiftUI
import WidgetKit

/// The number of drinks on the days that the user picks. Small only: one number needs no more room.
struct DrinksByDayWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: DrinksByDayEntryPlan.widgetKind, intent: DrinksByDayIntent.self,
                               provider: DrinksByDayProvider()) { entry in
            DrinksByDayView(entry: entry)
        }
        .configurationDisplayName(String(localized: "widget.drinksByDay.title"))
        .description(String(localized: "widget.drinksByDay.description"))
        .supportedFamilies([.systemSmall])
    }
}

struct DrinksByDayView: View {
    @Environment(\.redactionReasons) private var redactionReasons
    let entry: DrinksByDayEntry

    /// As in `TodayWidgetView`: whatever the system redacts shows the placeholder.
    private var content: DrinksByDayContent {
        redactionReasons.isDisjoint(with: [.privacy, .placeholder]) ? entry.content : .placeholder
    }

    var body: some View {
        Group {
            switch content {
            case .result(let result): CountView(text: DrinksByDayText(entry.choice), result: result)
            // Without the choice of the user, which the placeholder must not tell.
            case .placeholder: CountView(text: DrinksByDayText(.standard), result: DrinksByDayEntryPlan.sample)
                .redacted(reason: .placeholder)
            case .openApp: OutdatedView()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: DrinksByDayText(entry.choice).spoken(content)))
        .widgetBackground()
    }
}

/// No text is smaller than 11 points at the default size. `DrinksByDayView` reads all texts.
private struct CountView: View {
    let text: DrinksByDayText
    let result: DrinksByDayResult

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Two lines rather than a small font for "Spirits · Monday to Thursday".
            ViewThatFits(in: .horizontal) {
                Text(verbatim: text.title)
                // One text, so that both lines shrink to the same size.
                Text(verbatim: "\(text.type)\n\(text.days)").lineLimit(2)
            }
            .font(.subheadline.weight(.semibold))
            .layoutPriority(1)
            Spacer(minLength: 4)
            Text(drinks)
                .fontDesign(.rounded)
                .monospacedDigit()
                .minimumScaleFactor(0.4)
                .widgetAccentable()
            Group {
                if let days = DrinksByDayText.days(result) { Text(verbatim: days).font(.subheadline) }
                Text(verbatim: text.period).font(.caption)
            }
            .layoutPriority(1)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        // Five lines of a larger size do not fit: some would shrink below the default size. Of the little that is
        // missing at this size, the number gives way, because it is the largest.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    /// "18 drinks" with a larger number.
    private var drinks: AttributedString {
        var drinks = AttributedString(DrinksByDayText.drinks(result))
        drinks.font = .headline
        if let number = drinks.range(of: DrinksByDayText.number(result)) {
            drinks[number].font = .largeTitle.bold()
        }
        return drinks
    }
}
