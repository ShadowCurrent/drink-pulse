---
phase: quick-261222-o5y
plan: 01
subsystem: profile, drink forms, Settings
tags: [crash, tdd]
status: complete
requires: [quick-261222-iza]
provides:
  - UserProfile.abvStepPermille
completed: 2026-12-22
---

# Quick 261222-o5y: unknown ABV precision works as the default — Summary

**Done:** both truths of the plan hold. The rule is in `docs/domain.md`, "Import limits". No schema change.

**Red:** 4 unit cases, and the UI test at the Settings step (no option selected). The crash of the forms with 0 was not seen in a
run: the UI test stopped before it.
**Green:** 134 of 134 on the iPhone 18 Pro simulator, no build warnings. The UI test opens Settings, Edit Drink and Add Drink.

**Review:** no separate reviewer for this change. Full suite not run.

## Self-Check: PASSED
