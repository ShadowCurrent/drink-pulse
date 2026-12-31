# 0023 — Drink list settings in the profile, templates as values

**Status**: Accepted  
**Date**: 2026-12-31

## Context

Add Drink listed 16 built-in types, and most people drink a few of them. Plan 0057 lets the user hide types and save own drinks as templates.
Three things were open: where the choices of the user are stored, what a template is, and how the screens hold one.

`DrinkTemplate` existed since the first schema, but no screen could create or show one. `isFavorite` and `colorHex` were touched only by backup and
restore. `DrinkTemplate.events` was not optional, although CloudKit requires every relationship to be optional.

The owner approved the design, the schema change and the removal of the two fields on 2026-12-30.

## Decision

1. **The list settings are fields of `UserProfile`:** the hidden types, the place of the templates (`TemplateLayout`) and whether Recent is shown.
   They are part of the backup file and will sync with the profile later. Without a profile the defaults apply (`DrinkListSettings`).
2. **The hidden types are one `String`,** `hiddenTypesRaw`: raw values of `DrinkCategory`, sorted, joined by commas. The layout is a `String` too. A plain
   attribute with a default is the simplest form for the migration and for CloudKit, and an unknown value cannot break the reading of a profile.
   `hiddenTypes` ignores an unknown value, and `setHidden` keeps it. A stored `cognac` reads as `brandy`, because both share one row, and no switch
   could show it again otherwise.
3. **A template belongs to an existing type.** It adds a name, an icon and a serving, and optionally a price with its currency, and notes. A drink that fits no
   type belongs to Custom. `DrinkTemplate.isArchived` existed and is now the "hidden" flag.
4. **`isFavorite` and `colorHex` are removed.** Their stored values are lost for good. Only an imported template could have any.
5. **`DrinkTemplate.events` is optional,** as CloudKit requires. The delete rule stays `.nullify`: deleting a template keeps its drinks.
6. **`SchemaV7` with the lightweight stage `v6ToV7`.** Every new property is optional or has a default. `SchemaV6` is frozen as a snapshot of its unchanged
   shape.
7. **Templates travel as values.** Views, routes and drafts hold `TemplateValues`, never the model. The result of a query is read only through
   `TemplateValues.all(_:)`. A view can be rendered after a delete and before its `@Query` has the new result, and SwiftData ends the app when an attribute of
   a removed model is read. `all` leaves such templates out, also those whose delete is not saved yet. `TemplateActions` is the only writer from
   the screens, and it finds the template again by its `uuid`.
8. **A drink does not depend on its template.** It holds its own copy of all values, and nothing visible reads the link `ConsumptionEvent.template`. The
   link is not part of the backup file.

### Evidence for the stage

Apple does not document that defaults fill existing rows or that links survive, so tests on real store files pin both (iPhone 18 Pro simulator,
iOS 27.3). `MigrationV6ToV7Tests`: a V6 store keeps every value and link, also with the version identifier that production writes; 40 drinks keep the link to
the right one of 3 templates; stores of V1 to V5 get the same defaults; a process killed before or after the step loses nothing. The golden row of V6 did
not change.

## Consequences

- **One-way.** An older build cannot open a V7 store. No build with V7 goes to the owner's iPhone before a fresh backup export.
- An older build cannot import a new backup file that holds templates, because it requires `colorHex`. A new build imports old files: a missing
  setting leaves the current one, and the two removed fields are ignored.
- The index of Phase 17, planned as `SchemaV7` in ADR 0022, becomes `SchemaV8`.
- The last stage stays lightweight, so ADR 0021 needs no change.
- Every change of a list setting changes `modifiedDate` of the whole profile. With sync the newer profile wins as a whole.
- The raw values of `DrinkCategory` and `TemplateLayout` are stored and must not be renamed.
- A template can equal another one. Only the switch in Add Drink avoids a second equal one (`DrinkIdentity`, `docs/domain.md`).

## Alternatives rejected

- **`@AppStorage` for the settings:** needs no migration, but the settings would be missing in the backup file and in a later sync. This was the
  recommendation; the owner chose the profile.
- **Built-in types as `DrinkTemplate` rows:** each device would create its own set, and a later sync would duplicate them.
- **Own categories:** `DrinkCategory` is an enum behind the sections of the list and the statistics. The gain would be a name and an icon, which a
  template has too.
- **Passing the model to forms and routes:** a template can be deleted while a screen still holds it.
