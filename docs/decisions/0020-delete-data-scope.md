# 0020 — The user chooses what a delete removes

**Status**: Proposed  
**Date**: 2026-12-23

Amends decision 4 of ADR-0018. The rest of ADR-0018 stays as it is.

## Context

ADR-0018 has one delete: it removes everything, also the profile, and starts setup again. A user who only
wants an empty history then has to set up the profile a second time. The owner approved a choice on
2026-12-23.

## Decision

1. The Settings row "Delete Data…" asks in an alert with both options and a Cancel button:

   | | Delete Drinks Only | Delete Drinks and Profile |
   |---|---|---|
   | Drinks, templates, samples of the app in Apple Health | deleted | deleted |
   | Recovered copies, backups, temporary files | deleted | deleted |
   | Profile | stays | deleted |
   | Settings of the app | stay | stay |
   | `onboardingDone` | stays `true` | becomes `false` |
   | Afterwards | the user stays in Settings | setup starts |

2. Both options use the order of ADR-0018, decision 4, with the same rollback and the same report of what
   remains. The profile (step 4) and `onboardingDone` (step 5) are touched only by the second option.
3. Copies and backups go with both options. Otherwise the card on Today could offer to restore the drinks
   that the user has just deleted.
4. ADR-0012 stays valid: only the second option clears `onboardingDone`, after its save. An empty query
   result never does.

## Consequences

### Positive
- An empty history no longer costs the profile.
- No SwiftData migration: no model changes.

### Negative / trade-offs
- The user stays in the running app after the first option, so every screen must work when its drinks
  disappear. History and Insights return to today when the last drink is gone.
- Apple's Human Interface Guidelines prefer an action sheet for a choice like this one.
- At the largest text size Cancel is below the visible part of the alert, and the user has to scroll the buttons.
- No message confirms the first option.

### Alternatives considered
- **Two rows in Settings** — rejected by the owner: easy to mix up.
- **An own screen like "Transfer or Reset iPhone"** — rejected by the owner: too much for two options.
- **An action sheet (`confirmationDialog`)** — built first, then replaced by the owner on 2026-12-23. On the
  iPhone the system shows it as a popover without a Cancel button. Nothing can be restored after this delete,
  so a visible Cancel matters more here than the guideline.
- **Keep the copies and backups with the first option** — rejected, see decision 3.

Related: ADR-0012 (onboarding authority), ADR-0018 (restore policy and the missing profile).
