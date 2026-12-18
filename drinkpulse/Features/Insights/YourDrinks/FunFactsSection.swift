import SwiftUI

/// The two converters: a walk and a glass.
struct FunFactsSection: View {
    let vm: InsightsViewModel
    let report: YourDrinksReport

    var body: some View {
        StatSection(title: "insights.yourDrinks.section.facts") {
            if let figure = vm.walkFigure(report) { walk(figure) }
            glass(report.glass)
        }
    }

    private func walk(_ figure: YourDrinksFigure) -> some View {
        StatCard(title: "insights.yourDrinks.walk.title") {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .bottom, spacing: 6) {
                    TrailShape()
                        .stroke(Color.green.opacity(0.7),
                                style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [0.1, 10]))
                        .frame(height: 34)
                    Image(systemName: "figure.walk")
                        .font(.largeTitle)
                        .foregroundStyle(.green)
                }
                .padding(.vertical, 6)
                .accessibilityHidden(true)
                StatFigure(value: figure.value, unit: figure.unit)
                StatCaption(figure.caption)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func glass(_ contents: GlassContents) -> some View {
        let total = vm.glassTotal(contents)
        let pure = vm.glassPure(contents)
        return StatCard(title: "insights.yourDrinks.glass.title") {
            DPAdaptiveStack(spacing: 20) {
                GlassView(level: 0.92, bottomLayer: 0.92 * contents.pureFraction, lineWidth: 3)
                    .frame(width: 84, height: 112)
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 0) {
                        StatFigure(value: total.value, unit: total.unit)
                        StatCaption(String(localized: "insights.yourDrinks.glass.total"))
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: "\(pure.value) \(pure.unit)")
                            .font(.system(.title2, design: .rounded, weight: .bold))
                            .monospacedDigit()
                        StatCaption(String(localized: "insights.yourDrinks.glass.pure"))
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A gently winding path.
nonisolated private struct TrailShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            for step in 0...80 {
                let t = Double(step) / 80
                let point = CGPoint(x: rect.minX + rect.width * t,
                                    y: rect.midY + sin(t * .pi * 5) * rect.height * 0.36)
                if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
        }
    }
}

#Preview {
    let vm = InsightsViewModel.preview
    vm.period = .year
    return ScrollView { FunFactsSection(vm: vm, report: vm.yourDrinks).padding() }.brandBackground()
}
