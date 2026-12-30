import Foundation
import SwiftData
@testable import drinkpulse

// D-08 coverage guard (FOUND-04). Each shipped schema version registers every one of
// its stored properties with a disposition, and its fixture seeds every attribute with
// a value that differs from the schema default. The migration test wraps each
// after-migration assertion in a PropertyAssertionLedger, so a stored property that
// gains no assertion (for example a field added in SchemaV8) fails the test.
//
// The registry is keyed by the source version's stored property name. Every shipped
// version from SchemaV1 to the latest has an entry in `MigrationPropertyCoverage.all`.

/// What a migration does with one stored property of a source schema version.
enum PropertyDisposition: Equatable, Sendable {
    case preserved
    case renamed(to: String)
    case dropped
}

/// A stored attribute that may legitimately hold its default value in a fixture.
/// The property stays registered and asserted after migration; only the
/// non-default check skips it.
struct NonDefaultExemption: Equatable, Sendable {
    /// "Entity.property"
    let property: String
    let because: String
}

/// The coverage registry for one shipped schema version.
struct VersionCoverage: Sendable {
    /// For example "SchemaV7".
    let name: String
    /// The version identifier, for example "7.0.0".
    let identifier: String
    /// Builds the version's schema; a closure keeps the type Sendable.
    let makeSchema: @Sendable () -> Schema
    /// entity -> property -> disposition
    var dispositions: [String: [String: PropertyDisposition]]
    var nonDefaultExemptions: [NonDefaultExemption]
    /// entity -> attribute -> `describeUnwrapped` of the most-populated seeded record's value
    var seededDescriptions: [String: [String: String]]
    /// entity -> property the version lacks -> `describeUnwrapped` of the default that a later stage
    /// fills into its rows
    var filledDescriptions: [String: [String: String]] = [:]
}

/// Records which stored properties had an after-migration assertion executed.
struct PropertyAssertionLedger {
    private(set) var asserted: [String: Set<String>] = [:]

    /// Runs `assertion`, then records `entity.property` as asserted.
    mutating func check(_ entity: String, _ property: String, _ assertion: () throws -> Void) rethrows {
        try assertion()
        asserted[entity, default: []].insert(property)
    }
}

enum MigrationPropertyCoverage {

    /// Every shipped schema version with a registry, in MigrationPlan order.
    static let all: [VersionCoverage] = [.v1, .v2, .v3, .v4, .v5, .v6, .v7]

    /// Both directions: a stored property of `schema` without a registry entry is
    /// "unregistered"; a registry entry naming a property `schema` does not have is
    /// "phantom". Sorted, one line per property.
    static func coverageGaps(for coverage: VersionCoverage, schema: Schema) -> [String] {
        let stored = storedPropertyNames(schema)
        var gaps: [String] = []
        for (entity, names) in stored {
            let registered = Set(coverage.dispositions[entity]?.keys.map { $0 } ?? [])
            for name in names.subtracting(registered) {
                gaps.append("unregistered: \(entity).\(name)")
            }
        }
        for (entity, entries) in coverage.dispositions {
            for name in Set(entries.keys).subtracting(stored[entity] ?? []) {
                gaps.append("phantom: \(entity).\(name)")
            }
        }
        return gaps.sorted()
    }

    /// Every attribute of `schema` (relationships are checked by linkage instead) must
    /// have a seeded description that differs from `Schema.Attribute.defaultValue`,
    /// both sides unwrapped of every Optional layer. Exempt properties are skipped.
    static func nonDefaultViolations(for coverage: VersionCoverage, schema: Schema) -> [String] {
        let exempt = Set(coverage.nonDefaultExemptions.map(\.property))
        var violations: [String] = []
        for entity in schema.entities {
            for property in entity.storedProperties {
                let key = "\(entity.name).\(property.name)"
                guard let attribute = property as? Schema.Attribute, !exempt.contains(key) else { continue }
                guard let seeded = coverage.seededDescriptions[entity.name]?[property.name] else {
                    violations.append("unseeded: \(key)")
                    continue
                }
                if seeded == describeUnwrapped(attribute.defaultValue) {
                    violations.append("default-valued: \(key) = \(seeded)")
                }
            }
        }
        return violations.sorted()
    }

    /// A registry disposition the live schema contradicts: a `.preserved` property the
    /// live entity lacks, a `.renamed(to:)` whose target is missing or whose source name
    /// is still live, or a `.dropped` property that is still live. Catches a lost
    /// property hidden behind a wrong disposition. Sorted, one line per property.
    static func dispositionMismatches(for coverage: VersionCoverage, liveSchema: Schema) -> [String] {
        let live = storedPropertyNames(liveSchema)
        var mismatches: [String] = []
        for (entity, entries) in coverage.dispositions {
            let liveNames = live[entity] ?? []
            for (name, disposition) in entries {
                switch disposition {
                case .preserved where !liveNames.contains(name):
                    mismatches.append("preserved but not live: \(entity).\(name)")
                case .renamed(let target) where !liveNames.contains(target) || liveNames.contains(name):
                    mismatches.append("renamed but target missing or source still live: \(entity).\(name) -> \(target)")
                case .dropped where liveNames.contains(name):
                    mismatches.append("dropped but still live: \(entity).\(name)")
                default:
                    break
                }
            }
        }
        return mismatches.sorted()
    }

    /// A declared fill that cannot happen: the source version already has the property, or the live
    /// schema lacks it or has another default. Sorted, one line per property.
    static func fillMismatches(for coverage: VersionCoverage, liveSchema: Schema) -> [String] {
        let stored = storedPropertyNames(coverage.makeSchema())
        var mismatches: [String] = []
        for (entity, entries) in coverage.filledDescriptions {
            for (name, value) in entries {
                let live = liveSchema.entitiesByName[entity]?.storedPropertiesByName[name] as? Schema.Attribute
                if stored[entity]?.contains(name) == true {
                    mismatches.append("filled but already stored: \(entity).\(name)")
                } else if live.map({ describeUnwrapped($0.defaultValue) }) != value {
                    mismatches.append("filled but not the live default: \(entity).\(name)")
                }
            }
        }
        return mismatches.sorted()
    }

    /// Both directions: a live stored property that was never checked is "unasserted";
    /// a checked name the live schema does not have is "not in live schema".
    static func ledgerGaps(_ ledger: PropertyAssertionLedger, liveSchema: Schema) -> [String] {
        let live = storedPropertyNames(liveSchema)
        var gaps: [String] = []
        for (entity, names) in live {
            for name in names.subtracting(ledger.asserted[entity] ?? []) {
                gaps.append("unasserted: \(entity).\(name)")
            }
        }
        for (entity, names) in ledger.asserted {
            for name in names.subtracting(live[entity] ?? []) {
                gaps.append("not in live schema: \(entity).\(name)")
            }
        }
        return gaps.sorted()
    }

    /// `String(describing:)` of `value` after removing every Optional layer; "nil" when
    /// any layer is empty. Makes `Optional(Optional(0.0))` and `0.0` compare equal.
    static func describeUnwrapped(_ value: Any?) -> String {
        guard var current: Any = value else { return "nil" }
        while Mirror(reflecting: current).displayStyle == .optional {
            guard let child = Mirror(reflecting: current).children.first else { return "nil" }
            current = child.value
        }
        return String(describing: current)
    }

    private static func storedPropertyNames(_ schema: Schema) -> [String: Set<String>] {
        Dictionary(
            schema.entities.map { ($0.name, Set($0.storedProperties.map(\.name))) },
            uniquingKeysWith: { first, _ in first }
        )
    }
}
