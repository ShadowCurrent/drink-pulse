import Foundation

extension ConsumptionEvent {
    func displayName(in unitSystem: UnitSystem) -> String {
        let base = baseName(in: unitSystem)
        return quantity > 1 ? "\(base) ×\(quantity)" : base
    }

    private func baseName(in unitSystem: UnitSystem) -> String {
        if let custom = customName?.trimmingCharacters(in: .whitespacesAndNewlines), !custom.isEmpty {
            return custom
        }
        let resolvedUnit = enteredUnit ?? unitSystem
        let preset = DrinkTypePreset.preset(for: category)
        if let match = preset.volumes.first(where: { abs($0.volumeMl - volumeMl) < 0.5 }) {
            let name = match.name(in: resolvedUnit).trimmingCharacters(in: .whitespaces)
            if !name.isEmpty {
                return name
            }
        }
        return resolvedUnit.formatVolume(volumeMl)
    }
}
