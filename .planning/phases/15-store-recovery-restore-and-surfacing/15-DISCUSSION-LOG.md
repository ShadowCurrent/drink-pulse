# Phase 15: Store recovery: restore and surfacing - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md; this log preserves the alternatives considered.

**Date:** 2026-12-22
**Phase:** 15-store-recovery-restore-and-surfacing
**Areas discussed:** Scope, Card and navigation, Preview and merge, Profile and onboarding, Snapshot lifecycle and acceptance

The discussion was in Polish; options are translated. The first option was the recommended one in every question.

---

## Scope

Finding shown first: since Phase 14 no production path creates a snapshot on purpose, so the screens would serve practically only the owner's folder.

| Question | Options | Selected |
|----------|---------|----------|
| Phase 15 scope | Full scope, and approve Phase 15.1 with REC-17 | ✓ |
| | Full scope, no decision on 15.1 | |
| | Only REC-12, REC-13, REC-14; the rest waits for 15.1 | |

## Card and navigation

| Question | Options | Selected |
|----------|---------|----------|
| Card position on Today | At the very top | ✓ |
| | Under the hero card | |
| | At the bottom | |
| Where a tap leads | Screen pushed inside Today | ✓ |
| | Sheet over Today | |
| | Switch to the Settings tab | |
| Hiding the card without handling the data | Yes, on Today only (recommended) | |
| | No, it stays until the data is handled | ✓ |
| | Yes, and closing dismisses the data | |
| Section in Settings | Separate section at the top | ✓ |
| | Separate section next to Data | |
| | A row in the Data section | |

## Preview and merge

| Question | Options | Selected |
|----------|---------|----------|
| Same `uuid`, different content | The current record always stays | ✓ |
| | The newer change wins | |
| Apple Health after a restore | Ask after the restore | ✓ |
| | Write automatically | |
| | Write nothing | |
| Showing the result | On the same screen | ✓ |
| | Alert, like the import | |
| Preview detail | Numbers only | ✓ |
| | Numbers and a few recent drinks | |

**Notes:** the loss of the template link (D12) was stated as accepted, with an invitation to object. The owner did not object.

## Profile and onboarding

| Question | Options | Selected |
|----------|---------|----------|
| Today and Insights without a profile | Drinks yes, limits no | ✓ |
| | Whole screen replaced by a prompt | |
| | Mandatory window at start | |
| How to set the profile | Short profile sheet | ✓ |
| | Full onboarding | |
| Delete All Data | Delete the profile, show onboarding | ✓ |
| | Delete the profile, ask for a new one | |
| | Leave as is | |
| Unit without a profile | Grams of pure alcohol | ✓ |
| | Standard drinks by WHO | |
| | No amount | |

**Notes:** the rule "an existing profile is never changed; a missing one comes from the snapshot" was stated as a consequence of the merge decision.

## Snapshot lifecycle and acceptance

| Question | Options | Selected |
|----------|---------|----------|
| Access during the 30 days after handling | Yes, a quiet row in Data | ✓ |
| | No, it disappears | |
| Snapshot that cannot be opened | Reason and a copy of the files | ✓ |
| | Settings entry only | |
| Empty snapshot | Do not show, keep the file | ✓ |
| | Do not show, delete | |
| | Show like any other | |
| Acceptance on the owner's folder | Rehearsal on a copy, then the iPhone | ✓ |
| | Directly on the iPhone | |
| | Copy on the simulator only | |

## Claude's Discretion

No question was answered with "you decide". Open details are listed in CONTEXT.md. D-23 (rehearse opening the snapshot first) was added by Claude after the discussion as a risk check.

## Deferred Ideas

- Automatic local backups: Phase 15.1, REC-17.
