import Foundation

struct EventRowStrings: Equatable {
    let name: String
    /// Set for a drink with little or no alcohol; shown as a capsule next to the name.
    let marker: LowAlcoholChoice?
    let subtitle: String
    let amount: String
    let unitLabel: String
    let accessibilityLabel: String

    /// The time is the one of the drink's own zone; `calendar` is the one of the phone.
    init(event: ConsumptionEvent, unitContext: RowUnitContext, calendar: Calendar = .current) {
        let name = event.displayName(in: unitContext.unitSystem)
        let volumeText = unitContext.unitSystem.formatVolume(event.volumeMl)
        let timeText = event.consumptionDate.formatted(
            .dateTime.hour().minute().inZone(of: calendar.with(zone: event.timeZone(in: calendar)))
        )
        let massGrams = event.alcoholGrams(density: unitContext.density)
        let amount = unitContext.alcoholUnit.formattedValue(massGrams, guideline: unitContext.guideline)
        let unitLabel = unitContext.alcoholUnit.unitLabel(for: unitContext.guideline)

        let marker = LowAlcoholChoice(abv: event.abv)
        // The capsule replaces the strength only when both say the same: 0.3 % stays readable.
        let markerSaysStrength = marker.map { AlcoholStrength.label($0.abv) == AlcoholStrength.label(event.abv) } ?? false

        self.name = name
        self.marker = marker
        self.subtitle = [volumeText, markerSaysStrength ? nil : AlcoholStrength.label(event.abv), timeText]
            .compactMap(\.self).joined(separator: " · ")
        self.amount = amount
        self.unitLabel = unitLabel

        let spoken = String(
            format: "%@, %@, %@ percent ABV, %@ %@, logged at %@",
            name, volumeText, AlcoholStrength.percentNumber(event.abv), amount, unitLabel, timeText
        )
        if event.notes?.isEmpty == false {
            self.accessibilityLabel = "\(spoken), \(String(localized: "history.row.hasNote"))"
        } else {
            self.accessibilityLabel = spoken
        }
    }
}
