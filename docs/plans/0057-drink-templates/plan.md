# 0057 — Drink List and Drink Templates Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development with superpowers:test-driven-development to implement this plan task by task, in the waves below (the owner chose two implementers at once, overriding the one-implementer rule). Steps use checkbox (`- [ ]`) syntax for tracking.

**Status**: in-progress
**Size**: large
**Created**: 2026-12-30
**Frozen**: 2026-12-30

**Goal:** The user hides drink types they do not need and saves own drinks as templates, so that logging a usual drink takes little typing.

**Architecture:** `SchemaV7` holds the settings (in `UserProfile`) and the template fields. Views never pass a model around: a template travels as the value `TemplateValues`. Pure functions decide what the list shows and which drinks are equal; views render the result.

**Tech Stack:** Swift 6, SwiftUI, SwiftData, Swift Testing (unit), XCTest (UI). iOS 27.0, Xcode 27.3.

**Spec:** [design.md](design.md), approved 2026-12-30. Way of working and code facts: [handoff.md](handoff.md). Read both with this plan.

## Global Constraints

- `AGENTS.md` wins over this plan and over every skill. Read it first. Read a source file in full before changing it.
- SwiftUI only. When SwiftUI cannot do something, or the UI is unclear: stop that part and report to the main session, which asks the owner (see `handoff.md`).
- Apple documentation (Xcode MCP `DocumentationSearch`) before using or changing an Apple API. Report source, availability and reason.
- Main checkout: Xcode MCP for builds and tests. Worktree: `xcodebuild` with its own `-derivedDataPath build/` and its own simulator. Only **iPhone 18 Pro** simulators, never a physical iPhone. Check the run destination before each test run.
- Never the full suite. Unit: the classes of the changed area. UI: one class per run and one run at a time on the whole Mac. Take the lock first: `until mkdir /private/tmp/dp0057-uitest.lock 2>/dev/null; do sleep 15; done`, and `rmdir` it when the run ends, also after a failure.
- Every task starts with a failing test. Unit tests in Swift Testing, UI tests in XCTest. Check in the log that the new tests ran.
- Strings: `String(localized:)`, English, in `Localizable.xcstrings`. Only wave 1 and the main session edit that file. Reuse the keys of Task 3; report a missing one.
- No force-unwraps or `try!` in production code, no file header comments, at most 300 lines per Swift file, a preview for every view, zero build warnings.
- Never log a template name, note or price. Never change a calculation, a guideline or the statistics.
- Every change of a template or the profile calls `touch()`; a write that changes nothing does not.
- Commits are local, start with `[plan-0057]`, no AI attribution, no session link. Never push.
- No build with `SchemaV7` goes to the owner's iPhone before the plan is finished and the owner has exported a backup.

## Decisions made for this plan *(builder's calls, shown to the owner)*

1. **Hidden types are one `String`** (`hiddenTypesRaw`, raw values joined by commas, sorted), the layout is a `String` too. Plain attributes with a default are the simplest thing for the migration and for CloudKit; an unknown value cannot break the decoding of a profile. Unknown values are ignored on reading and kept on writing.
2. **Brandy & Cognac** is stored as `brandy`. A Cognac template stands after that row.
3. **The form has a switch "Show in Add Drink"** instead of a Hide button. It is saved with Save, so it cannot drop other edits. Delete stays a button that asks first.
4. **The form is a sheet everywhere**, with Cancel and Save, also from Drink List.
5. **A drink saved together with a new template is not linked to it.** Only a drink logged from a template is.
6. **The switch in Add Drink belongs to one form.** Opening another type turns it off, so it cannot create a template unnoticed.
7. **Price and notes typed on another form** never replace those of a template. They stay in the draft, and closing the sheet asks, because they would be lost.
8. **A template without a name** (possible only through an import) is listed under the name of its type.

## Review Focus

1. **An existing profile after the update.** Recent is still shown and nothing is hidden. Task 1.
2. **An old backup imported over changed settings.** Hidden types, layout and Recent stay as they are; templates with `colorHex` import. Task 2.
3. **A template with an odd serving (345 ml, 5.37 %) and another unit system or precision.** The exact values stay in the form and in the logged drink. Tasks 5 and 6.
4. **A fast double tap on Save in the template form.** One template. Task 5.
5. **Only the type of a saved 330 ml, 5.2 % template is corrected.** Volume and strength stay. Task 5.

## Waves and file ownership

Work happens on the branch `plan-0057-drink-templates`, made from the current HEAD of `gsd/v1.5-reliability-hardening`.

| Wave | Tasks | Where | Review |
|------|-------|-------|--------|
| 1 | 1, 2, 3 in this order | main checkout, one implementer | after each; Task 1 by two independent reviewers (data safety, match with the design) |
| 2 | 4 (A) and 5 (B) in parallel | one worktree each, from the end of wave 1 | after each, then merge A, build and unit tests, merge B, build and unit tests |
| 3 | 6 (C) and 7 (D) in parallel | one worktree each, from the merged wave 2 | as wave 2 |
| 4 | 8 | main checkout | two fresh reviewers for the whole diff |

