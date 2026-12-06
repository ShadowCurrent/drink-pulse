# Phase 14: Store recovery hardening: safety net - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-06
**Phase:** 14-store-recovery-hardening-safety-net
**Mode:** `--all --analyze` (trade-off table before each question); conversation in Polish, docs in English
**Areas discussed:** Error diagnosis, Retry and free-space threshold, Blocking screen, Backups and retention

---

## Error diagnosis

| Option | Description | Selected |
|--------|-------------|----------|
| SQLite3 only | Header, quick_check, Z_METADATA read; no Core Data types | ✓ |
| Core Data metadata + SQLite3 | Documented API, exception to AGENTS.md | |
| No probes, marker only | Corruption never provable | |

| Option (proven corrupt) | Description | Selected |
|--------|-------------|----------|
| Preconditions + any probe | Readable, protected data available; bad header / empty / truncated / quick_check failed | ✓ |
| Confirmed on 2 launches | Extra launch before the offer | |
| Header-level only | No quick_check | |

| Option (healthy but unreadable store) | Description | Selected |
|--------|-------------|----------|
| One kind, two texts | Newer store vs fix-needed text | ✓ (later superseded) |
| Single text | | |
| Separate text per case | | |

| Option (pending-migration detection) | Description | Selected |
|--------|-------------|----------|
| File marker OR Z_METADATA | Back up if either differs or is unreadable | ✓ |
| File marker only | | |
| UserDefaults marker | ARCHITECTURE.md proposal | |

## Retry and free-space threshold

| Option (bound) | Selected |
|--------|----------|
| max(3×S, 50 MB) | ✓ |
| 3×S only | |
| 2×S only | |

| Option (retry policy) | Selected |
|--------|----------|
| Matrix (locked auto on protected data; low space auto on foreground; failed migration only new build; rest manual) | ✓ |
| Manual Retry only | |
| Matrix + auto for unknown | |

| Option (migration fails with low space after rollback) | Selected |
|--------|----------|
| One space retry per build (`outOfSpace` kind) | ✓ |
| Strict REC-05 | |
| Unlimited space retries | |

| Option (new build identity) | Selected |
|--------|----------|
| CFBundleVersion + executable identity | ✓ |
| CFBundleVersion only | |
| CFBundleVersion + Debug-only action | |

**Notes:** Owner supplied the measurement of ~120 B per entry; a real store is a few MB.

## Blocking screen

| Option (structure) | Selected |
|--------|----------|
| One view, variant matrix | ✓ (with changes) |
| All actions everywhere | |
| Separate view per class | |

**User's choice:** Option 1, but the owner questioned the "set aside" action and asked how the app could honestly say "fix coming". Claude re-analysed: the app cannot know about a fix (no network), so the text only states what is certain; and set-aside would be a "use now" escape hatch whose restore cannot open a corrupt file anyway.

| Option (cannot-open variant) | Selected |
|--------|----------|
| One variant, one text | ✓ (replaces "two texts") |
| Keep two texts | |

**User's question:** Could periodic local snapshots, independent of CloudKit, prevent the corruption dead end? Claude: yes, if they are logical JSON backups (DataExporter), which survive corruption, schema amendment and failed migration; file copies of an open WAL store are unsafe. This is a new capability.

| Option (automatic local backups) | Selected |
|--------|----------|
| New Phase 15.1 (after 15, before 17) | ✓ |
| Next milestone | |
| Fold into Phase 14 | |

**Notes:** The owner asked whether earlier decisions stay. All stay; only "two texts" (replaced) and REC-01 set-aside (removed) changed.

| Option (proven corrupt) | Selected |
|--------|----------|
| No set-aside + Save a copy to Files | ✓ |
| No set-aside, no copy | |
| Keep set-aside (REC-01) | |

| Option (email) | Selected |
|--------|----------|
| mailto + fallback (copy address) | ✓ |
| MFMailComposeViewController | |

| Option (recipient) | Selected |
|--------|----------|
| App Store support address (owner provides) | ✓ |
| New dedicated address | |

| Option (diagnostics) | Selected |
|--------|----------|
| Buckets, no exact MB, no device model | ✓ |
| Exact numbers + model | |
| Safe base only | |

**User's question:** Is it fine that RecoveredStores/ only receives evidence files and snapshots? Claude: yes, but evidence is a duplicate and must not trigger the recovered-data card; add `kind` to the manifest.

| Option (evidence files) | Selected |
|--------|----------|
| Delete after successful migration on a newer build | ✓ |
| Keep until Delete All Data | |
| Do not keep evidence (amend REC-05) | |

| Option (locked device) | Selected |
|--------|----------|
| Stay in loading + auto retry | ✓ |
| Always show an error variant | |

| Option (failed manual Retry) | Selected |
|--------|----------|
| Inline message + VoiceOver announcement | ✓ |
| No change | |

## Backups and retention

| Option (D3) | Selected |
|--------|----------|
| Include in device backup | ✓ |
| Exclude | |

| Option (pre-migration backup lifetime) | Selected |
|--------|----------|
| Until the next migration replaces it | ✓ |
| After 3 successful launches | |

| Option (D6, handled snapshot) | Selected |
|--------|----------|
| Auto-delete 30 days after handling | ✓ |
| Manual only | |

## Claude's Discretion

- Probe order and classifier case names
- Marker file format and write order (REC-06 binding)
- Single-flight guarding
- Exact English copy per variant
- Packaging of "Save a copy to Files"

## Deferred Ideas

- Automatic local logical backups → new Phase 15.1 (owner approved)
- SQLite-level salvage of a corrupt store → future requirement
