import Foundation

/// Moons of Alcohol-Free Time: one per day in Week and Month, one per month put together otherwise.
struct AlcoholFreeMoons: Equatable {
    let filled: Int
    let outlined: Int
}

/// The words for how it's going: the change, alcohol-free time, lightest and heaviest month.
extension InsightsViewModel {

    // MARK: - What Changed

    /// "last month" next to the running month, "the month before" next to an older one.
    var previousPeriodName: String {
        switch period {
        case .week: isCurrentPeriod ? String(localized: "insights.yourDrinks.previous.week")
            : String(localized: "insights.yourDrinks.before.week")
        case .month: isCurrentPeriod ? String(localized: "insights.yourDrinks.previous.month")
            : String(localized: "insights.yourDrinks.before.month")
        case .year, .allTime: isCurrentPeriod ? String(localized: "insights.yourDrinks.previous.year")
            : String(localized: "insights.yourDrinks.before.year")
        }
    }

    func changeFigure(_ change: ConsumptionChange) -> YourDrinksFigure {
        switch change.kind {
        case .noPrevious:
            return YourDrinksFigure(value: "", unit: "", caption: trendDisplay?.text ?? "")
        case .same:
            let past = String(format: String(localized: "insights.yourDrinks.change.as"), previousPeriodName)
            return YourDrinksFigure(value: String(localized: "insights.yourDrinks.change.same"), unit: "",
                                    caption: isCurrentPeriod ? comparedSoFar : past)
        case .less, .more:
            let isLess = change.kind == .less
            let past = String(format: String(localized: "insights.yourDrinks.change.than"), previousPeriodName)
            let mostly = isLess ? String(localized: "insights.yourDrinks.change.mostlyLess")
                : String(localized: "insights.yourDrinks.change.mostlyMore")
            return YourDrinksFigure(
                value: formattedValue(abs(change.grams)),
                unit: isLess ? String(localized: "insights.yourDrinks.change.less")
                    : String(localized: "insights.yourDrinks.change.more"),
                caption: String(format: mostly, isCurrentPeriod ? comparedSoFar : past,
                                change.mainType?.nameInSentence ?? ""))
        }
    }

    /// The running period is not over, so the caption says what it is compared with.
    private var comparedSoFar: String {
        String(format: String(localized: "insights.yourDrinks.change.running"), previousPeriodName)
    }

    /// "−78.9 g" or "+15.4 g"; an amount that rounds to zero has no sign.
    func signedAmount(_ grams: Double) -> String {
        let amount = formattedValue(abs(grams))
        if roundsToZero(grams) { return amount }
        return (grams < 0 ? "−" : "+") + amount
    }

    func spokenAmountChange(_ grams: Double) -> String {
        if roundsToZero(grams) { return String(localized: "insights.yourDrinks.change.same") }
        let format = grams < 0 ? String(localized: "insights.yourDrinks.change.spokenLess")
            : String(localized: "insights.yourDrinks.change.spokenMore")
        return String(format: format, formattedValue(abs(grams)))
    }

    private func roundsToZero(_ grams: Double) -> Bool {
        formattedValue(abs(grams)) == formattedValue(0)
    }

    // MARK: - Alcohol-Free Time

    func alcoholFreeFigure(_ time: AlcoholFreeTime) -> YourDrinksFigure {
        let caption: String
        if countsMoonsInMonths, time.months > 0 {
            caption = String(format: String(localized: "insights.yourDrinks.free.together"),
                             String(localized: "insights.yourDrinks.phrase.months \(time.months)"))
        } else {
            let format = isCurrentPeriod ? String(localized: "insights.yourDrinks.free.outOfSoFar")
                : String(localized: "insights.yourDrinks.free.outOf")
            caption = String(format: format, String(localized: "insights.yourDrinks.phrase.days \(time.counted)"))
        }
        return YourDrinksFigure(value: "\(time.free)", unit: daysUnit(time.free), caption: caption)
    }

    func alcoholFreeMoons(_ time: AlcoholFreeTime) -> AlcoholFreeMoons {
        countsMoonsInMonths ? AlcoholFreeMoons(filled: time.months, outlined: 0)
            : AlcoholFreeMoons(filled: time.free, outlined: time.counted - time.free)
    }

    private var countsMoonsInMonths: Bool { period == .year || period == .allTime }

    // MARK: - Lightest and Heaviest Month

    /// All Time spans years, so the month needs its year there.
    func monthName(_ month: MonthExtremes.Month) -> String {
        let style = Date.FormatStyle.dateTime.month(.wide)
        return month.start.formatted(isAllTime ? style.year() : style)
    }

    func monthDetail(_ month: MonthExtremes.Month) -> String {
        month.grams > 0 ? formattedValue(month.grams) : String(localized: "insights.yourDrinks.extremes.none")
    }
}