A file has one owner per wave. A change outside the list goes to the main session. New test files belong to the task that creates them.

| Task | May change or create |
|------|----------------------|
| 4 (A) | `Features/AddDrink/`: `DrinkTypeListView*.swift`, `RecentDrinks.swift`, `HistoryDrinkMatches.swift`, `DrinkListContent.swift`, `Components/{AddDrinkSearchResults,DrinkTypeSections,AddDrinkListSections,AllHiddenHint}.swift`; their tests |
| 5 (B) | `Features/Templates/` except `TemplateValues.swift`, `Features/Settings/SettingsView.swift`, `Features/Settings/DrinkList/`, `Features/AddDrink/Components/DrinkServingSection.swift`, `Features/History/Components/{CustomNameSuggestionSection,PriceCurrencySection,EditNotesSection}.swift`; their tests |
| 6 (C) | `Features/AddDrink/`: `DrinkDetailInputView*.swift`, `AddDrinkDraft*.swift`, `AddDrinkRoute.swift`, `DrinkFormSource.swift`, `DrinkFormValues+Start.swift`, `Components/SaveAsTemplateSection.swift`; `Features/AddDrink/DrinkTypeListView.swift` only for a changed initializer; their tests |
| 7 (D) | `Features/History/`: `EditEventView*.swift`, `EditDrinkServing.swift`, `Components/{HistoryRowActions,HistoryEventRow}.swift`; their tests |
| main session | `Localizable.xcstrings`, `execution.md`, `docs/`, `.planning/`, `.claude/context/`, merges |

`DrinkTypeSections.init(query:row:)` and `DrinkTypeSelectionView` keep their interface in all waves.

---

### Task 1: SchemaV7

**Files:**
- Modify: `drinkpulse/Domain/{DrinkTemplate,UserProfile}.swift`, `drinkpulse/Domain/Persistence/MigrationPlan.swift`, `drinkpulse/Domain/Persistence/Schemas/SchemaV6.swift` (becomes a frozen snapshot, in the form of `SchemaV5.swift`); every compile error that the two removed fields cause (`TemplateRecord`, `DataImporter`, `RestoreMerge` only as far as needed to build)
- Create: `drinkpulse/Domain/Persistence/Schemas/SchemaV7.swift`, `drinkpulse/Domain/TemplateLayout.swift`, `drinkpulse/Domain/UserProfile+DrinkList.swift`
- Test: create `MigrationV6ToV7Tests.swift`, `GoldenSchemaTable+V7.swift`, `MigrationFixtures+V7.swift`, `MigrationPropertyCoverage+V7.swift` in `drinkpulseTests/Domain/Persistence/`, `drinkpulseTests/Domain/UserProfileDrinkListTests.swift`; follow "For a new schema version" in `.planning/codebase/TESTING.md` for the fixtures, `+Throwing`, `+Killed`, `RecoveredCopyFixture.Seed`, `SchemaV99`, and the tests that name `"SchemaV6"` as the current schema

**Interfaces — produces:**

```swift
// DrinkTemplate: without isFavorite and colorHex; new:
var price: Double?
var priceCurrency: String?
var notes: String?
@Relationship(deleteRule: .nullify, inverse: \ConsumptionEvent.template)
var events: [ConsumptionEvent]? = []
init(name: String, category: DrinkCategory, defaultVolumeMl: Double, abv: Double, icon: String,
     price: Double? = nil, priceCurrency: String? = nil, notes: String? = nil, isArchived: Bool = false)

// UserProfile: new stored properties, not in init
var hiddenTypesRaw: String = ""
var templateLayoutRaw: String = "ownSection"
var showsRecent: Bool = true

nonisolated enum TemplateLayout: String, CaseIterable, Sendable { case ownSection, byCategory }

extension UserProfile {
    var hiddenTypes: Set<DrinkCategory> { get }                  // unknown raw values ignored
    func setHidden(_ isHidden: Bool, type: DrinkCategory)        // normalizes with DrinkTypeGroup.pickerCategory, touches on a real change
    var templateLayout: TemplateLayout { get set }               // unknown raw value reads as .ownSection
}

// MigrationPlan
nonisolated static let v6ToV7 = MigrationStage.lightweight(fromVersion: SchemaV6.self, toVersion: SchemaV7.self)
```

- The golden row of V6 must stay unchanged and still match: it proves that the snapshot is the shipped shape. Never regenerate it.
- The previews of `DrinkTemplate` use emoji icons.

- [ ] **Step 1: Freeze V6** and add its frozen seed (`MigrationFixtures+V6` with the snapshot types). Run `SchemaGoldenHashTests`: V6 passes against its old row.
- [ ] **Step 2: Write the failing tests.**

