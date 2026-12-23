# Phase 15: deferred items

Found during execution, not caused by the plan, not fixed.

| Found in | Item | Evidence | Needs |
|----------|------|----------|-------|
| 15-02 | The `MetricTile` title "Alcohol-Free ..." on Today reports an element-less `textClipped` at the standard text size | The finding is gone when the title is short, and it appears with a profile too once the tiles are scrolled into view. Not reported at AX5. Strict expected failure in `NoProfileUITests` | Resolved 2026-12-23: at XXX Large the title "Alcohol-Free This Month" was really cut; it keeps its full height now |
| 15-02 | Element-less `contrast` on Today, the known gap D13-02 | Stayed when the week chart's bars and axis labels, the tile details and the tile icon colours were removed one at a time. With a profile and scrolled: 4 findings | Input for the pending todo `2026-12-11-localize-today-dark-over-limit-elementless-contrast.md` |
| 15-02 | Runtime message `Invalid frame dimension (negative or non-finite)` in the Insights UI test after the profile is saved | `docs/DEVLOG.md` records the same message on untouched screens. Cause not traced | Separate investigation |
| 15-02 | 13 actor-isolation warnings in `drinkpulseUITests/Features/History/HistorySegmentBarFitUITests.swift` (lines 13 to 23) | MCP build log of the test build. The file is unchanged since e8c676a0 (2026-12-21) | Small fix outside this phase |
| 15-03 | `dynamicType` on two footers and "Dismiss Recovered Data" in the recovered-data preview at the standard text size | No finding on the same footer on the summary, where it stays visible, and none at AX5. Strict expected failure in `RecoveredDataUITests+Audit` | Not accepted (owner, 2026-12-23): find the cause after 15-05, before the phase closes |
| 15-03 | Element-less `contrast` and `textClipped` on scrolled AX5 pages of the recovered-data screen | Two runs of the same page differed; no clipped text in the screenshots. Exempted without an element and on scrolled pages only | Not accepted (owner, 2026-12-23): find the cause after 15-05, before the phase closes |
| 15-03 | "Delete All Data" in Settings uses the red of the system, "Delete Recovered Data" the darker `dpDeniedText` | Seen in the screenshots of the `handled` scenario | Resolved 2026-12-23: the owner chose one red, both use `DestructiveLabel` |
| 15-04 | `dynamicType` on the Health question, its two buttons and the export footer on the summary at the standard text size | The same texts are large in the AX5 preview, and the AX5 audit has no finding. Same likely cause as the 15-03 record: they leave the viewport while the audit enlarges the text. Strict expected failure in `RecoveredCardUITests+Audit` | Not accepted (owner, 2026-12-23): find the cause together with the 15-03 record |
| 15-05 | The write of old drinks to Apple Health that the Settings switch starts (`HealthSection`) is not stopped by Delete All Data | Read in the code, not reproduced. It is independent of the recovery model, so `suspend()` does not know it. A sample written after the removal would stay, or the write could read a deleted drink | Resolved 2026-12-23 (owner): `HealthService.suspendWrites()`; reproduced by the review |
| 15-05 | A drink logged while Delete All Data removes the Health samples is deleted with the rest, but its own sample could stay without a report | Read in the code: the list for Health is made before the wait, the list for the delete after it. Needs a log action from outside of the app's screens or a very slow Health removal | Resolved 2026-12-23 (owner): writes are paused and the app is covered. The review reached it through Add Drink, so "Low" was wrong |
| 15-05 | A backup file (`drinkpulse-backup-<date>.json`, full history) that an older build left in the temporary folder survives Delete All Data, and no alert names it | One such file was seen on the owner's iPhone on 2026-12-19 (`open-questions.md`). The exporters of today use a document in memory (read in the code); `BackupExport.writeTempFile()` belongs to a transfer path that no screen uses. The task allowed the removal of the recovery folders only | Resolved 2026-12-23 (owner): Delete All Data removes both name patterns |
| 15 review | A process that ends between the save and the removal of the folders leaves `PreMigrationBackups` without a word. Recovered copies show up again on the card, backups do not | Read in the code. The window is a few milliseconds; the next Delete All Data removes them | Open, minor: a "clean-up pending" flag |
| 15 review | Too little free space and a read marker that cannot be written both show "Can't Read This Copy", so a good copy can look damaged | Read in the code. Try Again reads it once there is space; the text says that the files are unchanged | Open, minor: a text for low space |
| 15 review | `RecordDeduplicator.sweep` keeps one drink per `uuid` in the live store at launch. After a first migration that ended before its save, all drinks share one `uuid` (ADR-0019 covers copies only) | Reproduced 2026-12-23 on real files (`InterruptedFirstMigrationSweepTests`): 2 drinks before the sweep, 1 after. The coordinator covers a step that throws, not a killed process | **Open, data loss:** the owner chooses the fix, see below |

## Before Phase 15 closes (moved from the 15-05 handoff, 2026-12-23)

- **Accessibility exemptions, a separate task.** The owner accepts none of them: D11-31 on Today without a profile, `dynamicType`, findings
  without an element at AX5, the accent in Dark. Find the causes. The fix of the accent is outside of the phase (existing todo on contrast, with
  "Set Up Profile", 4.28:1 in Light and 2.95:1 in Dark), so ask the owner what happens with that one exemption at the close.
- **`NoProfileUITests/test_noProfile_accessibilityAudit_ax5` is red** (contrast of "Calories" and "Drinks" on Today; on `3d3f2888` only
  "Calories"). The delete with a choice of scope did not cause it. It belongs to the task on the exemptions.
- **Live store with one shared `uuid`: a data-loss bug, reproduced 2026-12-23.** Waiting for the owner's choice of the fix. Two tests of
  `InterruptedFirstMigrationSweepTests` stay red until then.
  - The step throws: safe. The rollback restores the backup and the next build migrates again (green test).
  - The process is killed inside the step: the `opening` journal stays. The next launch skips the backup, opens the half-migrated store, the
    open succeeds and clears the journal, and the sweep deletes all drinks but one (red test).
  - The store was left like this by a build before Phase 14, without a journal: the same loss (red test).
  - Templates go through the same `dedupe`, so they are at the same risk (read in the code, no test of their own).
  - A process killed inside the V2 to V3 step loses no drink, but `creationDate` stays 1970 (read in the code, not reproduced).
  - Only a store of the first schema is exposed. All release tags (v1.1 and later) already contain SchemaV4.
  - Option A, coordinator: a leftover `opening` journal with a readable digest that is not the current one restores the backup before the open.
    It repairs every killed step, but not a store without a journal.
  - Option B, sweep: rows that share a `uuid` and still have the 1970 clock get their own `uuid` and clock instead of being deleted. It repairs
    both red cases, but not `creationDate`.
  - Recommended: A and B together. Neither changes the schema or a migration stage.
- **Full suite:** recommended. The owner wants it before the close. Ask again right before the run.
- **Closing steps of `/gsd-execute-phase`:** wave hooks, regression gate and phase verification. None of them has run for wave 4.

Known and not new: `appintentsmetadataprocessor ... Metadata extraction skipped`, and 13 warnings in `HistorySegmentBarFitUITests.swift`.
