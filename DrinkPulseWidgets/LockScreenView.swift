import SwiftUI
import WidgetKit

extension WidgetFamily {
    /// The sizes that only the Lock Screen has.
    var isOnLockScreen: Bool { self == .accessoryCircular || self == .accessoryRectangular }
}

/// Today on the Lock Screen. The amounts are hidden in two ways (ADR 0027): the setting of the app keeps them
/// out of the entry, and `privacySensitive` lets iOS hide them while the iPhone is locked, if the person turned
/// off the access of Lock Screen widgets in Settings > Face ID & Passcode.
struct LockScreenView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.redactionReasons) private var redactionReasons
    let content: WidgetContent

    /// Redaction covers only texts, and the ring would still show the level.
    private var shownContent: WidgetContent {
        if redactionReasons.contains(.privacy) { return .addDrink }
        return redactionReasons.contains(.placeholder) ? .placeholder : content
    }

    private var isCircular: Bool { family == .accessoryCircular }

    var body: some View {
        Group {
            switch shownContent {
            case .day(let day): amount(day.today).privacySensitive()
            case .placeholder: amount(nil).redacted(reason: .placeholder)
            case .addDrink: message(String(localized: "addDrink.title"), systemImage: "plus")
            case .outdated: message(String(localized: "widget.outdated"), systemImage: "arrow.clockwise")
            }
        }
        // A tap on an amount opens the app where it was.
        .widgetURL(shownContent == .addDrink ? WidgetLink.addDrinkURL : nil)
        .containerBackground(.clear, for: .widget)
    }

    @ViewBuilder
    private func amount(_ amount: WidgetSummary.Amount?) -> some View {
        let title = String(localized: "dashboard.section.today")
        Group {
            if isCircular { CircularAmount(amount: amount) } else { RectangularAmount(title: title, amount: amount) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: AmountText.spoken(title, amount)))
    }

    @ViewBuilder
    private func message(_ text: String, systemImage: String) -> some View {
        if isCircular {
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: systemImage).font(.title2.weight(.semibold))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: text))
        } else {
            Label(text, systemImage: systemImage)
                .font(.headline)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// The percent of the daily limit; without a limit, the amount.
private struct CircularAmount: View {
    /// Nil in the placeholder.
    let amount: WidgetSummary.Amount?

    var body: some View {
        if let amount, amount.fraction == nil {
            ZStack {
                AccessoryWidgetBackground()
                Text(verbatim: amount.text)
                    .font(.headline)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(4)
            }
        } else {
            let fraction = amount?.fraction ?? 0
            Gauge(value: min(fraction, 1)) {
                EmptyView()
            } currentValueLabel: {
                Text(verbatim: DPPercent.limitText(fraction)).monospacedDigit()
            }
            .gaugeStyle(.accessoryCircularCapacity)
        }
    }
}

private struct RectangularAmount: View {
    let title: String
    /// Nil in the placeholder.
    let amount: WidgetSummary.Amount?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: title).font(.headline).widgetAccentable()
            Text(verbatim: amount?.text ?? "00.0 g").font(.title3.bold()).monospacedDigit()
            Text(verbatim: AmountText.detail(amount)).font(.caption)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