```swift
// MigrationV6ToV7Tests, on real files, in the style of MigrationV5ToV6Tests
v6Store_keepsEveryValue_andEveryLink
    // profile, template, 2 drinks as seeded; linked.template?.uuid == template.uuid; template.events has exactly the linked drink
v6Store_startsWithNothingHidden_ownSection_andRecentShown
    // hiddenTypesRaw == "", templateLayoutRaw == "ownSection", showsRecent == true
v6Store_templateStartsWithoutPriceAndNotes          // all three nil
v6Store_manyLinks_allSurvive                        // 3 templates, 40 drinks linked in turn; every pair (drink uuid, template uuid) as seeded
olderStore_v1ToV5_getsTheSameDefaults               // parameterized over the older seeds
newValues_surviveAReopen                            // "beer,wine", byCategory, false, price 4.5 EUR, notes
deletingATemplate_keepsItsDrinks                    // after the migration: drinks remain, template == nil
v6Copy_isReadByTheRecoveredCopyReader
killedBeforeTheStep_migratesOnTheNextLaunch
killedAfterTheStep_opensAsItIs

// UserProfileDrinkListTests
hiddenTypes_ignoresUnknownValues                    // "beer,absinthe" → [.beer]
setHidden_keepsUnknownValues_andSorts               // "wine,absinthe" + hide beer → "absinthe,beer,wine"
setHidden_cognac_isStoredAsBrandy
setHidden_theSameValueAgain_doesNotTouch
templateLayout_unknownValue_readsAsOwnSection
```

- [ ] **Step 3: Run** both classes. Expected: they fail, because V7 and the properties do not exist.
- [ ] **Step 4: Implement**, then paste the printed golden row for V7 into its new file.
- [ ] **Step 5: Run** all classes of `drinkpulseTests/Domain/Persistence/` including `Recovery/`, `DrinkTemplateTests`, `ConsumptionEventTests`, `UserProfileDrinkListTests`. Expected: all pass. **If a link or a default does not survive the lightweight stage, stop and report**: the owner decides.
- [ ] **Step 6: Commit** `[plan-0057] add SchemaV7 for the drink list and templates`.
- [ ] **Step 7: Two independent reviews**, one for data safety, one for the match with the design. Task 2 starts when both are closed.

---

### Task 2: Backup, import and restore

**Files:**
- Modify: `drinkpulse/Domain/DataTransfer/{TemplateRecord,ProfileRecord,DataImporter,ImportResult,BackupExport,MergePlan,RestoreMerge}.swift`, `drinkpulse/Features/Recovery/{RecoveredPreview,RecoveredDataText,RecoveredDataView+Previews}.swift`, `drinkpulse/Features/Recovery/Components/{RecoveredPreviewSections,RecoveredSummarySection}.swift`, `drinkpulse/Features/Settings/Components/DataSection.swift`, `Localizable.xcstrings`
- Create: `drinkpulse/Domain/DataTransfer/ImportResult+Message.swift`
- Test: the existing classes of these types; create `TemplateTransferTests.swift` and `ImportResultMessageTests.swift` in `drinkpulseTests/Domain/DataTransfer/`

**Interfaces — produces:**

```swift
// TemplateRecord: without colorHex and isFavorite (old keys are ignored); new, all optional
var price: Double?; var priceCurrency: String?; var notes: String?
var isUsable: Bool      // known category, valid volume and strength; the one check of the import and of the restore

// ProfileRecord, all optional; nil leaves the value of the profile
var hiddenTypes: [String]?; var templateLayout: String?; var showsRecent: Bool?

struct ImportResult { imported, skipped, failed, errors, templatesImported: Int = 0, templatesSkipped: Int = 0, templatesFailed: Int = 0; var message: String }
MergePlan.rejectedTemplateCount: Int; RestoreResult.rejectedTemplates: Int; RecoveredPreview.rejectedTemplates: Int
```

- An unusable price (`PriceLimits`) becomes no price and no currency on a new template, and leaves the current ones on an updated one, as for drinks. A currency without a price is not kept.
- `BackupExport` leaves out templates whose volume or strength is not finite, drops a price that is not finite, and counts the left-out templates in `leftOutCount`, in both initializers.
- `message` replaces `DataSection.resultMessage`. The CSV import shows no template lines, because its counts are 0.
- `rejectedCount` keeps counting drinks only.

New strings: `settings.data.result.templatesImported` "%d templates imported", `.templatesSkipped` "%d templates skipped", `.templatesFailed` "%d templates failed"; `recovered.preview.rejectedTemplates` "Templates That Can't Be Restored".

- [ ] **Step 1: Write the failing tests.**

```swift
// TemplateTransferTests
roundTrip_keepsPriceCurrencyNotesAndHidden
roundTrip_keepsHiddenTypesLayoutAndRecent           // incl. an unknown type "absinthe"
oldFile_withColorHexAndFavorite_imports             // literal JSON of today's format; price and notes nil
oldFile_withoutProfileFields_leavesTheCurrentSettings
fileWithoutColorHex_imports
newerRecord_withoutPrice_clearsThePrice             // LWW: a template without a price has none
unusablePrice_isDropped_theTemplateImports
export_leavesOutATemplateWithInfiniteVolume_andCountsIt   // encoded() does not throw, drinks are all in
export_dropsAnInfiniteTemplatePrice
importResult_countsTemplates                        // 1 new, 1 older, 1 with volume 0 → 1/1/1
// MergePlanTests / RestoreMergeTests
invalidTemplate_isCountedOnItsOwn_notAsADrink       // rejectedCount 0, rejectedTemplateCount 1
restoredTemplate_keepsPriceNotesAndHidden
restoredProfile_keepsTheDrinkListSettings
// ImportResultMessageTests
message_onlyTemplates / message_drinksAndTemplates / message_csv_hasNoTemplateLines
```

