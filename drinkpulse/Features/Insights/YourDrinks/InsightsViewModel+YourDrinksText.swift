import Foundation

/// A large figure with its unit and the line under it.
struct YourDrinksFigure: Equatable {
    let value: String
    let unit: String
    let caption: String
}

/// The words for what and how you drink. Amounts use the display unit of the profile.
extension InsightsViewModel {

    // MARK: - What you drink

    /// "11 drinks on 6 days"
    func yourDrinksTotals(_ report: YourDrinksReport) -> String {
        String(format: String(localized: "insights.yourDrinks.totals"),
               String(localized: "insights.yourDrinks.phrase.drinks \(report.drinkCount)"),
               String(localized: "insights.yourDrinks.phrase.days \(report.dayCount)"))
    }

    func drinkName(_ drink: RankedDrink) -> String {
        drink.name ?? DrinkTypePreset.preset(for: drink.category).name
    }

    /// "5.0%"
    func drinkStrength(_ drink: RankedDrink) -> String { AlcoholStrength.label(drink.abv) }

    /// "Lager", or "Lager · 5.0%" when another of the shown rows has the same name.
    /// `spoken` uses `spokenName` for VoiceOver.
    func cardName(_ drink: RankedDrink, among rows: [RankedDrink], spoken: Bool = false) -> String {
        let name = spoken ? spokenName(drink, among: rows) : drinkName(drink)
        guard rows.count(where: { hasSameName($0, drink) }) > 1 else { return name }
        return String(format: String(localized: "insights.yourDrinks.nameAndStrength"), name, drinkStrength(drink))
    }

    /// "Beer, Wine" for a wine named "Beer" next to a beer: only the icon shows the difference, and
    /// VoiceOver does not read it.
    func spokenName(_ drink: RankedDrink, among rows: [RankedDrink]) -> String {
        let name = drinkName(drink)
        let category = DrinkTypePreset.preset(for: drink.category).name
        guard name.lowercased() != category.lowercased(),
              rows.contains(where: { hasSameName($0, drink) && $0.category != drink.category }) else { return name }
        return "\(name), \(category)"
    }

    private func hasSameName(_ a: RankedDrink, _ b: RankedDrink) -> Bool {
        drinkName(a).lowercased() == drinkName(b).lowercased()
    }

    /// "5×"
    func countText(_ drink: RankedDrink) -> String {
        String(format: String(localized: "insights.yourDrinks.count"), drink.count)
    }

    /// "logged once" or "logged 3 times"; the "×" of the visible count is not read well.
    func loggedText(_ drink: RankedDrink) -> String {
        String(format: String(localized: "insights.yourDrinks.top.logged"),
               String(localized: "insights.yourDrinks.phrase.times \(drink.count)"))
    }

    /// A type that was logged never reads "0%".
    func sharePercentText(_ part: DrinkTypeSplit.Part) -> String {
        part.percent == 0 ? "<1%" : "\(part.percent)%"
    }

    /// The month of a bar. A concrete month of All Time needs its year, an average has none.
    func byMonthName(_ month: DrinkTypesByMonth.Month, isAverage: Bool) -> String {
        monthText(month.start, withYear: isAllTime && !isAverage)
    }

    /// "5 drinks: Beer 3, Wine 2", with decimals for an average.
    func byMonthSpoken(_ month: DrinkTypesByMonth.Month) -> String {
        let total = Self.upToOneDecimal(month.total)
        let drinks = Int(total).map { String(localized: "insights.yourDrinks.phrase.drinks \($0)") }
            ?? total + " " + String(localized: "insights.yourDrinks.unit.drinks")
        let types = DrinkTypeGroup.chartOrder.filter { month.count(of: $0) > 0 }
            .map { "\($0.shortTitle) \(Self.upToOneDecimal(month.count(of: $0)))" }
        return String(format: String(localized: "insights.yourDrinks.byMonth.bar.accessibilityValue"), drinks,
                      types.joined(separator: ", "))
    }

    func monthText(_ month: Date, withYear: Bool) -> String {
        let style = Date.FormatStyle.dateTime.month(.wide).inZone(of: cal)
        return month.formatted(withYear ? style.year() : style)
    }

    /// "1" and "2", but "1.8".
    private static func upToOneDecimal(_ value: Double) -> String {
        let tenths = (value * 10).rounded() / 10
        return String(format: tenths == tenths.rounded() ? "%.0f" : "%.1f", tenths)
    }

    // MARK: - Alcohol-free drinks

    /// The drinks with alcohol, or the alcohol-free ones when there is nothing else.
    func yourDrinksHeading(_ report: YourDrinksReport) -> String {
        if !report.hasDrinks, let drinks = report.alcoholFreeDrinks { return alcoholFreeDrinksTotals(drinks) }
        return yourDrinksTotals(report)
    }

