# 0019 — A uuid that different rows of a recovered copy share is no identity

**Status**: Accepted  
**Date**: 2026-12-23

## Context

ADR-0018, decision 2, derives a `uuid` from the content only for a store of the first schema, which stores none. Every later store keeps its
stored `uuid`s, and of several rows with one `uuid` the newest stays.

The migration from the first to the second schema has two steps. SwiftData first rewrites the store and gives every row the same default
`uuid` and the same default clock (1970-01-01). Then `didMigrate` gives each row its own `uuid` and saves. A process or a step that ends
between the two leaves a store of the second schema in which every drink has one `uuid`. An older build could set such a store aside. The
screen then showed one drink, and a restore or an export brought back one, without a word about the others. The independent review of
Phase 15 reproduced this with a synthetic store. Whether it ever happened on a device is not known.

## Decision

This amends decision 2 of ADR-0018. Rows of a copy that share the `uuid` **and** `modifiedDate` but differ in the content of the ADR-0018
formula lose that `uuid`. They get a derived one, exactly as rows of the first schema do, and a restore may compare their content with the
current records.

- The formula is unchanged, so the golden test stays valid.
- Two versions of one record have different clocks. For them the newest still wins.
- Rows with the same `uuid`, clock and content are still one row.
- A row without a clock (old JSON) is not touched.

The owner chose this on 2026-12-23.

## Consequences

- Every drink of such a copy is shown, exported and restored, and a second restore adds nothing.
- Two real versions of one drink with the same clock and different content would now count as two drinks. A changed drink always gets a new
  clock (`touch()`), so this needs a damaged source. An extra drink can be deleted, and a lost one cannot be brought back.

## Alternatives rejected

- **Only show the number of left-out drinks.** Honest, but the drinks stay lost for the user.
- **Treat every shared `uuid` this way, whatever the clocks are.** It would turn each edit that a sync brought twice into a second drink.
