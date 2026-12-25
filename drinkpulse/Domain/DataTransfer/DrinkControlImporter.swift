import Foundation
import SwiftData

struct DrinkControlImporter {

    func previewCount(_ csvString: String) -> Int {
        let lines = csvString.components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        return max(0, lines.count - 1)
    }

    /// The file holds wall times without a zone: `zone` reads them and is stored with each drink.
    @MainActor
    func importCSV(
        _ csvString: String, into context: ModelContext, zone: TimeZone = Calendar.current.timeZone
    ) -> ImportResult {
        let lines = csvString.components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard lines.count > 1 else {
            return ImportResult(imported: 0, skipped: 0, failed: 0, errors: [])
        }

        let existing = (try? context.fetch(FetchDescriptor<ConsumptionEvent>())) ?? []
        let formatter = Self.makeDateFormatter(zone: zone)

        var imported = 0, skipped = 0, failed = 0
        var errors: [String] = []

        for (idx, line) in lines.dropFirst().enumerated() {
            do {
                let event = try parseLine(line, formatter: formatter, zone: zone)
                if DataImporter.isDuplicate(event.consumptionDate, volumeMl: event.volumeMl,
                                            abv: event.abv, quantity: event.quantity, in: existing) {
                    skipped += 1
                } else {
                    context.insert(event)
                    imported += 1
                }
            } catch {
                failed += 1
                errors.append("Row \(idx + 2): \(error.localizedDescription)")
            }
        }

        return ImportResult(imported: imported, skipped: skipped, failed: failed, errors: errors)
    }

    // MARK: - Parsing

    private func parseLine(_ line: String, formatter: DateFormatter, zone: TimeZone) throws -> ConsumptionEvent {
        let fields = line.components(separatedBy: ";")
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "\" ")) }

        guard fields.count >= 7 else { throw ParseError.insufficientFields }

        guard let timestamp = formatter.date(from: fields[1])
                           ?? formatter.date(from: fields[0]),
              ImportValidation.isValidDate(timestamp) else {
            throw ParseError.invalidDate(fields[1])
        }
        let categoryName = fields[2].lowercased()
        guard let sizeInMl = Double(fields[4]), ImportValidation.isValidVolume(sizeInMl) else {
            throw ParseError.invalidNumber("DrinkSizeInMl")
        }
        guard let abv = Double(fields[5]), ImportValidation.isValidStrength(abv) else {
            throw ParseError.invalidNumber("ABV")
        }
        guard let count = Int(fields[6]), ImportValidation.quantities.contains(count) else {
            throw ParseError.invalidNumber("NumberOfDrinks")
        }

        let (category, _, icon) = Self.mapCategory(categoryName)

        return ConsumptionEvent(
            consumptionDate: timestamp,
            volumeMl:  sizeInMl,
            abv:       abv,
            quantity:  count,
            category:  category,
            icon:      icon,
            timeZoneIdentifier: zone.identifier
        )
    }

    // MARK: - Category mapping

    private static func mapCategory(_ name: String) -> (DrinkCategory, String, String) {
        switch name {
        case "beer":                                        return (.beer,      "Beer",      "🍺")
        case "wine":                                        return (.wine,      "Wine",      "🍷")
        case "champagne":                                   return (.champagne, "Champagne", "🥂")
        case "spirits":                                     return (.spirits,   "Spirits",   "🥃")
        case "vodka", "whisky", "whiskey", "rum",
             "gin", "tequila", "brandy", "liqueur":         return (.spirits,   "Spirits",   "🥃")
        case "cocktail":                                    return (.cocktail,  "Cocktail",  "🍹")
        case "cider":                                       return (.cider,     "Cider",     "🍺")
        default:                                            return (.custom,    "Other",     "🥤")
        }
    }

    // MARK: - Helpers

    private static func makeDateFormatter(zone: TimeZone) -> DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = zone
        return f
    }

    enum ParseError: LocalizedError {
        case insufficientFields
        case invalidDate(String)
        case invalidNumber(String)

        var errorDescription: String? {
            switch self {
            case .insufficientFields:    return "Not enough fields"
            case .invalidDate(let v):    return "Invalid date: \(v)"
            case .invalidNumber(let f):  return "Invalid number in field '\(f)'"
            }
        }
    }
}
