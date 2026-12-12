import Foundation
import SwiftData
@testable import drinkpulse

/// The two fingerprints of a shipped schema version (Phase 12 CONTEXT D-02, FOUND-03).
///
/// - `structural(of:)`: canonical ASCII text built only from the public `Schema` API. Entities are
///   sorted by name, stored properties by name, uniqueness constraints and indices are sorted.
///   Values that are seeded per process, random per process or qualified by the snapshot type are
///   left out, so the text is byte-identical across runs and survives a Phase 17 freeze of V5.
/// - `store(for:)`: the `Z_METADATA` entity hashes and digest of a store created from the version,
///   read through `SQLite3` (no Core Data type).
nonisolated enum SchemaFingerprint {

    /// Canonical structural text: one line per entity, one indented line per stored property.
    static func structural(of schema: Schema) -> String {
        var lines: [String] = []
        for entity in schema.entities.sorted(by: { $0.name < $1.name }) {
            let unique = canonical(entity.uniquenessConstraints)
            let index = canonical(entity.indices)
            lines.append("entity \(entity.name) unique=\(unique) index=\(index)")
            for property in entity.storedProperties.sorted(by: { $0.name < $1.name }) {
                if let attribute = property as? Schema.Attribute {
                    lines.append(attributeLine(attribute))
                } else if let relationship = property as? Schema.Relationship {
                    lines.append(relationshipLine(relationship))
                } else {
                    lines.append("  ? \(property.name)")
                }
            }
        }
        return lines.joined(separator: "\n")
    }

    /// Creates a temporary store from `versioned` (no migration plan) and reads its `Z_METADATA`
    /// while the container is alive. The store files are removed before returning.
    @MainActor
    static func store(for versioned: any VersionedSchema.Type) throws -> StoreMetadataReader.Metadata {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let schema = Schema(versionedSchema: versioned)
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, url: url)]
        )
        return try withExtendedLifetime(container) {
            try StoreMetadataReader.read(at: url)
        }
    }

    // MARK: - Lines

    private static func attributeLine(_ attribute: Schema.Attribute) -> String {
        var line = "  A \(attribute.name)"
            + " type=\(String(describing: attribute.valueType))"
            + " opt=\(attribute.isOptional)"
            + " orig=\(attribute.originalName)"
            + " hm=\(attribute.hashModifier ?? "-")"
            + " unique=\(attribute.isUnique)"
            + " transf=\(attribute.isTransformable)"
            + " codable=\(attribute.isCodable)"
            + " opts=[\(optionNames(attribute.options))]"
        if let composite = attribute as? Schema.CompositeAttribute {
            let parts = composite.properties
                .sorted { $0.name < $1.name }
                .map { "\($0.name):\(String(describing: $0.valueType)):\($0.isOptional)" }
            line += " composite=[" + parts.joined(separator: ",") + "]"
        }
        return line
    }

    /// The options by name (`unique`, `externalStorage`, `spotlight`, ...), sorted. Naming them
    /// instead of counting them means swapping one option for another changes the structural text.
    /// `String(describing:)` of `Schema.Attribute.Option` is the case name, for example `unique`;
    /// `codable` and `transformable` append their coder or transformer.
    private static func optionNames(_ options: [Schema.Attribute.Option]) -> String {
        options.map { String(describing: $0) }.sorted().joined(separator: ",")
    }

    // The relationship's own value type names the snapshot (`SchemaV4.DrinkTemplate` versus the
    // live `DrinkTemplate`), so the destination entity name and the to-one flag stand in for it.
    private static func relationshipLine(_ relationship: Schema.Relationship) -> String {
        "  R \(relationship.name)"
            + " dest=\(relationship.destination)"
            + " delete=\(relationship.deleteRule.rawValue)"
            + " inv=\(relationship.inverseName ?? "-")"
            + " toOne=\(relationship.isToOneRelationship)"
            + " min=\(relationship.minimumModelCount.map { String($0) } ?? "-")"
            + " max=\(relationship.maximumModelCount.map { String($0) } ?? "-")"
            + " orig=\(relationship.originalName)"
            + " hm=\(relationship.hashModifier ?? "-")"
    }

    /// Sorts each group and then the groups, and renders them as `[[a,b],[c]]`.
    private static func canonical(_ groups: [[String]]) -> String {
        let sortedGroups = groups
            .map { $0.sorted().joined(separator: ",") }
            .sorted()
        return "[" + sortedGroups.map { "[\($0)]" }.joined(separator: ",") + "]"
    }
}
