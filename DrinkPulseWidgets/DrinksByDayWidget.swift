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
///
/// There is no room for five lines of large text, so the texts around the number stop growing at `largestText`.
/// At the accessibility sizes the line with the days goes, and the number takes its room.
private struct CountView: View {
    private static let largestText = DynamicTypeSize.xxLarge

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Large Title. In a widget the text style itself stops growing at the first accessibility size (iOS 27.3).
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize = 34.0
    let text: DrinksByDayText
    let result: DrinksByDayResult

    private var isLarge: Bool { dynamicTypeSize.isAccessibilitySize }
    /// A large number of three digits leaves no room for the word beside it, and a line of its own would cost the
    /// number its size. Without the word, it could be grams.
    private var wordIsInLastLine: Bool { isLarge && result.drinks >= 100 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Two lines rather than a small font for "Spirits · Monday to Thursday".
            ViewThatFits(in: .horizontal) {
                Text(verbatim: text.title)
                // One text, so that both lines shrink to the same size.
                Text(verbatim: "\(text.type)\n\(text.days)").lineLimit(2)
            }
            .font(.subheadline.weight(.semibold))
            .dynamicTypeSize(...Self.largestText)
            .layoutPriority(1)
            Group {
                if isLarge { largeNumber } else { Text(drinks).dynamicTypeSize(...Self.largestText) }
            }
            .fontDesign(.rounded)
            .monospacedDigit()
            // Of the little that is missing, the number gives way, because it is the largest.
            .minimumScaleFactor(0.4)
            .widgetAccentable()
            // Instead of a spacer, which would share the free height with the number.
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.top, isLarge ? 0 : 4)
            Group {
                if !isLarge, let days = DrinksByDayText.days(result) { Text(verbatim: days).font(.subheadline) }
                Text(verbatim: wordIsInLastLine ? text.wordAndPeriod(result) : text.period).font(.caption)
            }
            .dynamicTypeSize(...Self.largestText)
            .layoutPriority(1)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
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

    /// The largest size that fits, from the one of the user downwards: a scale factor alone shrinks a number that
    /// is a little too high more than it has to. No `ForEach`: two with the same ids crash in `ViewThatFits`.
    @ViewBuilder private var largeNumber: some View {
        if wordIsInLastLine {
            ViewThatFits {
                number(upTo: 58)
                number(upTo: 54)
                number(upTo: 50)
                number(upTo: 46)
                number(upTo: 43)
            }
        } else {
            ViewThatFits {
                numberAndWord(upTo: 54)
                numberAndWord(upTo: 50)
                numberAndWord(upTo: 46)
                numberAndWord(upTo: 43)
            }
        }
    }

    private func numberAndWord(upTo size: Double) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            number(upTo: size)
            Text(verbatim: DrinksByDayText.word(result)).font(.headline).dynamicTypeSize(...Self.largestText)
        }
    }

    private func number(upTo size: Double) -> some View {
        Text(verbatim: DrinksByDayText.number(result)).font(.system(size: min(size, numberSize), weight: .bold))
    }
}
