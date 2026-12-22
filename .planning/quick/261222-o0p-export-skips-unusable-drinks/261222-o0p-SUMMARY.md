---
phase: quick-261222-o0p
plan: 01
subsystem: data transfer (JSON backup)
tags: [export, tdd]
status: complete
requires: [quick-261222-iza]
provides:
  - BackupExport.leftOutCount
completed: 2026-12-22
---

# Quick 261222-o0p: the backup leaves out drinks JSON cannot hold — Summary

**Done:** both truths of the plan hold. The rule is in `docs/domain.md`, "Import limits".

**Red:** 3 unit cases failed with `EncodingError.invalidValue`, and the save panel did not open in the UI test.
**Green:** 49 of 49 on the iPhone 18 Pro simulator (export, round trip and import classes, two `ExportUITests`), no build warnings.

**Import:** no change needed. It already rejects such a drink and counts it as failed (261222-i7l).
**Review:** no separate reviewer for this change. Full suite not run.

## Self-Check: PASSED
