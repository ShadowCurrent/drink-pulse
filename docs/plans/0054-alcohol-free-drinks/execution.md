# 0054 — Execution Log

Append-only. Never edit or delete previous entries.

---

## 2026-12-19 — Plan approved and frozen

- The owner approved the plan and asked for one review by a separate subagent after the last task. This replaces the
  plan's "no subagents" for the final review only; everything else is inline.

## 2026-12-19 — Task 1: the rule, Apple Health, History

### Done
- `LowAlcoholChoice` (Domain), `HealthService.performWrite` returns first at 0 %, capsule `LowAlcoholMarker` in `EventRow`.
- Red: 22 of 35 results failed on a skeleton (every new behaviour; the 13 green ones are old tests, "no capsule" cases
  and the unchanged 0.5 % Health write). Green: 78 of 78, with the older `HealthService` tests.

### Deviations from plan
- None. The two spoken capsule labels are in the catalog already; the form uses them in Task 2.

## 2026-12-19 — Task 2: strength from 0 % and the capsules in both forms

### Done
- The default strengths of all 17 types were pinned by a test first (green), then the presets got `defaultABV` in place of
  `defaultABVIndex`, then the range started at 0. The pin stayed green all the way.
- `LowAlcoholToggle` (state of both forms), `LowAlcoholRow`, caption under the card. Every strength the user picks, from the
  wheel, the AX5 rows or a capsule, goes through one setter that remembers the old strength and animates only when the
  capsule changes.
- Red: 15 of 97 results on skeletons, then 2 of 47 (see below). Green: all.
- `LowAlcoholUITests`: three flows (log and edit back, 0.1 % precision, type change while a capsule is on).

### Deviations from plan
- **Found while implementing:** with 0 % in the range, a strength of 0.1 or 0.2 % snapped to 0 % when the precision changed
  to 0.5 %, so a drink with alcohol became alcohol-free. `DrinkServingOptions.nearest` now never turns a strength above 0 %
  into 0 %. Test first (red: 0.1 and 0.2 %).
- `record(_:)` gets the strength from before each change, not every new one, so nothing has to watch the value.
- The History row has the identifiers `history.row.zero` and `history.row.low`: the capsule is hidden from VoiceOver, so the
  UI test finds it through its row.
- **Audit, for the owner to confirm:** `dynamicType` on the row title. One cause was real and is fixed: two titles in an
  `if`/`else` (now one title in `DPAdaptiveStack`). In Edit Drink it stayed: the audit enlarges the text and the sections
  above push the row off the screen. Checked by experiment: without the wheel/row swap it still fails, without the two
  sections above it passes. New exemption for this one text and type in the Edit Drink standard and dark audits, counted
  as a warning; Add Drink step 2 audits the same row without an exemption.
- Runs on the final code: `LowAlcoholUITests` with the five unit classes 100/100, `DrinkServingRowsUITests` green, the Add Drink
  step 2 audits 3/3 and Edit Drink audits 3/3, `EditStrengthIntegrityUITests` 2/2, `AddDrinkTypeListUITests` 9/9.

## 2026-12-19 — Task 3: Insights, Today, docs

### Done
- `AlcoholFreeDrinks` and `LoggedDrink.alcoholFree`, the report, the card under Alcohol-Free Time, the sentence on the entry
  card, the heading, and the Today tile (D0054-1).
- Red: 13 of 31 on skeletons, all in the new behaviour. Green: 132 of 132 with the older Your Drinks and Dashboard classes.
- The UI flow of the plan (`test_alcoholFreeDrinks_areCountedApart_andKeepTheStreak`) was written with the views and passed on
  its first run, so it was never seen red.

### Deviations from plan
- `LoggedDrink.init?` asks `LowAlcoholChoice` instead of `abv > 0`, so `init?` and `alcoholFree` can never both take a drink.
- New dataset `alcoholfreedrinks`. `yourdrinkshistory` also got 2 Lager Zero yesterday, so the Your Drinks audit sees the card.
- New class `HistoryLowAlcoholAuditUITests`: no earlier audit had a 0 % row. With a two-row list it reported the old
  "No earlier entries" footer as `dynamicType`, not the row. It now uses a longer list, with no new exemption.