    /// "3 alcohol-free drinks on 2 days"
    func alcoholFreeDrinksTotals(_ drinks: AlcoholFreeDrinks) -> String {
        String(format: String(localized: "insights.yourDrinks.totals"),
               String(localized: "insights.yourDrinks.phrase.alcoholFreeDrinks \(drinks.count)"),
               String(localized: "insights.yourDrinks.phrase.days \(drinks.days)"))
    }

    func alcoholFreeDrinksFigure(_ drinks: AlcoholFreeDrinks) -> YourDrinksFigure {
        YourDrinksFigure(
            value: "\(drinks.count)",
            unit: drinks.count == 1 ? String(localized: "insights.yourDrinks.unit.drink")
                : String(localized: "insights.yourDrinks.unit.drinks"),
            caption: String(format: String(localized: "insights.yourDrinks.alcoholFreeDrinks.caption"),
                            String(localized: "insights.yourDrinks.phrase.days \(drinks.days)"),
                            drinkName(drinks.top)))
    }

    // MARK: - How you drink

    func typicalDayFigure(_ habits: DrinkingHabits) -> YourDrinksFigure {
        let value = Self.upToOneDecimal(habits.drinksPerDay)
        return YourDrinksFigure(
            value: value,
            unit: value == "1" ? String(localized: "insights.yourDrinks.unit.drink")
                : String(localized: "insights.yourDrinks.unit.drinks"),
            caption: String(format: String(localized: "insights.yourDrinks.day.caption"),
                            formattedValue(habits.pureMlPerDay * modeDensity)))
    }

    func typicalBreakFigure(_ typicalBreak: DrinkingHabits.TypicalBreak) -> YourDrinksFigure {
        let caption = typicalBreak.count == 0
            ? String(localized: "insights.yourDrinks.break.none")
            : String(format: String(localized: "insights.yourDrinks.break.caption"),
                     String(localized: "insights.yourDrinks.phrase.breaks \(typicalBreak.count)"))
        return YourDrinksFigure(value: "\(typicalBreak.days)",
                                unit: daysUnit(typicalBreak.days), caption: caption)
    }

    /// "day" or "days" for a figure that shows its number separately.
    func daysUnit(_ count: Int) -> String {
        count == 1 ? String(localized: "insights.yourDrinks.unit.day")
            : String(localized: "insights.yourDrinks.unit.days")
    }

    /// "One drink on 2 of 6 days with alcohol."
    func oneOrSeveralCaption(_ habits: DrinkingHabits) -> String {
        String(format: String(localized: "insights.yourDrinks.several.caption"), "\(habits.buckets[0])",
               String(localized: "insights.yourDrinks.phrase.days \(habits.dayCount)"))
    }

    func weekendFigure(_ share: WeekendShare) -> YourDrinksFigure {
        YourDrinksFigure(
            value: DPPercent.shareText(share.share), unit: String(localized: "insights.yourDrinks.weekend.unit"),
            caption: String(format: String(localized: "insights.yourDrinks.weekend.caption"),
                            DPPercent.shareText(share.reference)))
    }

    /// The rest of 100, so both figures always add up.
    func weekdaysText(_ share: WeekendShare) -> String {
        String(format: String(localized: "insights.yourDrinks.weekend.rest"),
               "\(100 - DPPercent.sharePercent(share.share))%")
    }

    // MARK: - Fun facts

    /// Walking time with its basis and, where there is one, the previous period in the same words.
    func walkFigure(_ report: YourDrinksReport) -> YourDrinksFigure? {
        guard let walk = report.walk else { return nil }
        var caption = String(format: String(localized: "insights.yourDrinks.walk.caption"),
                             String(localized: "insights.yourDrinks.phrase.minutes \(walk.minutesPerDay)"))
        if let previous = report.previousWalk {
            let name = previousPeriodName
            caption += " " + String(format: String(localized: "insights.yourDrinks.walk.previous"),
                                    name.prefix(1).uppercased() + name.dropFirst(), durationText(previous.duration))
        }
        return YourDrinksFigure(
            value: String(format: String(localized: "insights.yourDrinks.walk.value"), durationText(walk.duration)),
            unit: String(localized: "insights.yourDrinks.walk.unit"), caption: caption)
    }

    func durationText(_ duration: WalkEquivalent.Duration) -> String {
        switch duration {
        case .minutes(let minutes):
            String(format: String(localized: "insights.yourDrinks.walk.minutes"), "\(minutes)")
        case .hours(let hours):
            String(format: String(localized: "insights.yourDrinks.walk.hours"),
                   Self.upToOneDecimal(hours))
        }
    }

    func glassTotal(_ glass: GlassContents) -> TotalVolume { volumeSystem.totalVolume(ml: glass.totalMl) }

    func glassPure(_ glass: GlassContents) -> TotalVolume { volumeSystem.totalVolume(ml: glass.pureMl) }

    private var volumeSystem: UnitSystem { profile?.unitSystem ?? .metric }
}
