import SwiftUI

/// A glass filled to `level`, with an optional denser layer at the bottom. Decorative.
struct GlassView: View {
    let level: Double
    var bottomLayer: Double = 0
    var lineWidth: CGFloat = 2

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                Brand.accent.opacity(0.08)
                Brand.accent.opacity(bottomLayer > 0 ? 0.3 : 0.85)
                    .frame(height: proxy.size.height * level)
                Brand.accent.frame(height: proxy.size.height * bottomLayer)
            }
            .clipShape(TumblerShape())
            .overlay {
                TumblerShape().stroke(Color.dpSecondaryText,
                                      style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            }
        }
        .accessibilityHidden(true)
    }
}

/// A plain tumbler, a little narrower at the bottom.
nonisolated private struct TumblerShape: Shape {
    func path(in rect: CGRect) -> Path {
        let inset = rect.width * 0.12
        let radius = rect.width * 0.14
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addArc(tangent1End: CGPoint(x: rect.minX + inset, y: rect.maxY),
                    tangent2End: CGPoint(x: rect.midX, y: rect.maxY), radius: radius)
        path.addArc(tangent1End: CGPoint(x: rect.maxX - inset, y: rect.maxY),
                    tangent2End: CGPoint(x: rect.maxX, y: rect.minY), radius: radius)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return path
    }
}

#Preview {
    HStack(spacing: 24) {
        GlassView(level: 0.88).frame(width: 28, height: 36)
        GlassView(level: 0.4).frame(width: 28, height: 36)
        GlassView(level: 0.92, bottomLayer: 0.07, lineWidth: 3).frame(width: 84, height: 112)
    }
    .padding()
}
