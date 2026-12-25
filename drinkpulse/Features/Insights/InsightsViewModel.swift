import Foundation

@Observable @MainActor final class InsightsViewModel {
    var events: [ConsumptionEvent] = [] {
        didSet {
            rebuildGramsByDay()
            moveNextPeriods(from: cal.startOfDay(for: now))
            // Without drinks there is no past to show, and the next drink is logged today.
            if events.isEmpty { (weekOffset, monthOffset, yearOffset) = (0, 0, 0) }
        }
    }
    /// Nil also for a profile that was deleted in the meantime, as on Today.
    var profile: UserProfile? {
        get { storedProfile.ifNotRemoved }
        set {
            storedProfile = newValue
            rebuildGramsByDay()
        }
    }
    private var storedProfile: UserProfile?
    var now: Date {
        didSet {
            guard now != oldValue else { return }
            updateLastDay()
            moveNextPeriods(from: cal.startOfDay(for: oldValue))
        }
    }
    /// The amounts are kept per start of day, which is another instant in another time zone.
    var calendar: Calendar = .current {
        didSet {
            guard calendar != oldValue else { return }
            rebuildGramsByDay()
            moveNextPeriods(from: calendar.day(of: now, in: oldValue.timeZone))
        }
    }
    /// The end of what Insights shows: `now`, or the day of a drink dated after today (plan 0055).
    /// Stored, because deriving it for every value on screen is slow with a long history.
    private(set) var lastDay: Date
    var period: InsightsPeriod = .week

    /// How this screen shows amounts, with or without a profile (15 D-17).
    var display: AlcoholDisplay { AlcoholDisplay(profile: profile) }

    var modeDensity: Double { display.density }

    /// Observed: the cards read only this map, not `events`, so it has to report its changes.
    private var gramsByDay: [Date: Double] = [:]

    /// The own day of the earliest drink, as a start of day.
    private(set) var oldestEventDate: Date?

    /// The prices with the own day of their drink.
    private(set) var pricesByDay: [(day: Date, price: Double)] = []

    init() {
        let now = Date.now
        self.now = now
        lastDay = now
    }

    private func rebuildGramsByDay() {
        let density = modeDensity
        var map: [Date: Double] = [:]
        map.reserveCapacity(events.count)
        var prices: [(day: Date, price: Double)] = []
        for e in events {
            let day = e.day(in: cal)
            map[day, default: 0] += e.alcoholGrams(density: density)
            if let price = e.price { prices.append((day, price)) }
        }
        gramsByDay = map
        pricesByDay = prices
        oldestEventDate = map.keys.min()
        updateLastDay()
        cachedDaysRange = nil
        dataRevision += 1
    }

    private func updateLastDay() {
        lastDay = cal.lastDay(now: now, drinkDays: gramsByDay.keys.filter { $0 > now })
    }

    /// Goes up with every new event list, profile or calendar; part of the Your Drinks cache key.
    private(set) var dataRevision = 0
    @ObservationIgnored var yourDrinksCache = YourDrinksCache()

    private(set) var weekOffset: Int = 0
    private(set) var monthOffset: Int = 0
    private(set) var yearOffset: Int = 0

    /// Only for `InsightsViewModel+Navigation`, which keeps the offset inside the allowed range.
    func setOffset(_ value: Int, for period: InsightsPeriod) {
        switch period {
        case .week:    weekOffset = value
        case .month:   monthOffset = value
        case .year:    yearOffset = value
        case .allTime: break
        }
    }

    // MARK: - Calendar

    var cal: Calendar { calendar }

    // MARK: - Active date range

    var activeDateRange: ClosedRange<Date> {
        if isAllTime {
            let start = oldestEventDate ?? cal.startOfDay(for: now)
            return start...max(start, lastDay)
        }
        return period.dateRange(offset: activeOffset, now: now, calendar: cal)
    }

    var friendlyLabel: String {
        if isAllTime { return String(localized: "insights.nav.allTime") }
        return period.friendlyLabel(offset: activeOffset, now: now, calendar: cal)
    }

    var rangeLabel: String {
        if isAllTime {
            let style = Date.FormatStyle.dateTime.month(.abbreviated).day().year().inZone(of: cal)
            let r = activeDateRange
            return "\(r.lowerBound.formatted(style)) – \(r.upperBound.formatted(style))"
        }
        return period.rangeLabel(offset: activeOffset, now: now, calendar: cal)
    }

    // MARK: - Guideline helpers

    /// Everything that compares with a limit is nil or empty without a profile (15 D-16).
    var guidelineChoice: GuidelineChoice? { profile?.guidelineChoice }

    func limits(for guideline: GuidelineChoice) -> GuidelineLimits? {
        profile.map { guideline.effectiveLimits(weeklyGoalGrams: $0.weeklyGoalGrams, for: $0.biologicalSex) }
    }

    private var ownLimits: GuidelineLimits? { guidelineChoice.flatMap(limits(for:)) }

    var effectiveDailyLimitGrams: Double? { ownLimits?.effectiveDailyGrams }

    var limitRuleCaption: String? {
        ownLimits.map { LimitRuleCaption.text(dailyLimitGrams: $0.dailyGrams) }
    }

    // MARK: - Data source

    static var preview: InsightsViewModel {
        let vm = InsightsViewModel()
        vm.events = InsightsDataGenerator.previewEvents()
        vm.profile = UserProfile.preview
        return vm
    }

    func gramsForDay(_ date: Date) -> Double {
        gramsByDay[cal.startOfDay(for: date)] ?? 0
    }

    func gramsForNormalizedDay(_ day: Date) -> Double {
        gramsByDay[day] ?? 0
    }

    // MARK: - Period aggregates

    var effectiveDateRange: ClosedRange<Date> {
        let range = activeDateRange
        switch period {
        case .week, .month:
            return range
        case .year, .allTime:
            let end = min(range.upperBound, lastDay)
            return range.lowerBound...max(range.lowerBound, end)
        }
    }

    @ObservationIgnored private var cachedDaysRange: ClosedRange<Date>?
    @ObservationIgnored private var cachedDays: [Date] = []

    var activeDays: [Date] {
        let range = effectiveDateRange
        if let key = cachedDaysRange, key == range { return cachedDays }
        let days = cal.days(in: range)
        cachedDaysRange = range
        cachedDays = days
        return days
    }

    var periodTotalGrams: Double {
        activeDays.reduce(0) { $0 + gramsForNormalizedDay($1) }
    }

    // MARK: - Risk level

    func riskLevel(for grams: Double) -> RiskLevel? {
        effectiveDailyLimitGrams.map { $0 > 0 ? RiskLevel.from(pct: grams / $0) : .safe }
    }

    // MARK: - Guideline comparisons

    var guidelineComparisons: [GuidelineComparison] {
        let consumed = periodTotalGrams
        let days = activeDays.count
        return [GuidelineChoice.who, .uk, .de, .us, .au, .ca].compactMap { guideline in
            limits(for: guideline).map {
                GuidelineComparison(
                    guideline: guideline,
                    name: guidelineShortName(guideline),
                    consumedGrams: consumed,
                    limitGrams: $0.periodLimitGrams(days: days)
                )
            }
        }
    }

}
