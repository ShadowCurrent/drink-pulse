import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// Pure checks over a migration plan's shape, so the identifier rule can be proven on
/// injected lists without editing MigrationPlan.
enum MigrationPlanShape {

    /// One line per adjacent pair that is not strictly increasing, compared by
    /// (major, minor, patch). Equal neighbours are reported, never merged.
    static func identifierViolations(_ ids: [Schema.Version]) -> [String] {
        []
    }

    /// The from/to schema types of a stage, compared by ObjectIdentifier.
    static func stageEndpoints(_ stage: MigrationStage) -> (from: ObjectIdentifier, to: ObjectIdentifier)? {
        nil
    }
}

/// FOUND-04: MigrationPlan identifiers are unique and strictly increasing, the stage
/// chain follows the schema order, and the last schema is the live model set.
@MainActor
struct MigrationPlanTests {

    @Test func identifiers_strictlyIncreasing_reportNothing() {
        let ids = [Schema.Version(1, 0, 0), Schema.Version(2, 0, 0), Schema.Version(3, 0, 0)]
        #expect(MigrationPlanShape.identifierViolations(ids).isEmpty)
    }

    @Test func identifiers_withEqualNeighbours_reportDuplicate() {
        let ids = [Schema.Version(1, 0, 0), Schema.Version(2, 0, 0), Schema.Version(2, 0, 0)]
        #expect(MigrationPlanShape.identifierViolations(ids) == ["duplicate at index 2"])
    }

    @Test func identifiers_withDecrease_reportNotIncreasing() {
        let ids = [Schema.Version(1, 0, 0), Schema.Version(3, 0, 0), Schema.Version(2, 0, 0)]
        #expect(MigrationPlanShape.identifierViolations(ids) == ["not increasing at index 2"])
    }

    @Test func migrationPlanIdentifiers_areUniqueAndStrictlyIncreasing() {
        let ids = MigrationPlan.schemas.map { $0.versionIdentifier }
        let violations = MigrationPlanShape.identifierViolations(ids)
        #expect(violations.isEmpty, "MigrationPlan.schemas identifiers \(ids): \(violations)")
    }

    @Test func stages_chainTheSchemasInOrder() throws {
        let schemas = MigrationPlan.schemas
        let stages = MigrationPlan.stages
        try #require(stages.count == schemas.count - 1)
        for (index, stage) in stages.enumerated() {
            let endpoints = try #require(MigrationPlanShape.stageEndpoints(stage))
            #expect(endpoints.from == ObjectIdentifier(schemas[index]), "stage \(index) fromVersion")
            #expect(endpoints.to == ObjectIdentifier(schemas[index + 1]), "stage \(index) toVersion")
        }
    }

    @Test func lastSchema_modelsAreTheLiveTypes() throws {
        let last = try #require(MigrationPlan.schemas.last)
        let models = Set(last.models.map { ObjectIdentifier($0) })
        let live: Set<ObjectIdentifier> = [
            ObjectIdentifier(DrinkTemplate.self),
            ObjectIdentifier(ConsumptionEvent.self),
            ObjectIdentifier(UserProfile.self),
        ]
        #expect(models == live)
        #expect(last.models.count == 3)
    }
}