- [ ] **Step 2: Run** them. Expected: fail. **Step 3: Implement.**
- [ ] **Step 4: Run** all classes of `drinkpulseTests/Domain/DataTransfer/`, `drinkpulseTests/Features/Recovery/` and `drinkpulseTests/Features/Settings/`; then the UI classes `ExportUITests` and `RecoveredDataUITests`, one run each. Expected: all pass.
- [ ] **Step 5: Commit** `[plan-0057] carry templates and list settings through backup and restore`.

---

### Task 3: The shared contract

**Files:**
- Create: `drinkpulse/Domain/DrinkIdentity.swift`, `drinkpulse/Features/Templates/{TemplateValues,TemplateActions,TemplateText}.swift`, `drinkpulse/Features/AddDrink/DrinkListSettings.swift`, `drinkpulse/UITestSeed+Templates.swift`
- Modify: `AddDrinkRoute.swift`, `DrinkFormSource.swift`, `RecentDrinks.swift` (identity only), `DrinkTypeListView.swift` (new route only) in `Features/AddDrink/`; `UITestSeed.swift` (one line), `Localizable.xcstrings`
- Test: `DrinkIdentityTests`, `TemplateActionsTests`, `TemplateTextTests`, `DrinkListSettingsTests` in the mirrored folders

**Interfaces — produces:**

```swift
/// The one rule for "the same drink": type, volume, strength by AlcoholStrength.comparisonKey, trimmed name ignoring case.
nonisolated struct DrinkIdentity: Hashable, Sendable {
    init(category: DrinkCategory, volumeMl: Double, abv: Double, name: String?)
}
// RecentDrink.id becomes a DrinkIdentity

/// A template as a value. Views, routes and drafts hold this, never the model.
struct TemplateValues: Hashable, Identifiable {
    let uuid: UUID; let name: String; let category: DrinkCategory; let icon: String
    let volumeMl: Double; let abv: Double
    let price: Double?; let priceCurrency: String?; let notes: String?; let isHidden: Bool
    var id: UUID { uuid }
    var identity: DrinkIdentity
    var displayName: String                         // the name, or the type's name when blank
    init(_ template: DrinkTemplate)
    static func sorted(_ templates: [TemplateValues]) -> [TemplateValues]   // localizedStandardCompare of displayName, then uuid
}
extension RecentDrink { init(_ template: TemplateValues) }                   // for RecentDrinkRow

/// What a new or changed template stores.
struct TemplateContent: Equatable {
    var name: String; var category: DrinkCategory; var icon: String; var volumeMl: Double; var abv: Double
    var price: Double?; var priceCurrency: String?; var notes: String?; var isHidden = false
}

@MainActor enum TemplateActions {
    enum Failure: Error { case saveFailed }
    typealias Save = (ModelContext) throws -> Void
    // Each saves earlier edits first, then its change, and rolls back only its own change on failure.
    static func create(_ content: TemplateContent, in: ModelContext, save: Save = …) throws(Failure)
    static func update(_ uuid: UUID, with: TemplateContent, in: ModelContext, save: Save = …) throws(Failure)   // a missing template: throws
    static func setHidden(_ isHidden: Bool, _ uuid: UUID, in: ModelContext, save: Save = …) throws(Failure)
    static func delete(_ uuid: UUID, in: ModelContext, save: Save = …) throws(Failure)
    /// For Add Drink. Inserts, or shows a hidden equal template again, or does nothing. Does not save and never rolls back: the new drink is pending in the same context.
    static func addOrShow(_ content: TemplateContent, in: ModelContext) throws
    static func template(_ uuid: UUID, in: ModelContext) throws -> DrinkTemplate?
}

struct DrinkListSettings: Equatable {
    var hiddenTypes: Set<DrinkCategory> = []; var layout = TemplateLayout.ownSection; var showsRecent = true
    init(); init(profile: UserProfile?)             // nil or removed profile: the defaults
}

// AddDrinkRoute:   case template(TemplateValues)
// DrinkFormSource: case template(TemplateValues); prefill and startingName return its values
```

**UI-test hooks** (`-dp_uitest` only, with a Release stub where production code calls them): dataset `templates` seeds the visible "House Lager" (beer, 500 ml, 5 %, 🍺), "Cellar Red" (wine, 175 ml, 13.5 %, 🍷, price 7.5 EUR, notes "Cellar"), the hidden "Zubr" (beer, 330 ml, 6 %), one drink equal to House Lager and one unnamed cider. `-dp_uitest_hidden_types <a,b>`, `-dp_uitest_template_layout <raw>`, `-dp_uitest_hide_recent YES` set the profile.

