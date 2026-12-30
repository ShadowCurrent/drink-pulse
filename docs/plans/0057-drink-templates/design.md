# 0057 — Drink List and Drink Templates: Design

**Status**: approved by the owner on 2026-12-30, after the builder check
**Size**: large
**Created**: 2026-12-30

Everything here was decided in the conversation of 2026-12-30. The owner approved the proposals and the answers to the builder check as one list on the
same day. Items marked *(builder's call)* were added afterwards and shown to the owner with the plan.

## Intent

The first screen of Add Drink lists 16 built-in types, and most people drink a few of them. The user can hide the ones they do not need and
save their own drinks as templates, for example one specific beer, so that logging a usual drink takes little typing.

## Goals

- Hide single built-in types and single templates without deleting anything, and the Recent section as a whole.
- Create, edit, hide and delete templates.
- Create a template from a drink that exists or is being logged.
- Choose where templates stand in the Add Drink list.
- Hidden types, the layout and templates are part of the app's backup file.

## Non-goals

- New categories. A template always belongs to an existing type; a drink that fits none belongs to Custom.
- Hiding a whole section by one switch, except Recent. Single drinks in Recent cannot be hidden.
- Logging with one tap, manual order of the list, locked template values.
- Any change of a calculation, a guideline or the statistics. A template of type Custom counts as a mixed drink, as Custom does today.

## Anti-goals

- A past drink changes because a template was edited, hidden or deleted.
- A price or note is written into later drinks without the user having put it into the template.
- A user cannot find a hidden type any more.

## Terms

A **type** is a built-in row (`DrinkTypePreset`). A **template** is a drink the user saved (`DrinkTemplate`). The section is named
**My Templates**: Insights already has a "Your Drinks", and "My Drinks" next to it would be confusing.

## Behaviour

### Add Drink, step 1

- A hidden type or template is not in the list. A section without visible rows is not shown. Custom can be hidden like any other type.
- Recent can be hidden as a whole, and only as a whole. It is shown by default. The search still finds past drinks when it is hidden.
- Templates stand in one of two layouts, chosen by the user:
  - **Own section** (default): My Templates between Recent and the type sections, sorted by name. Not shown without a visible template.
  - **By category**: a template is a plain row directly after the row of its type, sorted by name, without indentation. It keeps that place when
    the type itself is hidden.
- Recent leaves out a drink that equals a visible template (see Equal drinks).
- The search finds everything, hidden rows included, and also templates. A template's name counts as a match for the offer of plan 0056.
  My Templates is the first section of the results in both layouts. A row from the history that equals a listed template is left out.
- The type lists of Edit Drink, of a searched name and of the template form always show all types.
- When no type and no template is visible, the list shows a short text that names the search and Settings > Drink List, below Recent if that has rows
  *(builder's call: the text does not wait for Recent to be empty, because the types are what the user would miss)*.
- A tap on a template opens step 2 filled with its values. All values step 2 has a field for
  can be changed, for this drink only; type and icon cannot, as for every other source. The logged drink gets the template's
  name and icon and is linked to it (`ConsumptionEvent.template`).
- A template opens with its own values, price and notes included, also when the user typed others before in the same Add Drink sheet.
- A drink logged from Recent or from the history keeps the icon of that drink. Today it gets the icon of the type. Edit Drink shows the stored icon.

### Equal drinks

One rule, in one place: same type, same volume, same strength by `AlcoholStrength.comparisonKey`, same trimmed name ignoring case. Recent, the search and
the switch of Add Drink use it.

### What a template holds

| Field | Rule |
|-------|------|
| Name, type, strength, volume, icon | always set; the icon starts as that of the type |
| Price with currency, notes | optional and empty at first; filled in means "use it every time" |
| Date, count | never part of a template |

There are no "remember this" switches: a filled field is remembered, an empty one is not.

### Template form

One form for new and existing templates. In order: name, type, icon, volume, strength, then price and notes with a footer that says they are filled in
for each drink. Save is disabled without a name. Choosing another type in an empty form sets that type's
volume and strength, except for values the user changed. Values that came from a drink or a saved template count as the user's and stay. The icon follows the
type unless it was picked or differs from the icon of the old type. The icon is picked from a small fixed set of emoji. The form allows a template equal to
another one, because the user sees what is saved. A volume or strength outside `ImportValidation` is replaced by the default of the type, so a damaged drink
cannot become a damaged template. Editing adds Hide (or Show) and Delete; Delete asks first.
Closing with changes asks, as Add Drink does.

### Ways to create a template

| From | How |
|------|-----|
| Settings > Drink List | Add button, empty form |
| History row | second button of the swipe to the right, after Log Again, labelled **Template**; also in the context menu and as an accessibility action, there as **Save as Template** |
| Edit Drink | round button directly left of the confirm button, separate from it (`ToolbarSpacer`), neutral colour |
| Add Drink, step 2 | switch **Save as Template** at the end of the form |

- History and Edit Drink open the form as a sheet, filled with the drink's type, icon, volume, strength and name. Price and notes stay empty even
  if the drink has them. Edit Drink passes what is on its screen, also when it is not saved yet; the drink itself changes only with its own confirm button.
- The full swipe on the leading edge stays off, so a swipe alone never creates anything.
- Step 2 of Add Drink is already in a sheet, and the HIG (Sheets, "Display only one sheet at a time from the main interface") advises against a
  second one. The switch creates the drink and the template together on confirm. It is disabled without a name and says why. Price and notes are not
  copied. It is not shown when step 2 was opened from a template. Closing without saving creates neither.
- The switch creates no second equal template. When the equal one is hidden, it is shown again.

### Settings > Drink List

- A row in Settings opens the screen: the layout picker, a switch for Recent, My Templates with an Add button, then the types in their four sections, each with a switch.
- A tap on a template opens its form. Its switch hides it without opening it.
- Without a profile the screen still shows and manages templates, because they do not depend on it. The type switches, the switch for Recent
  and the layout picker are not shown, as the other profile preferences are not.

## Data

One schema change for the whole feature: `SchemaV7`. **It is one-way**: once installed, an older build cannot open the store. The owner accepted this on 2026-12-30.

| Model | Change |
|-------|--------|
| `UserProfile` | add the hidden types (raw values of `DrinkCategory`; an unknown value is ignored), the template layout and whether Recent is shown |
| `DrinkTemplate` | add optional price, price currency and notes; remove `isFavorite` and `colorHex`; make the relationship `events` optional |
| `ConsumptionEvent` | none |

- This plan takes `SchemaV7`, before phases 15 and 15.1 of the roadmap are closed (owner, 2026-12-30). The index on `consumptionDate` of phase 17 becomes
  `SchemaV8`. The backup before the migration and the owner's own export cover the risk.
- `DrinkTemplate.events` becomes optional because CloudKit requires all relationships to be optional (Apple, "Syncing model data across a person's
  devices"). A migration test proves that every link survives. If it does not in a lightweight stage, stop and ask the owner.

- `DrinkTemplate.isArchived` is the "hidden" flag. It exists already and nothing used it.
- `isFavorite` and `colorHex` are removed: only backup and restore ever touched them. Their stored values are lost for good (approved by the owner on
  2026-12-30). No screen could create a template, so only an imported one can have such values.
- All new properties are optional or have a default. Removing an attribute is a lightweight change too, as in `v4ToV5`, so the stage is lightweight
  (ADR 0021). Freeze `SchemaV6` as it is.
- Every change calls `touch()`.
- Backup file: `ProfileRecord` and `TemplateRecord` get the new fields. A file without them imports: a missing profile field leaves the current
  value, and a template without price or notes has none. `isFavorite` and `colorHex` in an older file are ignored. A new file with
  templates cannot be imported by an older build, which requires `colorHex`. Prices follow the existing import limits.
- Restoring a recovered copy follows its present rules. Templates are visible now, so those that cannot be restored are counted on their own,
  in a line shown only above zero. The count of rejected drinks stays a count of drinks.
- The result of a JSON import names added and skipped templates too.
- The export leaves out a template whose amount JSON cannot hold and counts it in `leftOutCount`, as it does for drinks.
- A drink's link to its template is not part of the backup file today and stays that way. Nothing visible may depend on the link.
- "Delete Drinks Only" and "Delete Drinks and Profile" keep deleting templates, as today; the question already says so.
- Template names, notes and prices are user data: never logged.

## Approaches

**What the user can add.** Chosen: templates under existing types. Rejected: own categories. `DrinkCategory` is an enum behind the list sections and the
statistics; the gain would be a name and an icon, which a template has too.

**Where the hidden types are stored.**

1. `@AppStorage`: no migration, but not in the backup file and not in a later iCloud sync. This was the recommendation.
2. A field of `UserProfile` with `SchemaV7`. **Chosen by the owner**: the settings belong in the backup, and a migration is no reason to avoid it.
3. Built-in types as `DrinkTemplate` rows: rejected, because each device would create its own set and a later sync would duplicate them.

**Template from Add Drink.** Chosen: a switch in the form. Rejected: a pushed template form, which repeats the same fields and leaves a template behind
when the drink is dropped; a second sheet, for the reason above.

## Order of work

1. `SchemaV7`, backup and restore, with every field of the feature.
2. Drink List: hiding types.
3. Templates: form, list, both layouts, search, Settings.
4. Creating from History, Edit Drink and Add Drink.

Each step leaves the app complete. No build of a step goes to the owner's iPhone before the schema is final.

## Constraints

- `AGENTS.md`, above all the rules for schema changes, UI tests, accessibility up to AX5 and the 300-line limit. SwiftUI; UIKit only as a last resort and with the owner's approval first
  (see `handoff.md`).
- The owner exports a backup before the first `SchemaV7` build is installed on the iPhone.
- Strings are English and live in `Localizable.xcstrings`.
- Update `docs/domain.md` and `docs/architecture.md`, which call templates a future feature.

## Left to the builder

- The stored form of the hidden types, after checking what SwiftData and CloudKit support.
- Symbol and tint of the swipe and toolbar buttons, with 3:1 contrast.
- The emoji set, exact texts, and how the draft of Add Drink treats a template as a source.
