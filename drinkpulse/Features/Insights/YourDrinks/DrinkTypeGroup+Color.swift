import SwiftUI

extension DrinkTypeGroup {
    /// The colour of the type in bars and legends. Every use also names the type in text. No type
    /// uses the accent or a risk tone (HIG Color: one colour, one meaning).
    nonisolated var color: Color {
        switch self {
        case .beerCider: Color(light: 0xC08600, dark: 0xF5B82E, lightHigh: 0x805900, darkHigh: 0xFFD166)
        case .wine: Color(light: 0xA32F68, dark: 0xE0609B, lightHigh: 0x7E1B4C, darkHigh: 0xF592C0)
        case .mixed: Color(light: 0x7C6BE8, dark: 0x9D8CFF, lightHigh: 0x5140B8, darkHigh: 0xC0B4FF)
        case .spirits: Color(light: 0x2B5566, dark: 0xB9D3DC, lightHigh: 0x1B3A47, darkHigh: 0xDCEBF0)
        }
    }
}

#Preview {
    HStack {
        ForEach(DrinkTypeGroup.chartOrder, id: \.self) { type in
            VStack {
                Circle().fill(type.color).frame(width: 40, height: 40)
                Text(type.shortTitle)
            }
        }
    }
}