**Strings of the whole feature:**

| Key | Text |
|-----|------|
| `templates.section` | My Templates |
| `templates.action.short` / `templates.action.save` | Template / Save as Template |
| `templates.add` / `templates.new` / `templates.edit` | Add Template / New Template / Edit Template |
| `templates.name` / `templates.namePlaceholder` / `templates.icon` | Name / Required / Icon |
| `templates.optional.footer` | Price and notes are filled in every time you log this drink. |
| `templates.show` | Show in Add Drink |
| `templates.delete` / `templates.delete.title` / `templates.delete.message` | Delete Template / Delete This Template? / Drinks you logged with it stay in your history. |
| `templates.saveFailed.title` / `templates.saveFailed.message` | Couldn't Save / The change was not saved. Please try again. |
| `templates.switch.footer` / `templates.switch.needsName` | Saves this drink to My Templates too. Price and notes are not included. / Enter a name to save this drink as a template. |
| `unsaved.template.title` / `unsaved.template.message` | Discard Changes? / Your changes to this template are not saved. |
| `drinkList.title` / `drinkList.footer` | Drink List / Hidden drinks don't appear in Add Drink. You can still find them with the search. |
| `drinkList.layout` / `.ownSection` / `.byCategory` | Show Templates / In Their Own Section / By Category |
| `drinkList.recent` | Recent |
| `addDrink.allHidden` | All drinks are hidden. Search for a drink, or show drinks again in Settings > Drink List. |

Reuse an existing key where the same text exists for the same purpose (for example Discard).

- [ ] **Step 1: Write the failing tests.**

```swift
// DrinkIdentityTests
equal_forNoiseInTheStrength_caseAndSpaces     // 0.1+0.2 vs 0.3; " Żywiec " vs "żywiec"
different_forTypeVolumeStrengthOrName; blankName_equalsNoName
// TemplateActionsTests (in-memory container)
create_storesEverything_andTouches; update_changesOnlyTheTemplate_notItsDrinks
setHidden_sameValue_doesNotTouch; delete_keepsTheDrinks
failedSave_rollsBackTheChange_andKeepsEarlierEdits     // for create, update, setHidden, delete
update_missingTemplate_throws
addOrShow_new_inserts / _equalVisible_doesNothing / _equalHidden_showsItAgain / _neverSaves
// DrinkListSettingsTests: noProfile_isDefault; profile_isRead
// TemplateTextTests: every text exists and equals the table
```

- [ ] **Step 2: Run** them. Expected: fail. **Step 3: Implement.**
- [ ] **Step 4: Run** the new classes and all of `drinkpulseTests/Features/AddDrink/`; build without warnings. Expected: all pass, `Domain/` files 100 % covered.
- [ ] **Step 5: Commit** `[plan-0057] add the shared types, texts and test data of templates`. The reviewer checks the interfaces against Tasks 4 to 7. After this, a change of the contract needs the main session.

---

### Task 4 (A): Add Drink, step 1

**Files:** see the ownership table. Create `DrinkListContent.swift`, `Components/AddDrinkListSections.swift`, `Components/AllHiddenHint.swift`; tests `DrinkListContentTests`, `drinkpulseUITests/Features/AddDrink/DrinkListStep1UITests.swift`.

**Interfaces — consumes:** `TemplateValues`, `DrinkListSettings`, `DrinkIdentity`, `AddDrinkRoute.template`. **Produces:**

```swift
struct DrinkListContent: Equatable {
    enum Row: Hashable, Identifiable { case type(DrinkTypePreset), template(TemplateValues) }
    let recent: [RecentDrink]
    let templates: [TemplateValues]                       // My Templates; empty in .byCategory
    func rows(in group: DrinkTypeGroup) -> [Row]
    let showsHint: Bool                                   // no visible type and no visible template
    static func make(events: [ConsumptionEvent], templates: [TemplateValues], settings: DrinkListSettings) -> DrinkListContent
}
RecentDrinks.make(from:limit:excluding: Set<DrinkIdentity> = [])          // excluded before the limit applies
HistoryDrinkMatches.make(from:query:limit:excluding: Set<DrinkIdentity> = [])
```

- The view queries all templates and filters in memory. Template rows use `RecentDrinkRow`. Ids: `addDrink.templateRow`, `addDrink.section.templates`, `addDrink.allHidden`.
- Search: templates whose `displayName` matches by `SearchTextMatcher`, hidden ones too, in the first section; their names go into `AddDrinkSearchOffer.make(matchingNames:)`.
- Write the four type sections out. A `ForEach` over sections crashed the List (see `DrinkTypeSections`).

- [ ] **Step 1: Write the failing tests.**

