import SwiftUI

/// Icon colours of the metrics on Today and in Insights: one colour per metric on both screens. At
/// least 3:1 on a card. None is the accent or a risk tone (HIG Color: one colour, one meaning), so
/// heavy days, which are a warning, use `RiskLevel.exceeded.tone` instead.
nonisolated enum MetricColor {
    static let calories = Color(light: 0xDE5A14, dark: 0xFF8A4C, lightHigh: 0xA53C06, darkHigh: 0xFFB087)
    static let drinks = Color(light: 0xD6246E, dark: 0xFF5C93, lightHigh: 0xA3124F, darkHigh: 0xFF94B8)
    static let streak = Color(light: 0x9640DC, dark: 0xC58BFF, lightHigh: 0x6F22AF, darkHigh: 0xDAB5FF)
    static let alcoholFree = Color(light: 0x0086A6, dark: 0x4CC9E8, lightHigh: 0x005F77, darkHigh: 0x8ADFF4)
    static let spend = Color(light: 0xA07600, dark: 0xE8C547, lightHigh: 0x6E5100, darkHigh: 0xF3DA82)
    static let highestDay = Color(light: 0x4F63D2, dark: 0x93A5FF, lightHigh: 0x3345A8, darkHigh: 0xBAC5FF)
}
