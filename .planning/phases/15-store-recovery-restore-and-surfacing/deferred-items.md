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
