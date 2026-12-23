# 0021 — A process killed inside a migration: restore the backup, and never merge rows without an identity

**Status**: Accepted  
**Date**: 2026-12-23

## Context

The step from the first to the second schema has two parts. SwiftData rewrites the store, gives every row the same default `uuid` and the
1970 clock, and names the new schema in the metadata. Then `didMigrate` gives each row its own `uuid` and saves. A step that throws between
the two is rolled back (ADR-0017). A process that is killed there leaves an `opening` journal. The next launch opened the half-migrated store
as it was: SwiftData does not run the step again, the open succeeded, and `RecordDeduplicator.sweep` kept one drink of all.

Reproduced on 2026-12-23 with real files (`InterruptedFirstMigrationSweepTests`): 2 drinks before the sweep, 1 after. The same happened to a
store that a build before Phase 14 left without a journal. A kill inside the step from the second to the third schema lost no drink, but
`creationDate` stayed 1970 (`KilledMigrationRestoreTests`).

## Decision

This amends ADR-0017, decision 3. The owner chose both parts on 2026-12-23. No schema and no migration stage changes.

1. **The coordinator restores the backup.** With a leftover `opening` journal, and before any container exists in the process, a store that
   carries neither the schema it started from nor the current one was never opened successfully, so it holds nothing that the backup lacks.
   `StoreRollback` moves it to an evidence folder and restores the backup, and the migration starts over in the same launch. The journal
   field `processWasKilled` tells this apart from a failed migration: no failure marker, no blocked build, also after a second kill.
2. **The store stays as it is when that is not proven:** an unreadable digest, a journal of another build, an earlier open in the same
   process, or a missing backup. A restore there could remove drinks logged since, or damage files that are still open.
3. **The sweep gives such rows an identity.** Two or more rows with one `uuid` and the 1970 clock each get their own `uuid` and the clock that
   the migration would have set. They are never merged, also when all fields are equal. This covers a store without a journal and the cases of 2.

## Consequences

- Every drink and template survives an interrupted first migration, with or without a journal.
- A migration that iOS kills every time starts over at each launch. It does not get further step by step as before, but the backup and the
  original data stay intact.
- The restore keeps one evidence folder until the next build, as a rollback does. Its disk use was not measured on its own. The steps are those
  of a retry after a failed migration, and the 4.5 x preflight runs again before the new migration.
- In the cases of 2, a kill inside the second step can still leave `creationDate` at 1970.
- If the last stage of the plan becomes `.custom`, a kill inside it cannot be told from a completed migration, because the metadata already
  names the current schema. A future schema with such a stage needs its own answer.
- When sync is enabled, two devices that both repair such rows would give them different `uuid`s and show them twice. To be checked before Phase B.

## Alternatives rejected

- **Only the coordinator:** a store without a journal would still lose drinks.
- **Only the sweep:** the drinks stay, but other effects of an unfinished step stay too, such as `creationDate`.
- **Treat a kill as a failed migration:** it would block the app until the next build, although nothing is wrong with the migration.
