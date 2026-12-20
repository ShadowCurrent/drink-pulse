import Foundation

/// The price text of the drink forms. Both decimal separators are accepted, because the decimal
/// keyboard follows the region.
enum DrinkPrice {
    /// `nil` for text that is not a finite number; "nan" and "inf" are no prices.
    static func parse(_ text: String) -> Double? {
        guard let price = Double(text.replacingOccurrences(of: ",", with: ".")), price.isFinite else {
            return nil
        }
        return price
    }
}
