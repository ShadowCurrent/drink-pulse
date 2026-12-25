import Foundation

@Observable @MainActor final class InsightsViewModel {
    var events: [ConsumptionEvent] = [] {
        didSet {
            rebuildGramsByDay()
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
    var now: Date = .now
    /// The amounts are kept per start of day, which is another instant in another time zone.
    var calendar: Calendar = .current {
        didSet { if calendar != oldValue { rebuildGramsByDay() } }
    }
    var period: InsightsPeriod = .week

    /// How this screen shows amounts, with or without a profile (15 D-17).
    var display: AlcoholDisplay { AlcoholDisplay(profile: profile) }

    var modeDensity: Double { display.density }

    /// Observed: the cards read only this map, not `events`, so it has to report its changes.
    private var gramsByDay: [Date: Double] = [:]

    private var cachedOldestEventDate: Date?

    private func rebuildGramsByDay() {
        let density = modeDensity
        var map: [Date: Double] = [:]
        map.reserveCapacity(events.count)
        var oldest = Date.distantFuture
        for e in events {
            map[cal.startOfDay(for: e.consumptionDate), default: 0] += e.alcoholGrams(density: density)
            if e.consumptionDate < oldest { oldest = e.consumptionDate }
        }
        gramsByDay = map
        cachedOldestEventDate = events.isEmpty ? nil : oldest
        cachedDaysRange = nil
        dataRevision += 1
    }

    /// Goes up with every new event list, profile or calendar; part of the Your Drinks cache key.
    private(set) var dataRevision = 0
    @ObservationIgnored var yourDrinksCache = YourDrinksCache()

    private(set) var weekOffset: Int = 0
    private(set) var monthOffset: Int = 0
    private(set) var yearOffset: Int = 0

    // MARK: - Navigation

    var activeOffset: Int {
        switch period {
        case .week:    return weekOffset
        case .month:   return monthOffset
        case .year:    return yearOffset
        case .allTime: return 0
        }
    }

    var isAllTime: Bool { period == .allTime }

    var isCurrentPeriod: Bool { activeOffset == 0 }

    var oldestEventDate: Date? { cachedOldestEventDate }

    var minAllowedOffset: Int {
        guard let oldest = oldestEventDate else { return 0 }
        return period.offset(for: oldest, relativeTo: now, calendar: cal)
    }

    func navigatePrev() {
        guard !isAllTime else { return }
        let next = activeOffset - 1
        guard next >= minAllowedOffset else { return }
        setOffset(next)
    }

    func navigateNext() {
        guard !isAllTime, activeOffset < 0 else { return }
        setOffset(activeOffset + 1)
    }

    func jumpToNow() {
        guard !isAllTime else { return }
        setOffset(0)
    }

    private func setOffset(_ value: Int) {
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
            let start = oldestEventDate.map { cal.startOfDay(for: $0) } ?? cal.startOfDay(for: now)
            return start...max(start, now)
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
            let end = min(range.upperBound, now)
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