```swift
// DrinkListContentTests
default_isTodaysList                                  // no templates, default settings: all 16 rows, Recent as before
hiddenType_isLeftOut; hiddenGroup_hasNoRows; hiddenBrandy_leavesOutTheSharedRow
ownSection_sortsVisibleTemplatesByName_andLeavesOutHidden
byCategory_putsTemplatesAfterTheirType_sorted; byCategory_keepsTheTemplateOfAHiddenType
byCategory_cognacTemplate_standsAfterBrandy; byCategory_hasNoOwnSection
recent_leavesOutADrinkEqualToAVisibleTemplate_andFillsUpToThree
recent_keepsADrinkEqualToAHiddenTemplate; recent_hidden_isEmpty
hint_onlyWithoutTypesAndTemplates                     // also with Recent rows present
// HistoryDrinkMatchesTests: excluding_dropsTheEqualRow_beforeTheLimit

// DrinkListStep1UITests (dataset templates)
test_ownSection_standsBetweenRecentAndTypes_withoutTheHiddenTemplate
test_byCategory_houseLagerFollowsBeer_alsoWhenBeerIsHidden
test_hiddenTypes_areGone_butTheSearchFindsThem        // hide beer, wine; search "beer"
test_search_findsAHiddenTemplate_once                 // "zubr"; and "house lager": one row, no Add row
test_everythingHidden_showsTheHint
test_recentHidden_theSearchStillFindsPastDrinks
```

- [ ] **Step 2: Run** them. Expected: fail. **Step 3: Implement.**
- [ ] **Step 4: Run** the unit classes of `drinkpulseTests/Features/AddDrink/`; UI, one run each: `DrinkListStep1UITests`, `AddDrinkTypeListUITests`, `AddDrinkSearchedNameUITests`. Expected: all pass.
- [ ] **Step 5: Look at it.** Previews of both layouts and the hint in light, dark and AX5. **Step 6: Commit** `[plan-0057] show templates and hide types in Add Drink`.

---

### Task 5 (B): Template form and Settings > Drink List

**Files:** see the ownership table. Create in `Features/Templates/`: `TemplateFormStart.swift`, `TemplateFormValues.swift`, `TemplateFormSheet.swift`, `TemplateIconPicker.swift`, `TemplateIcons.swift`; in `Features/Settings/DrinkList/`: `DrinkListSection.swift` (the row in Settings), `DrinkListView.swift`, `TemplateToggleRow.swift`; tests `TemplateFormValuesTests`, `TemplateIconsTests`, `drinkpulseUITests/Features/Settings/DrinkListUITests.swift`, `drinkpulseUITests/Features/Templates/TemplateFormUITests.swift`.

**Interfaces — consumes:** Task 3. **Produces** (used by Task 7):

```swift
struct TemplateFormStart: Identifiable, Equatable {
    enum Origin: Equatable { case empty, drink, template(UUID) }
    let id: UUID; let origin: Origin; let content: TemplateContent
    static func empty(unitSystem: UnitSystem, abvStepPermille: Int) -> TemplateFormStart    // Beer with its defaults
    static func drink(category: DrinkCategory, icon: String, volumeMl: Double, abv: Double, name: String?,
                      unitSystem: UnitSystem, abvStepPermille: Int) -> TemplateFormStart
        // unusable volume or strength → the type's default; blank icon → the type's icon; no price, no notes
    static func template(_ values: TemplateValues) -> TemplateFormStart
}
struct TemplateFormSheet: View { init(start: TemplateFormStart) }          // present with .sheet(item:)

struct TemplateFormValues: Equatable {                                      // the texts as entered
    init(_ start: TemplateFormStart, profileCurrency: String)
    mutating func changeType(to: DrinkCategory, unitSystem: UnitSystem, abvStepPermille: Int)
    var canSave: Bool                                                       // trimmed name not empty
    func isUnchanged(from: TemplateFormValues) -> Bool                      // compares what Save would store
    var content: TemplateContent
}
```

- Order of the form: name, type, icon, volume and strength (`DrinkServingSection` with `count: Binding<Int>?`, nil hides the count), price, notes with the footer, then for a saved template the switch and Delete. `.id(category)` on the serving section, as in `EditEventView` (wheel crash on a type change).
- The type opens `DrinkTypeSelectionView` inside the sheet. The name section reuses `CustomNameSuggestionSection` with title and placeholder as parameters.
- Icons: a fixed set of about 24 drink emoji that contains every icon of `DrinkTypePreset.all`; an icon outside the set is offered as an extra first choice. Each icon has a spoken name; the selected one has the selected trait.
- Cancel asks when something changed, a swipe down is blocked then (`interactiveDismissDisabled`), as in Add Drink. Save runs once; a failure shows the alert and keeps the form open.
- Drink List: layout picker (`PreferencePicker`) and Recent switch, My Templates with one row per template (tap opens the form, the switch shows or hides it) and Add Template, then the types with switches through `DrinkTypeSections`. A switch that is on means shown. Without a profile only My Templates. Profile values use `touchingBinding`. The row in Settings stands in its own section after Preferences.
- Ids: `settings.drinkList`, `drinkList.layout`, `drinkList.recent`, `drinkList.template`, `drinkList.template.switch`, `drinkList.add`, `drinkList.type.<category>`, `templateForm.{name,type,icon,price,notes,show,delete,save,cancel}`.

