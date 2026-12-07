---
status: testing
phase: 12-test-foundation-and-error-characterization
source: [12-VERIFICATION.md]
started: 2026-12-07T11:44:32Z
updated: 2026-12-07T15:22:28Z
---

## Current Test

number: 1
name: Decide the FOUND-03 scope for amendments that the structural fingerprint does not encode (see Truth 6b)
expected: |
  Owner records one of: (a) accept the store-digest backstop as sufficient for option identity, defaults and relationship valueType changes, with the reason in DEVLOG; or (b) request a fix that encodes those properties (WR-05 style), followed by an owner-run golden regeneration after the fix
awaiting: user response

## Tests

### 1. Decide the FOUND-03 scope for amendments that the structural fingerprint does not encode (see Truth 6b)
expected: Owner records one of: (a) accept the store-digest backstop as sufficient for option identity, defaults and relationship valueType changes, with the reason in DEVLOG; or (b) request a fix that encodes those properties (WR-05 style), followed by an owner-run golden regeneration after the fix
result: pass
note: "Owner chose (a) on 2026-12-07: accept the store-digest backstop. Apple docs (NSPropertyDescription/NSAttributeDescription/NSRelationshipDescription versionHash) exclude defaultValue and relationship valueType from the store hash, so such edits cannot cause 'unknown model version'; option identity is now encoded by WR-05 (05aba3df). Reason recorded in docs/DEVLOG.md."

## Summary

total: 1
passed: 1
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps
