# 0018 — Restore policy and the missing profile

**Status**: Accepted  
**Date**: 2026-12-22 (accepted 2026-12-23)

## Context

Before Phase 14 a failed store open could move the user's store into `RecoveredStores/` and start
an empty one. ADR-0017 stopped that. A copy that such a move left behind had no way back into the
app. Phase 15 added one, and four questions had no written answer:

- What happens when a copy and the app hold the same drink, but with different values? The JSON
  import uses last-writer-wins (ADR-0010).
- How is a drink recognised when its source stores no `uuid`? A store of the first schema has none,
  and its migration gives every row a new random `uuid` at each open.
- What does the app show when setup is done and no profile exists? ADR-0012 accepted that this
  state can happen and left it open.
- What does Delete All Data do with the profile?

This ADR was written with the first part of the code (plan 15-01). It was accepted with plan 15-05,
after each decision was compared with the code.

## Decision

1. **A restore only adds what is missing** (plan 15-03; owner decision D-11). When the app
   already has a record with the same `uuid`, the current record stays, also when the copy has a
   newer `modifiedDate`. A profile comes from the copy only when the app has none. A drink with a
   value the app cannot use is not restored; the screen counts it. The normal JSON import keeps
   last-writer-wins, so ADR-0010 is unchanged.

2. **Rows without a stored `uuid` get one derived from their content** (derivation in plan 15-01,
   matching in plan 15-03).
   - The `uuid` is the first 16 bytes of a SHA-256 over these parts, in this order:
     - drink: the ASCII tag `drinkpulse.recovered.drink`, date (seconds since the reference date),
       volume, strength, quantity, category, ordinal;
     - template: the ASCII tag `drinkpulse.recovered.template`, name, category, volume, strength,
       ordinal.
   - A number is 8 big-endian bytes (a `Double` by its bit pattern). A text is its UTF-8 length as
     such a number, then its bytes. The ordinal counts rows with equal parts from 0, so two
     identical drinks stay two drinks.
   - Restored drinks keep this `uuid` in the store, so the formula is frozen by a golden test.
   - Only for these rows does a restore also compare the content with the current records. Drinks
     match when the dates differ by less than one second, volume and quantity are equal and the
     strengths differ by less than 0.001; one current drink matches at most one row. Templates match
     by name, category, volume and strength. A store of
     the first schema that was also migrated in place holds the same drinks under random `uuid`s,
     and the `uuid` alone would add them twice. The owner accepted this narrow exception to D-11 on
     2026-12-22 ("accepted"). A row with a stored `uuid` is matched by the `uuid` only.
   - A store of the first schema is recognised by its model-version digest
     (`NSStoreModelVersionHashesDigest`), compared at run time with the digest of an empty
     first-schema store. The version identifiers are not used: production opens its container with
     an unversioned `Schema`, so every production store carries the identifier `1.0.0`. When a
     digest cannot be read, the read fails; the app does not guess.

3. **The app never creates a default profile** (plan 15-02; D-15 to D-17). With setup
   done and no profile it shows drinks, calories and streaks, and amounts in grams at density 0.789.
   It shows no limit, percentage or risk, and asks the user to set up the profile.

4. **Delete All Data deletes the profile and shows onboarding again** (plan 15-05; D-19, D-20).
   The flow sets `onboardingDone = false` itself, after the delete was saved, as ADR-0012 decision 3
   requires. It no longer resets the profile to default values. It also removes every recovered copy
   and every backup made before a migration. The order is fixed:
   1. Recovery work stops: a running read or restore ends first, a Health write ends at the next
      drink, and nothing new starts.
   2. Earlier changes of the user are saved.
   3. The samples of the app are removed from Apple Health, while the drinks that name them still
      exist. A failure is reported and does not stop the delete.
   4. All drinks, templates and profiles are deleted and saved, without a suspension point. When
      this fails, it is rolled back and the flow ends: the profile, the copies and the flag stay.
   5. `onboardingDone` becomes false. This comes before the folders, so an app that ends in between starts
      with onboarding and not without a profile.
   6. The temporary recovery folders, `RecoveredStores/` and `PreMigrationBackups/` are removed. The
      live store and its state file stay.
   7. One alert names what remains, if anything: Health samples, copies, or both. Then onboarding
      shows. A second delete removes the rest.

## Consequences

### Positive
- A restore cannot overwrite or remove anything the user has now, so it needs no undo.
- A restore can be repeated: the second one finds everything the first one added.
- The original files are only read. Each read works on a copy in the temporary directory.
- No number on screen comes from an assumed sex, weight or guideline.
- Delete All Data leaves no history in the recovery and backup folders, or says that it did.

### Negative / trade-offs
- A change that exists only in the copy is not restored when the app still has the drink.
- The content match can take two really different drinks for one, if date, volume, strength and
  quantity are equal. This is limited to rows without a stored `uuid`.
- A row that matched only by its content no longer matches after the user changed the compared values
  in the app. The next restore then adds it (accepted by the owner, 2026-12-23).
- After a failed delete the samples in Apple Health may already be gone, although the drinks are
  still in the app. The other order is worse: without the drinks nothing names the samples any more.
- A view can still hold the deleted profile when it is rendered before its query has the new result,
  and SwiftData ends the process at such a read. Views therefore read the profile through
  `ifNotRemoved`.
- Rows with equal parts can differ in fields outside the formula, for example notes. Their ordinals
  follow the read order, so the set of `uuid`s is stable but which row gets which one is not promised.
- **Read marker.** A stored enum value that this app does not know ends the process during the read.
  The app therefore writes the name of the copy to `RecoveredStores/reading.json` before the read
  and removes it afterwards. When the user or the system ends the app during a read, the marker
  stays although the copy may be fine. The next launch then shows that copy as unreadable. It stays
  listed, is never hidden and is never deleted for this reason; Try Again reads it and clears the
  marker. Deleting the copy, or the whole recovery folder, also removes the marker.
- Each read creates one empty first-schema store to learn its digest.

### Alternatives considered
- **Last-writer-wins for a restore, as in the import** — rejected by the owner: an old copy could
  replace what the user sees now.
- **Keep the random `uuid`s of the first-schema migration** — rejected: every read gives new ones,
  so a second restore would add every drink again.
- **`Hasher` for the derived `uuid`** — rejected: it is seeded per process.
- **Recognise the first schema by version identifiers** — rejected after a rehearsal on real data:
  the identifier is always `1.0.0`, so every real copy would have lost its stored `uuid`s.
- **A hardcoded digest table** — rejected: the system framework computes the value and nothing
  promises that it stays the same. The guard of ADR-0017 reads its digest at run time too.
- **`UserDefaults` for the read marker** — rejected: a change reaches the disk asynchronously, and
  the marker is needed exactly when the process ends.
- **A default profile, or a blocking setup window** — rejected by the owner.

Related: ADR-0010 (identity and last-writer-wins), ADR-0012 (onboarding authority), ADR-0017
(recovery safety net).
