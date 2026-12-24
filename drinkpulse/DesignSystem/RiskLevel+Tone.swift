import SwiftUI

extension RiskLevel {
    /// The one risk colour for every risk mark on a card or page. Asset colour sets with Increase
    /// Contrast variants. At least 3:1 on a card; only `exceeded` also reaches 4.5:1 and may
    /// colour text. The steps differ in lightness and `safe` leans to teal, which helps with
    /// red-green colour blindness; a symbol, text or percentage still has to go with it.
    /// Asset colours resolve per appearance without a closure, and `tone` is `nonisolated`, so
    /// Swift Charts can resolve it off the main actor.
    nonisolated var tone: Color {
        switch self {
        case .safe:     return Color("RiskLow")
        case .caution:  return Color("RiskModerate")
        case .exceeded: return Color("RiskHigh")
        }
    }

    /// The same three colours on the hero mesh: darker in Light, because the mesh is blue, not white.
    nonisolated var heroTone: Color {
        switch self {
        case .safe:     Color(light: 0x00705A, dark: 0x35C9A0, lightHigh: 0x004F40, darkHigh: 0x6FE6C2)
        case .caution:  Color(light: 0xA85F00, dark: 0xFFC24A, lightHigh: 0x7A4400, darkHigh: 0xFFD685)
        case .exceeded: Color(light: 0xB01535, dark: 0xFF6B78, lightHigh: 0x860C26, darkHigh: 0xFF9BA4)
        }
    }
}
