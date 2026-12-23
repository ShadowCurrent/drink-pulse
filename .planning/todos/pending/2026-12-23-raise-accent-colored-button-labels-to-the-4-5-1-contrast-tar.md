---
created: 2026-12-23T05:49:21.932Z
title: Raise accent-colored button labels to the 4.5:1 contrast target
area: ui
severity: minor
files:
  - drinkpulse/Assets.xcassets/AccentColor.colorset
  - drinkpulse/DesignSystem/Brand.swift:13
  - drinkpulse/Features/Recovery/Components/RecoveredUnreadableView.swift
---

## Problem

Button labels in the accent color miss the project target of 4.5:1 for body text. Measured on the simulator in plan 15-03,
on the screen of a recovered copy that cannot be read:

| Label | Light | Dark |
|-------|-------|------|
| "Try Again", "Dismiss Recovered Data" (17 pt semibold, bordered fill) | 3.64:1 | 3.95:1 |
| "Save a Copy to Files" | - | 3.63:1 |

"Set Up Profile" (15-02, bordered fill) is a related case: about 4.5:1 in Light and about 3.0:1 in Dark. The owner has not
decided yet whether that one stays.

Details: `.claude/context/open-questions.md`, "Accessibility findings of the recovered-data screen (15-03, 2026-12-23)".

## Solution

Fix it in the shared accent color or a shared button style, not on one screen: 15-UI-SPEC forbids a local tint. The accent is
used in the whole app, so check the other accent pairs too, and rerun the accessibility audits. Plan 15-04 Task 3 measures the
bordered buttons again; use those ratios.

Related: `2026-11-22-name-secondary-ink-and-add-increase-contrast-variants.md` (Increase Contrast appearances of the accent).
