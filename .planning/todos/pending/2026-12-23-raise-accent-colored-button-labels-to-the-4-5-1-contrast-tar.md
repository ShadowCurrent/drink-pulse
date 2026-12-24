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

"Set Up Profile" (15-02, bordered fill) is a related case: about 4.5:1 in Light and about 3.0:1 in Dark. The owner
decided on 2026-12-23 that it belongs to this todo.

Details: `.claude/context/open-questions.md`, "Accessibility findings of the recovered-data screen (15-03, 2026-12-23)".

## Solution

Fix it in the shared accent color or a shared button style, not on one screen: 15-UI-SPEC forbids a local tint. The accent is
used in the whole app, so check the other accent pairs too, and rerun the accessibility audits. Plan 15-04 Task 3 measures the
bordered buttons again; use those ratios.

Related: `2026-11-22-name-secondary-ink-and-add-increase-contrast-variants.md` (Increase Contrast appearances of the accent).

## Measurements of plan 15-04 (2026-12-23)

Label against fill, from the pixels of full-size simulator screenshots (iPhone 18 Pro, iOS 27.3, standard contrast). Label: `#2F6CC2` in
Light and `#3F86E8` in Dark. Target: 4.5:1.

| Button (bordered) | Light | Dark |
|-------------------|-------|------|
| "Set Up Profile" (in a card) | 4.28:1 on `#E9E9EB` | 2.95:1 on `#3B3E46` |
| "Try Again" (on the page) | 3.64:1 on `#D4D8E1` | 3.95:1 on `#272A33` |
| "Dismiss Recovered Data" (on the page) | 3.64:1 on `#D4D8E1` | 3.95:1 on `#272A33` |

All six miss the target. "Set Up Profile" in Light is lower than the estimate above (about 4.5:1). The plain accent rows "Add to Apple Health"
and "Not Now" and the title of the card on Today are reported by the audit in Dark only.

## Update 2026-12-24

The accent changed to `#1F5FC4` / `#76ACFF`, and prominent buttons use `Brand.accentFill`. Calculated on the old fills: "Set Up
Profile" 4.96:1 in Light and 4.64:1 in Dark, page buttons 4.21:1 in Light and 6.22:1 in Dark. The page is lighter now, so the
Light page buttons have to be measured again, and the audits of the recovered-data screens rerun, before this todo is closed.