- [ ] **Step 1: Write the failing tests.**

```swift
// TemplateFormValuesTests
empty_startsAsBeer_withTheTypesDefaults_andCannotBeSaved
empty_changeType_takesVolumeStrengthAndIconOfTheNewType
empty_changeType_keepsWhatTheUserChanged              // each of volume, strength, icon alone
drink_changeType_keepsVolumeAndStrength / template_changeType_keepsThem    // 330 ml, 5.2 %
changeType_keepsAnOwnIcon; changeType_backAndForth_restoresTheIcon
drink_infiniteVolume_startsWithTheDefault; drink_strengthAboveOne_startsWithTheDefault
drink_hasNoPriceAndNotes
oddServing_isKeptExactly                              // 345 ml, 0.0537, imperial, step 5
currencyWithoutPrice_isNotStored; isUnchanged_ignoresSpacesAndProfileCurrency
// TemplateIconsTests: containsEveryTypeIcon; noDuplicates; everyIconHasAName

// DrinkListUITests
test_hideAType_addDrinkNoLongerListsIt_andShowItAgain
test_switchLayout_addDrinkFollows; test_hideRecent_addDrinkFollows
test_hideATemplateWithItsSwitch_doesNotOpenTheForm
test_noProfile_showsOnlyTemplates
// TemplateFormUITests
test_newTemplate_saveNeedsAName_thenAddDrinkListsIt
test_editTemplate_changesTheRow_andNotTheLoggedDrink  // History still shows the old name
test_deleteTemplate_asks_andKeepsTheDrink
test_cancelWithChanges_asks_withoutChangesCloses
test_doubleTapOnSave_createsOneTemplate
```

- [ ] **Step 2: Run** them. Expected: fail. **Step 3: Implement.**
- [ ] **Step 4: Run** the new unit classes, `drinkpulseTests/Features/{Settings,History}/`; UI, one run each: `DrinkListUITests`, `TemplateFormUITests`, `SettingsUITests`. Expected: all pass.
- [ ] **Step 5: Look at it** (form and Drink List: light, dark, AX5). **Step 6: Commit** `[plan-0057] add the template form and the drink list settings`.

---

### Task 6 (C): Add Drink, step 2

**Files:** see the ownership table. Create `Components/SaveAsTemplateSection.swift`; tests `AddDrinkDraftTemplateTests`, `AddDrinkTemplateSaveTests`, `drinkpulseUITests/Features/AddDrink/AddDrinkTemplateUITests.swift`. Split `AddDrinkDraft.swift` before it passes 300 lines. Read all `AddDrinkDraft*Tests` first.

**Interfaces — consumes:** Tasks 3 to 5. **Produces:**

```swift
struct DrinkPrefill { let volumeMl: Double; let abv: Double; let customName: String?; let icon: String }
// AddDrinkDraft
var savesTemplate: Bool        // kept for the same form, off when another form opens
```

- `DrinkFormValues.start` fills price, currency and notes from a template. An unusable price is an empty field.
- Draft: a template behaves as an entry (`.pastDrink`), and its price, notes and currency also win over earlier picks. Count and date follow as today. Changes the user makes there follow to other forms as today. `hasChanges` also counts a price or note pick that the open template form does not show.
- `save()`: the icon is `source.prefill?.icon`, or the type's when blank; for a template the event gets `template` through `TemplateActions.template(uuid)`, nil when it is gone. With the switch on, `addOrShow` runs after the drink is inserted, then one save for both; a failed save is logged by type and nothing is rolled back.
- The switch section is the last one of the form, not shown for a template, disabled with its reason without a name. Id: `drinkForm.saveAsTemplate`.

- [ ] **Step 1: Write the failing tests.**

```swift
// AddDrinkDraftTemplateTests
template_opensWithItsOwnPriceAndNotes_afterOthersWereTyped
template_untouched_afterATypedPrice_stillHasChanges; template_untouched_alone_hasNoChanges
backToTheType_bringsTheTypedPriceBack; template_countAndDateFollow
sameTemplateAgain_showsTheLastVisit; savesTemplate_isKeptForTheSameForm_andOffForAnother
// AddDrinkTemplateSaveTests
event_fromATemplate_hasNameIconAndLink; event_fromADeletedTemplate_hasNoLink
event_fromRecent_keepsTheIcon; event_blankIcon_getsTheTypesIcon
switch_createsOneTemplate_withoutPriceAndNotes_andNoLink; switch_equalHidden_isShownAgain
oddServing_isLoggedExactly                            // 345 ml, 0.0537

// AddDrinkTemplateUITests (dataset templates)
test_logFromATemplate_fillsPriceAndNotes_andHistoryShowsTheName
test_changeOnTheForm_doesNotChangeTheTemplate
test_switch_disabledWithoutAName_thenSavesDrinkAndTemplate
test_switch_notShownForATemplate; test_closingCreatesNeither
```

