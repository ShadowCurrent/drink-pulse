---
phase: 12
review: 12-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "`seedNewerThanAppStore` skips the release-and-checkpoint protocol that `seedValidStore` documents as required"
  - id: WR-02
    severity: warning
    disposition: fixed
    title: "`GoldenSchemaCheck.changedLines` set-based diff can return an empty diff for a real structural change"
  - id: WR-03
    severity: warning
    disposition: fixed
    title: "Absolute temp paths can leak into failure output through `#expect` sub-expression expansion"
  - id: WR-04
    severity: warning
    disposition: fixed
    title: "`StoreMetadataReader.read` reports any non-row step result as `.noRow`"
  - id: WR-05
    severity: warning
    disposition: fixed
    title: "Structural fingerprint records only the number of attribute options, not which options"
  - id: IN-01
    severity: info
    disposition: open
    title: "Unremoved temp store in `makeContainer_opensCleanStore`"
  - id: IN-02
    severity: info
    disposition: open
    title: "`overwriteLastFullPage` leaks file handles on a throwing path"
  - id: IN-03
    severity: info
    disposition: open
    title: "`fileSize` swallows attribute errors, so the WAL wait can end early"
  - id: IN-04
    severity: info
    disposition: open
    title: "Live-container probe test compares file sizes of files a live container still owns"
open: 4
total: 9
recorded: 2026-12-07T12:01:20.441Z
---

# Phase 12: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | fixed | 12-REVIEW-FIX.md |
| WR-02 | warning | fixed | 12-REVIEW-FIX.md |
| WR-03 | warning | fixed | 12-REVIEW-FIX.md |
| WR-04 | warning | fixed | 12-REVIEW-FIX.md |
| WR-05 | warning | fixed | 12-REVIEW-FIX.md |
| IN-01 | info | open | - |
| IN-02 | info | open | - |
| IN-03 | info | open | - |
| IN-04 | info | open | - |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
Set `deferred` by hand and put the reason in the Source cell; both are preserved. A `|` in the reason is kept as prose and escaped on the next run.
Re-running the gate keeps every row it can. A row the current review no longer reports is kept and its Source cell flagged, so a finding does not leave this record silently. ONE exception: when a finding id is REUSED by a different finding, the earlier decision cannot keep a row — the id is taken — and it is dropped. A RECORDED decision (anything but `open`) is named on the console when that happens; a row still at `open` is replaced silently, because `open` records no decision to lose.
