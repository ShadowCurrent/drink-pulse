import SwiftUI

extension DrinkTypeGroup {
    /// The colour of the type in bars and legends. Every use also names the type in text.
    func color(_ scheme: ColorScheme) -> Color {
        let isDark = scheme == .dark
        return switch self {
        case .beerCider: Self.rgb(isDark ? 0xD28E05 : 0xE09600)
        case .wine: Self.rgb(isDark ? 0xD0508C : 0xB03A72)
        case .mixed: Self.rgb(isDark ? 0x3F86E8 : 0x2F6CC2)
        case .spirits: Self.rgb(isDark ? 0x00A888 : 0x00A088)
        }
    }

    private static func rgb(_ value: UInt32) -> Color {
        Color(red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255,
              blue: Double(value & 0xFF) / 255)
    }
}

#Preview {
    @Previewable @Environment(\.colorScheme) var scheme
    HStack {
        ForEach(DrinkTypeGroup.chartOrder, id: \.self) { type in
            VStack {
                Circle().fill(type.color(scheme)).frame(width: 40, height: 40)
                Text(type.shortTitle)
            }
        }
    }
}
