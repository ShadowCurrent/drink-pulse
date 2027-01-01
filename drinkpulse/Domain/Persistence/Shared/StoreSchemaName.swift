/// The name of the schema that this build writes. Written down here, because the widget cannot see
/// `MigrationPlan`. A new schema changes it, and a test compares the two.
nonisolated enum StoreSchemaName {
    static let current = "SchemaV7"
}