- [ ] **Step 2: Run** them. Expected: fail. **Step 3: Implement.**
- [ ] **Step 4: Run** `drinkpulseTests/Features/AddDrink/`; UI, one run each: `AddDrinkTemplateUITests`, `AddDrinkFlowUITests`, `UnsavedChangesUITests`. Expected: all pass.
- [ ] **Step 5: Look at it.** **Step 6: Commit** `[plan-0057] log a drink from a template and save one while logging`.

---

### Task 7 (D): History and Edit Drink

**Files:** see the ownership table. Create `EditEventView+Template.swift` and move previews to `EditEventView+Previews.swift` for the line limit; tests `EditEventTemplateStartTests`, `drinkpulseUITests/Features/History/SaveAsTemplateUITests.swift`.

**Interfaces — consumes:** `TemplateFormStart.drink(…)`, `TemplateFormSheet`.

- Row: leading swipe Log Again, then **Template** (`history.row.template`), full swipe stays off; context menu and accessibility action **Save as Template** after Log Again. The row's modifier owns the sheet, as it owns the delete question. If the sheet closes or misbehaves because the List rebuilds the row, report it; do not move to UIKit.
- Edit Drink: `ToolbarItem` with the template button (`editDrink.template`), `ToolbarSpacer(.fixed)`, then confirm. Neutral colour, spoken "Save as Template". It passes the values on the screen, saved or not. Closing the sheet leaves the unsaved edits as they are.
- Edit Drink shows the stored icon in its type row (`serving.icon`, the type's when blank).
- Symbol: one SF Symbol for template in both places, 3:1 contrast on its tint. Check that it exists in iOS 27.

- [ ] **Step 1: Write the failing tests.**

```swift
// EditEventTemplateStartTests
start_usesTheValuesOnTheScreen_notTheStoredOnes; start_hasNoPriceAndNotes; start_damagedDrink_usesDefaults
typeRowIcon_isTheStoredOne_andFollowsATypeChange
// SaveAsTemplateUITests
test_swipe_offersLogAgainThenTemplate_andAFullSwipeCreatesNothing
test_swipe_template_opensTheFilledForm_andAddDrinkListsIt
test_contextMenu_saveAsTemplate; test_searchResult_saveAsTemplate
test_editDrink_passesUnsavedValues_andTheDrinkStaysUnsaved     // change the name, template, save; Back asks; discard; History shows the old name
test_unnamedDrink_saveIsDisabledUntilNamed
```

- [ ] **Step 2: Run** them. Expected: fail. **Step 3: Implement.**
- [ ] **Step 4: Run** `drinkpulseTests/Features/History/`; UI, one run each: `SaveAsTemplateUITests`, `HistorySwipeActionsUITests`, `EditDrinkPushUITests`, `UnsavedEditUITests`. Expected: all pass.
- [ ] **Step 5: Look at it**, the toolbar included. **Step 6: Commit** `[plan-0057] save a past drink as a template`.

---

### Task 8: Accessibility, documentation, whole result

**Files:** create `drinkpulseUITests/Features/Templates/TemplatesAccessibilityAuditUITests.swift`; views only where an audit finds something; docs below.

- [ ] **Step 1: Audit tests** in the style of `AddDrinkAccessibilityAuditUITests`: step 1 in both layouts, the hint, Drink List, the form and its icon picker, step 2 with the switch, each light, dark and AX5. No new exemption without the owner.
- [ ] **Step 2: Run**, one class at a time: the new one, `AddDrinkAccessibilityAuditUITests`, `SettingsAccessibilityAuditUITests`, `EditDrinkAccessibilityAuditUITests`, `HistoryAccessibilityAuditUITests`. Fix the views until they pass; compare an old failure with the branch start.
- [ ] **Step 3: All of `drinkpulseTests`** with coverage: `Domain/` files of this plan 100 %, the rest by `AGENTS.md`. 300-line check. Clean build without warnings.
- [ ] **Step 4: Docs:** ADR 0023 (SchemaV7: settings in the profile, templates as values, optional relationship, rejected alternatives); `docs/domain.md`, `docs/architecture.md`, `README.md`, `.planning/PROJECT.md`, `.planning/codebase/` (all parts that this plan outdated), `current-focus.md`, `open-questions.md`, `INDEX.md`, DEVLOG entry with Apple sources.
- [ ] **Step 5: Commit** `[plan-0057] audit templates and update the docs`.

## After the tasks (main session)

1. Whole-diff review by two fresh reviewers: correctness and data safety; match with the design. One fix wave, then re-review of the fixes.
2. `superpowers:verification-before-completion` and the checklist of `AGENTS.md`. Record in `execution.md`: the owner chose unit tests plus scoped UI tests, no full suite.
3. Remove the worktrees, the extra simulator and the lock folder. `retrospective.md`, status `completed`.
4. `superpowers:finishing-a-development-branch`. No push without the owner's word.
5. Tell the owner: export a backup before the first `SchemaV7` build goes on the iPhone.
