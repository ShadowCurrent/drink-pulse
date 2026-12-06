# Phase 12: Test foundation and error characterization - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-06
**Phase:** 12-test-foundation-and-error-characterization
**Areas discussed:** Golden-hash source, Fixtures (code vs files), Error-shape recording, C3 re-pin scope

---

## Todo cross-reference

| Option | Description | Selected |
|--------|-------------|----------|
| Keep in Phase 13 | Export / History todos are `resolves_phase: 13`; 0044 is a scoped UI run | ✓ |
| Fold into Phase 12 | Widens scope past FOUND-01..04, duplicates Phase 13 | |
| Only 0044 into Phase 12 | Add the 0044 scoped run to the Phase 12 gate | |

**User's choice:** The owner first selected all three todos. After being told they are tagged `resolves_phase: 13`, the owner chose to keep them in Phase 13.

---

## Golden-hash source

| Option | Description | Selected |
|--------|-------------|----------|
| Both signals | Structural fingerprint from public `Schema` + `Z_METADATA` hashes via SQLite3; distinguishes amendment from OS change | ✓ |
| Z_METADATA only | Real store hashes; cannot tell OS change from amendment by itself | |
| Structural only | OS-stable; misses on-disk-only hash changes | |

| Option | Description | Selected |
|--------|-------------|----------|
| Pin V5 too | V5 is shipped; a live-class change without a new version fails | ✓ |
| V1–V4 only | Skip V5 until Phase 17 | |
| Freeze V5 now | Extract V5 snapshot in Phase 12 | |

| Option | Description | Selected |
|--------|-------------|----------|
| Core Data ban also in tests | SQLite3 + public Schema only | ✓ |
| Read-only Core Data allowed in tests | `NSManagedObjectModel` as test oracle | |

| Option | Description | Selected |
|--------|-------------|----------|
| Swift constant, test prints fresh entry | Manual regeneration, diff visible | ✓ |
| JSON fixture file | Needs loader and bundle resource | |

**Notes:** Apple docs consulted (Xcode MCP DocumentationSearch): `Schema`/`Entity`/`Attribute` are Codable and Hashable; Hashable unusable as a persisted fingerprint.

---

## Fixtures: code vs files

| Option | Description | Selected |
|--------|-------------|----------|
| Generated in code | Extend `MigrationFixtures`; no binaries | ✓ |
| Code + binary files | Adds committed `.sqlite` per version | |
| Binary only | Most faithful, hardest to maintain | |

| Option | Description | Selected |
|--------|-------------|----------|
| Test-only SchemaV99 | Store written by higher test schema, opened with production plan | ✓ |
| Two variants | SchemaV99 + V5 store opened by a V1–V4 plan | |

| Option | Description | Selected |
|--------|-------------|----------|
| Schema enumeration | `storedProperties` coverage guard | ✓ |
| Manual field list | Current approach | |

| Option | Description | Selected |
|--------|-------------|----------|
| One builder with category enum | Reusable by Phase 14, parameterized tests | ✓ |
| Separate helpers | One function per category | |

---

## Error-shape recording

| Option | Description | Selected |
|--------|-------------|----------|
| Hard assertion + tripwire | Fails when iOS changes a shape | ✓ |
| Record only | Never fails | |

| Option | Description | Selected |
|--------|-------------|----------|
| Swift + docs table | Tests are truth; `12-ERROR-SHAPES.md` mirrors for Phase 14 | ✓ |
| Tests only | | |

| Option | Description | Selected |
|--------|-------------|----------|
| Pin "not reproducible" + reason | Mark UNVERIFIED on device; locked device out of scope | ✓ |
| Skip such categories | | |

---

## C3 re-pin scope

| Option | Description | Selected |
|--------|-------------|----------|
| Error shapes + PITFALLS feeding Phase 14 | C4, no-WAL, WAL/quick_check; `#Index` stays Phase 17 spike | ✓ |
| Everything incl. `#Index` | | |
| Only 8 error shapes | | |

| Option | Description | Selected |
|--------|-------------|----------|
| Ordinary unit tests | Run every pass | ✓ |
| Separate tag / plan | Opt-in | |

---

## Claude's Discretion

- Type/file names and file split; exact structural-fingerprint fields (researcher confirms); location of the SQLite3 reader (test or production); construction of the "plan does not know this version" variant.

## Deferred Ideas

- Committed binary fixtures from real older builds.
- `#Index` / `hashModifier` re-pin (Phase 17 spike).
