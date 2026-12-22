import Foundation

/// The price text of the drink forms. Both decimal separators are accepted, because the decimal
/// keyboard follows the region.
enum DrinkPrice {
    /// `nil` for text that is not a number within `PriceLimits`; "nan", "inf" and "-5" are no prices.
    static func parse(_ text: String) -> Double? {
        guard let price = Double(text.replacingOccurrences(of: ",", with: ".")),
              PriceLimits.accepted.contains(price) else {
            return nil
        }
        return price
    }

    /// Empty for no price and for a stored price outside `PriceLimits`.
    static func text(for price: Double?) -> String {
        guard let price, PriceLimits.accepted.contains(price) else { return "" }
        return String(format: "%g", price)
    }

    /// The text without a minus sign (hyphen or U+2212) at either end, which a paste or a hardware
    /// keyboard can enter.
    static func withoutMinusSign(_ text: String) -> String {
        text.trimmingCharacters(in: CharacterSet(charactersIn: "-\u{2212}").union(.whitespaces))
    }
}