### Verification (iPhone 18 Pro simulator, scoped runs)
- Unit: 294/294. Coverage 100 % for `LowAlcoholChoice`, `AlcoholFreeDrinks`, `LoggedDrink`, `LowAlcoholToggle`,
  `DrinkServingOptions`, `EventRowStrings`, `YourDrinksReport`, the report part of the view model and `DashboardViewModel`.
- UI: `YourDrinksUITests` 7/7, `DashboardAlcoholFreeUITests` 1/1, two `DashboardUITests`, audits of Your Drinks 4/4, Insights 4/4,
  History with a 0 % row 3/3, History 7/7.
- `test_historyCalendar_standard_hasNoAuditIssues` failed once and passed on the repeat: `dynamicType` on the days 27 to 31 after
  scrolling. The plan does not touch the calendar; the cause is not proven.
- Two runs were cancelled because the Mac went to sleep; they were repeated.
- Previews on iPhone 17e: form at XXX Large, Dark and AX5, History Dark, the Insights card Dark at AX5. Nothing is clipped.

## 2026-12-19 — Review by a separate subagent

No Critical or Important finding; five Minor ones.
- Fixed: missing end-of-task docs; two tests for existing behaviour (an edit to 0 % while Health fails, 5.25 % after a precision
  change), which passed at once; the comment of `LowAlcoholToggle.record`; one long signature; a too broad sentence in `domain.md`.
- Left as it is: a strength picked just before a precision change is not remembered (0.6 %, step to 0.5 %, second tap gives the
  earlier strength). Nothing stored is lost.
- Owner's decision (open-questions.md): the History day header counts 0 % drinks, the Today tile does not.

## 2026-12-19 — Most Logged groups by name and strength (owner)

Asked for after the review; it changes the Most Logged rule of plan 0053.
- One row is one name and one strength. The volume no longer splits a drink, on the card, on the screen and for the most logged
  alcohol-free drink. In Your Glass still adds up the real volumes.
- The screen shows "5.0%" where it showed "500 ml · 5.0%". The card adds the strength only to a name that repeats on it.
- Rejected: the volume on the card, because it keeps one drink split over several rows.
- Test first: 4 unit tests and the new UI test failed before the change. New dataset `samenamedrinks`.

## 2026-12-19 — Most Logged: category and category name (owner)

- One row is one category, name and strength. A name equal to the own category's name counts as no name, so an unnamed beer and
  a beer named "beer" are one row, and a wine named "Beer" is another. Before, named drinks ignored the category, so that
  wine was added to the beer with the same name.
- The name is dropped in the snapshot of Your Drinks only. Stored drinks, History, Recent and export keep it.
- VoiceOver says the category when two rows share a name ("Beer, Wine"), because only the icon shows the difference.
- Test first: 21 of 23 new unit cases and the new UI test failed before the change. New dataset `categorynames`.
- Owner: the History day header keeps counting 0 % drinks.
- Verified: 112 of 112 unit, `YourDrinksUITests` 9 of 9, Your Drinks audits 4 of 4, screenshots in Light, Dark and AX5.
  `month_workedExample` now compares the shown names, because a whiskey named "Whiskey" has no name of its own any more.

## 2026-12-19 — Clearer captions in Your Drinks (owner)

- "Weekend or Week" and "A Long Walk" say what the figure is and what the line and the minutes mean. The titles and the
  calculations stay. Rejected by the owner: new titles ("Weekend Share", "Walking It Off").

## 2026-12-19 — Accepted and merged locally (owner)

- Tried on the owner's iPhone, then merged into `gsd/v1.5-reliability-hardening`. The Edit Drink audit exemption stays.
- In Your Glass checked on request: the figures are right. The drawn bottom layer looks smaller than the share (about 2.7 % of
  the visible drink at 5 %), because the glass narrows and its outline covers the bottom. The owner leaves it as it is.
