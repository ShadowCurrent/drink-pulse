# Domain Rules

## ABV convention

ABV is always stored as a **plain fraction** (0.0–1.0).
- 5% beer → `abv = 0.05`
- 40% whisky → `abv = 0.40`

Display layer multiplies by 100 to show "5.0 %". Input fields accept
percentage and divide by 100 before storing.

### Low and no alcohol (plan 0054)

`LowAlcoholChoice` is the one rule; it is derived from the stored strength and never stored itself.

| Strength | Case | Label | Meaning |
|----------|------|-------|---------|
| 0 % | `.zero` | `0.0%` | The only strength called "alcohol-free". No grams, no Apple Health sample, not a drink in Your Drinks or on the Today tile |
| above 0 % up to 0.5 % | `.low` | `≤0.5%` | An ordinary drink with its real strength. The capsule in the form logs 0.5 %, the upper limit of such a label |
| above 0.5 % | none | none | An ordinary drink |

The wheels start at 0 %. A strength above 0 % is never snapped to 0 % when the precision changes.
The "Drinks" tile on Today counts logs above 0 % (logs, not portions).
The day header in History still counts every logged portion, also at 0 %, because the row is listed under it.

## Calculations

### Mass of pure alcohol

```
alcoholGrams = volumeMl × quantity × abv × density
```

`volumeMl` is a **single portion**; `quantity` is how many were logged in one
entry (never fold the count into volume). Never store the derived mass — always
compute on the fly. **Hand-verify before changing.**

**Density depends on the display mode AND the selected guideline**
(`AlcoholUnit.density(for:)`, ADR-0006 / plan-0029, amending ADR-0005), so the
unit math lands on clean numbers for every country:

| mode | guideline | density (g/ml) | example |
|---|---|---|---|
| `.grams` | any | 0.789 (scientific ethanol, 20 °C) | 500 ml × 5% = 19.725 g |
| `.standardDrinks` | US, CA | 0.789 | US 355 ml × 5% = 14.00475 g = 100.034% of the 14 g drink; CA 341 ml × 5% = 13.45245 g = 100.018% of 13.45 g (not exact; see "Limit tolerance" in the Risk level section) |
| `.standardDrinks` | WHO, DE, AU, UK, custom | 0.8 | EU 500 ml × 5% = 20.0 g = 2.0 (WHO/DE/AU) / 2.5 UK |

`AlcoholUnit` has exactly two cases: `grams` and `standardDrinks` (the old `.units`
case was removed in plan-0029; the UK folds into `.standardDrinks` at 8 g/unit, 0.8
density). A persisted `"units"` — and any unknown raw value — decodes to
`.standardDrinks` via `AlcoholUnit.init(from:)` (lightweight migration, no store wipe).

**Physical mass always uses 0.789** (`AlcoholUnit.physicalDensityGramsPerMl`),
exposed as `ConsumptionEvent.pureAlcoholGrams`. Calories use it unconditionally
(kcal must not move when the user toggles units); **BAC, when added, also uses
0.789** — never the display-unit density.

### Calories (owner decision 2026-12-24)

kcal = physical mass (0.789) × **7 kcal/g** (`AlcoholUnit.kcalPerGram`), on Today, in Insights and in A Long Walk.
7 kcal/g (29 kJ/g) is the factor for alcohol in food labelling: Regulation (EU) No 1169/2011, Annex XIV. The heat of
combustion of ethanol is about 7.1 kcal/g, but that is not the nutritional value. Only the energy of the alcohol is
counted, not the sugar and other carbohydrates of the drink. Example: 500 ml × 5% × 0.789 × 7 = 138.075, shown as 138 kcal.

### Alcohol units (UK standard)

```
units = volumeMl × abv% / 1000     (NHS: 1 unit = 10 ml pure ethanol)
```

Example: 500 ml at 5% = 2.5 UK units. With the UK std-drinks display density of
0.8 g/ml, 1 UK unit = **8.0 g** (was 7.89 g; changed in plan-0025 so the unit
math is exact). **Hand-verify before changing.**

`AlcoholUnit` converts a mass in grams → the user's display unit via
`gramsPerUnit(for: guideline)` (grams = 1, UK = 8.0 g, US = 14 g, CA = 13.45 g,
WHO/DE/AU/custom = 10 g). `formattedValue` renders that to one decimal.
`unitLabel(for: guideline)` is guideline-aware: UK reads "units", every other
guideline reads "standard drinks", `.grams` always reads "g".

Consumption (mode-mass, summed with the active mode/guideline density) is compared
**directly** to the physical-gram guideline limits. In `.standardDrinks` mode for
the **EU/UK guidelines (WHO/DE/AU/UK/custom, 0.8 density)** this is an intended
~1.4% convention offset that makes one 500 ml 5% beer read exactly 100% of the WHO
daily limit. **US/CA have no offset** (consumption and limits both at 0.789).
Percentages are computed **exactly** and formatted only at the leaf — there is no
display-rounding layer apart from the one leaf formatter below, which nothing feeds back
into a calculation (the old `displayValue`/`displayPct`/`todayDisplayPct`
machinery was removed in plan-0025). The upper-threshold *classification* (not the
displayed figure) applies the limit tolerance described in the Risk level section,
because the US/CA drink at density 0.789 is not exactly 100% of its limit.

### Displayed percent of limit (owner decision 2026-12-05, audit S11, variant B)

Every percent-of-limit text goes through `DPPercent` (`DesignSystem/DPPercent.swift`).
The rule is display only; risk tier, gauge fill and every calculation keep the exact
fraction.

- Round to the nearest whole percent, **ties to even** (the default of Apple's percent
  `FormatStyle`; 12.5 reads 12, 13.5 reads 14). No cap at 100 (150% reads 150%). A
  negative, NaN or infinite fraction reads 0.
- **Guard against the shared over-limit rule** (`RiskLevel.isOverLimit(pct:)`, see Risk
  level): over the limit reads at least 101, within the limit never reads above 100, and at
  the limit (within the tolerance, on either side of 100%) reads exactly 100. The number
  therefore never contradicts the tier. Examples: 99.6 reads 99, 100 reads 100, 100.034
  (US one beer) reads 100, 100.3 reads 101, 113.6 reads 114, 0.29 reads 29.
- The Alcohol-Free Days share rounds the same way **without** the guard (it is not a
  percentage of a limit): 0.996 reads 100. The Insights hero trend percent (a signed change)
  is a different quantity (see "Insights period trend").
- Known limit: the 50% safe/caution boundary has no such guard, so 49.6% reads 50% while
  its tier is safe.
- Used by the Today hero arc, the gauge rows on Today and Insights (visible and spoken),
  the This Week bar labels, the weekly alert card and the Alcohol-Free Days share.

### Insights period trend (owner decisions 2026-12-05, audit M7)

The hero trend line (`InsightsTrend`, `InsightsViewModel+TrendWindows`) compares the shown
period with the previous one. It is derived at read time from the same per-day grams; the hero
total, chart and guideline comparisons are unchanged.

- **Compared windows (owner decision 2026-12-06, replaces D-03).** The current side is the
  shown period up to the last shown day (today, or the day of a drink dated tomorrow; see "The
  day of a drink"): the running period (offset 0) of Week, Month and Year counts its
  grams so far, a completed past period (offset below 0) counts all of its days. The previous
  side is always the **whole** previous period, and the total in the parentheses is that whole
  period. This is the intended definition, not a compromise: the trend reports actual intake so
  far against the whole previous period and never projects how the running period will end (it
  cannot assume the user keeps drinking, or stops). Early in a running period it therefore
  usually reads as a decrease, which is correct. The same-elapsed-days window of D-03 (2026-12-05) was dropped. All Time has no
  trend line.
- **Unchanged band (D-01).** `|change| <= 0.01`, inclusive: the text reads "0%" next to the
  `equal` symbol, so icon and number cannot disagree. Outside the band the symbol is
  `arrow.up.right` / `arrow.down.right` and the text is the nearest whole percent with its sign
  (`.rounded()`, ties away from zero). The trend stays neutral (no colour judgement).
- **No previous drinks (D-02).** When the compared previous total is 0 g, whatever the current
  total, the line reads "No drinks in previous <week|month|year>" with no percent and no symbol:
  neither `equal` nor an arrow is true when there is nothing to compare.
- The trend percent is **not** routed through `DPPercent`: that helper returns 0 for any
  non-positive fraction (a decrease would read "0%" with a down arrow) and carries a limit guard
  that is meaningless for a signed change. It is a different quantity from the limit percent.

### BAC — Widmark (not yet implemented)

```
BAC‰ = pureAlcoholGrams / (bodyWeightKg × r × 10)
     − eliminationRate × hoursElapsed
```

- `r` = 0.68 for males, 0.55 for females
- `eliminationRate` ≈ 0.15 ‰/hour (configurable)
- Display as **‰ (per mille)** in EU builds, **% BAC** in US builds — never mix.
- Always label as an estimate; never present as medical advice.

- **Time comes from `consumptionDate` only**, the absolute instant. Never use the day of a drink or a displayed time for
  `hoursElapsed`: both follow the zone of the drink, so two drinks from different zones can be hours apart although they
  show the same time.
- Accepted by the owner (plan 0055): a time typed by hand for another zone than the phone's is stored as a wrong instant, because
  the forms have no zone row. The day stays the typed one, but a BAC curve would be wrong by the difference of the zones. Settle
  this before BAC is built.

**Do not implement BAC without explicit confirmation.**

## Volume units (display only)

`volumeMl` is the **canonical, exact** stored value for every serving. The
`UserProfile.unitSystem` (`.metric` / `.usCustomary` / `.imperial`) governs only
how that volume is *displayed* and which serving presets are *offered* for new
drinks — it never changes stored data, grams, calories, BAC, guideline %, or
risk (all of those derive from canonical `volumeMl` × physical density). Volume
unit and `alcoholUnit` / `guidelineChoice` are independent (plan-0030).

### Conversion constants (domain rule)

```
1 US fluid ounce       = 29.5735 ml   (UnitSystem.mlPerUSFluidOunce)
1 imperial fluid ounce = 28.4131 ml   (UnitSystem.mlPerImperialFluidOunce)
```

Clean display anchors: 355 ml = 12.0 US fl oz, 473 ml = 16.0 US fl oz,
568 ml = 20.0 imperial fl oz, 284 ml = 10.0 imperial fl oz.

### Rounding policy (domain rule)

`formatVolume` (the raw renderer, e.g. History subtitle / orphaned-serving fallback):

- `.metric` → whole millilitres (`"500 ml"`).
- `.usCustomary` / `.imperial` → fluid ounces to **one decimal place**
  (`"16.9 fl oz"`).

Conversion and rounding live in the Domain layer (`UnitSystem+Volume.swift`,
pure on `(ml, unitSystem)`). ml→oz→ml is lossy in floating point; storage always
keeps the canonical ml and never adopts a displayed/re-parsed oz value.

### Serving-label rule (domain rule, plan-0031, hand-verified)

`servingVolumeLabel` is the **serving-list / picker** renderer (distinct from
`formatVolume`). It adopts pint mode for imperial:

- `.metric` → whole ml (`"568 ml"`).
- `.usCustomary` → ounces, whole or one decimal, with the `.0` dropped
  (`"16 oz"`, `"16.9 oz"`, `"1.5 oz"`).
- `.imperial` → **pint** when pint-native (`"⅓ pint"`, `"½ pint"`, `"⅔ pint"`,
  `"1 pint"`, `"2 pints"`; UK pint = 568 ml), otherwise ounces (`"4.4 oz"`).

`isRoundServing(ml)` decides whether an **inline ml hint** is appended to a
composed serving label (`"Small · 4.4 oz · 125 ml"`): a value is *round* (no hint)
when it lands on a **whole or half ounce**, OR (imperial only) on a **clean pint
fraction**. Metric never hints. The hint uses `Int(ml.rounded())` — never
`Int(ml)` — so non-integer ml (14.78, 444.5) round rather than truncate.

Consequence: a real measure that happens to land exactly on a half ounce
(e.g. 355 ml = 12.5 imp oz, 70 ml = 2.5 imp oz) renders cleanly *without* the ml
hint; the hint appears only for genuinely off-grid values (125 ml = 4.4 oz).

### Region-tag policy (domain rule, plan-0031 — REVERSES plan-0030)

plan-0030 tagged an option to a unit system **only** where its number was a
natural round serving there. plan-0031 **reverses** this to give the US/imperial
serving lists realistic depth:

- **R (round-native)** — a clean round serving in the tagged unit (355 ml = 12 oz
  US).
- **M (real measure)** — a real, deliberately non-round serving in the tagged unit
  (UK 125 ml wine = 4.4 imp oz); the inline ml hint makes the odd oz intentional.
- **X (cross-borrow)** — a serving borrowed across systems (355 ml → imperial,
  568 ml → US as "Stovepipe" and into metric, 500 ml → US/imperial).

Per-region display names (`VolumeOption.regionNames`) let one canonical-ml option
read differently per unit (568 ml = "Pint" in metric/imperial, "Stovepipe" in US).
The merged-568 model keeps each `volumes(for: unit)` list free of duplicate ml.

Label string assembly composes the per-region name + `servingVolumeLabel` +
optional ml hint (`VolumeOption.label(in:)`).

## Entities

### DrinkTemplate
A drink the user saved to log it again with little typing (plan 0057, [ADR-0023](decisions/0023-drink-list-and-templates.md)). It always
belongs to a built-in type; there are no own categories. A type is a built-in row (`DrinkTypePreset`), a template is a stored record.

- `name`, `category`, `icon`, `defaultVolumeMl`, `abv` — always set. The form does not save without a name; only an import can bring a blank one,
  and the type's name is shown then.
- `price: Double?`, `priceCurrency: String?`, `notes: String?` — optional. Filled in means "use it for every drink from this template". A currency is
  stored only with a price.
- `isArchived: Bool` — the template is hidden in Add Drink. The search and Settings > Drink List still show it.
- `events` — the drinks logged from it, optional because CloudKit requires it. `deleteRule: .nullify`: deleting a template keeps its drinks.
- `uuid` and `modifiedDate` — identity and last-write-wins clock, as on `ConsumptionEvent`. `isFavorite` and `colorHex` were removed in `SchemaV7`.

A volume or strength outside the import limits, which only a damaged drink or template can have, opens in the template form as the default of its type. In step 2 of Add
Drink the same holds for a template, but not for a past drink, which opens with its stored values.

### What a template brings to a drink (domain rule, plan 0057)

| Value | Drink logged from the template |
|-------|--------------------------------|
| Type and icon | taken over; they cannot be changed in Add Drink |
| Name, volume, strength, price with currency, notes | filled in; a change on the form is for this drink only |
| Date and count | never part of a template: now, and 1 |

- The drink stores its own copy of every value and a link to the template. Editing, hiding or deleting a template never changes a logged drink.
- In the other direction, a template made from a drink never gets its price, notes, date or count.
- No calculation, guideline or statistic knows templates. A drink from a template of type Custom counts as a mixed drink, as every Custom drink does.
- Log Again copies the link. A backup file and a restore do not hold it, and nothing visible depends on it.
- A drink that is saved together with a new template (the switch in Add Drink) is not linked to it.

### Equal drinks (domain rule, plan 0057)

`DrinkIdentity` is the one rule for "the same drink": same type, same volume, same strength by `AlcoholStrength.comparisonKey`, same trimmed name
ignoring case. No name and a blank name are the same. Date, count, price, notes and icon do not matter.

| Used by | Effect |
|---------|--------|
| Recent | lists each drink once and leaves out one that equals a visible template |
| Search in Add Drink | leaves out a past drink that equals a listed template, also a hidden one |
| Switch Save as Template in Add Drink | creates no second equal template; when only hidden ones are equal, one is shown again |

The template form does not use it: there the user may save a template equal to another one.

### ConsumptionEvent
Single logged drink. Captures a snapshot of its display fields
(category, icon) at insert time so the record is self-contained.
`template` is an optional back-reference. Nil says nothing about the origin: the
drink was logged without a template, saved together with a new one, imported or
restored, or its template was deleted. (The deprecated `name` snapshot was
**removed in plan-0023 / SchemaV2** — the display name is derived from
category + volume; see "Naming".)

Additional fields:
- `uuid: UUID` — stable record identity (plan-0023). NOT `@Attribute(.unique)`
  (CloudKit can't enforce it), so de-dup/upsert by `uuid` lives in app code
  (`RecordDeduplicator`, importer). `duplicated()` mints a fresh `uuid`. Rows that share a `uuid`
  and still have the 1970 clock are different drinks, not duplicates (ADR-0021).
- `modifiedDate: Date` — last-write-wins clock (plan-0023). Set to `.now` on
  create and on every edit (`touch()`); drives import LWW + the de-dup sweep.
- `consumptionDate: Date` — when the drink was **consumed** (user may backdate).
  Renamed from `timestamp` (plan-0023); `@Attribute(originalName: "timestamp")`
  maps the old column so no data is lost, and the backup wire key stays
  `"timestamp"`. An absolute instant; the day comes from it together with `timeZoneIdentifier`.
- `timeZoneIdentifier: String?` — IANA identifier of the zone the drink was logged in (plan 0055, `SchemaV6`,
  [ADR-0022](decisions/0022-drinks-keep-their-time-zone.md)). Every new drink, also from Log Again, gets the zone of the phone.
  Edit Drink shows and edits the time in this zone and never changes the zone. Nil or unknown: the zone of the phone is used.
  Drinks from before V6 got `Europe/Berlin` in the migration.
- `creationDate: Date` — when the record was **created/logged** (non-optional).
  New inserts seed it from `consumptionDate`; the V1→V2 migration backfills
  existing rows from their `consumptionDate`. Metadata only — no calculation uses it.
- `volumeMl: Double` — volume of a **single** portion (the count is `quantity`).
- `quantity: Int = 1` — number of identical single portions logged in this one
  entry (e.g. "Bottle · 500 ml ×10"). Additive defaulted field → lightweight
  SwiftData migration. Mass = `volumeMl × quantity × abv × density`.
- `enteredUnit: UnitSystem?` — unit-system **provenance** (plan-0031 / ADR-0007).
  The unit in effect when the drink was logged; drives which serving *name* is
  shown so it stays stable across later unit-mode switches. Optional, default nil
  (additive lightweight migration; legacy events name via the current profile
  unit). Never edited after log time, never affects any calculation.
- `price: Double?` — amount paid, 0 to 1 000 000 000 (`PriceLimits`), never negative. Captured in Add/Edit.
- `priceCurrency: String?` — ISO 4217 code the `price` was entered in (plan-0034).
  Persisted **with** the price so a stored amount is never reinterpreted when the
  user later changes `UserProfile.currency`. Optional, default nil (additive
  lightweight migration; legacy/no-price events fall back to the profile currency
  for display). Seeded from the profile currency at entry, overridable per event.
  Never affects any calculation. Currency choices: `CurrencyCatalog.common`
  (a short common list, not full ISO 4217).
- `notes: String?` — free-text note, entered in Add and Edit Drink.
- `location: String?` — venue or place name; scaffolded for future use, not yet in UI.
- `healthKitUUID: UUID?` — device-local cache of the Apple Health sample this event
  was written to (plan-0036, SchemaV4; additive optional → lightweight migration).
  **Never exported, never synced** — an HKSample UUID is meaningful only on the
  device that created it; the durable cross-device key is the sample's
  `metadata["dp_event_uuid"] == uuid`. Never affects any calculation. See ADR-0011.

### The day of a drink (domain rule, plan 0055)

A drink belongs to the calendar day, and shows the time, of its own zone. "Today" is the current day in the phone's zone.

- `ConsumptionEvent.day(in:)` is the one rule: the year, month and day of `consumptionDate` in the drink's zone, as the start of
  that day in the phone's calendar. The day is never stored. Example: a beer at 23:30 on 24 December in Warsaw stays on the 24th
  and at 23:30 on a phone in Istanbul, where that instant is 01:30 on the 25th.
- Used by Today, the 7-day and 30-day amounts, Insights, Your Drinks, History (list, search, calendar, marks), the logging haptic and the
  weekly summary. Only the date range of a recovered copy in Settings uses the phone's zone.
- Rows of one day are ordered by instant, so the times of two zones can look unsorted.

**A drink dated tomorrow.** After a flight west a drink can lie on a day that has not started on the phone: 02:00 on Wednesday in
Istanbul, then New York, where it is still Tuesday evening.

| Place | Rule |
|-------|------|
| Today and the logging haptic | count it when its day starts |
| 7-day and 30-day amounts | count it at once; the window ends at that day and does not get longer (see below) |
| Bars of This Week | the bar of that day stays empty until the day starts |
| History | listed under its date; the calendar reaches that day, today stays the default |
| Insights, Your Drinks | count it in the period of its day; the forward arrow reaches the next week, month or year when the drink lies there, and no further |
| Alcohol-free days and streaks | the day is a future day until it starts |

**The last shown day** (`Calendar.lastDay(now:drinkDays:)`) is today or the later day of a drink, at most **two days** ahead. The furthest real
case is two: at 23:30 in Pago Pago it is 00:30 two dates later in Kiritimati. A day further ahead is a wrong date: it does not move
the bound, so it cannot stretch an average. The bound ends the History calendar, Year, All Time, the weekday averages, the
current side of the trend, Your Drinks and the spend of Year and All Time. Week and Month in Insights always show
the whole period, so there a wrong date inside the period still counts in the total and the spend.

**The 7-day and 30-day window** ends at the last shown day and starts 6 or 29 calendar days before it, so it always has exactly 7 or
30 days and fits the limit it is compared with. Without a drink dated tomorrow it ends today. Example: on Tuesday 22 December the seven
days are 16 to 22 December; with a drink dated Wednesday the 23rd they are 17 to 23 December, before and after midnight. A date more
than two days ahead is in neither amount.

**Accepted limit: Add Drink left open during a flight.** The sheet keeps the instant it had, but the drink gets the phone's zone at the
moment of saving. After a flight east it can therefore land on the next day.

### Apple Health write-back mapping (domain rule, plan-0036)
HealthKit has **no grams-based alcohol type**. Logged drinks are mirrored to
`numberOfAlcoholicBeverages` as a **count = `pureAlcoholGrams / 14.0`** (Apple fixes
one beverage = a US standard drink = 14 g). The 14 g divisor is **fixed** —
independent of the user's guideline/display unit — so Health values never shift when
the user toggles units, matching the calories/BAC posture of using physical 0.789.
A 0 % drink is not mirrored: no sample with the count 0. An edit to 0 % deletes the event's sample, and an edit from 0 % to a
higher strength writes one (plan 0054).
The count is written at full `Double` precision (no rounding); grams are recoverable
as `count × 14`. This is a derived output only — no stored value and no existing
calculation changes. The time zone of the drink is not written (ADR-0022); the sample keeps the instant.

### UserProfile
SwiftData singleton. `id = "singleton"` is **no longer** `@Attribute(.unique)` —
the constraint was dropped for CloudKit (plan-0023 / SchemaV2), and the single-
profile invariant is now enforced in code by `UserProfileStore` (de-dupe keeping
the newest `modifiedDate`). It never creates a profile: only the user's own choice in
onboarding or the profile sheet, or an import, does (see "Without a profile").
Holds: `bodyWeightKg`, `biologicalSex`,
`guidelineChoice`, `weeklyGoalGrams`, `unitSystem`
(metric / usCustomary / imperial), `currency`, `abvPrecisionPermille`
(5 = 0.5 % steps, 1 = 0.1 % steps), `alcoholUnit`
(grams / standardDrinks; default standardDrinks), the drink list settings below, and
`modifiedDate` (LWW clock, plan-0023). Date of birth was removed on 2026-11-27 (quick 261127-l7y;
`SchemaV5`, the lightweight `v4ToV5` stage drops the stored value): no calculation
used it. Legacy version-2 backups that still carry the key import unchanged (the
key is ignored).

Drink list settings (plan 0057, `SchemaV7`), changed in Settings > Drink List:

| Stored | Meaning | Default |
|--------|---------|---------|
| `hiddenTypesRaw: String` | types that Add Drink does not list, as raw values of `DrinkCategory` joined by commas. Read `hiddenTypes`, write `setHidden`. An unknown value is ignored and kept; `cognac` counts as `brandy`, whose row it shares | empty |
| `templateLayoutRaw: String` | `ownSection` (My Templates after Recent) or `byCategory` (each template after the row of its type). An unknown value works as `ownSection` | `ownSection` |
| `showsRecent: Bool` | the Recent section in Add Drink | `true` |

They change only the list of Add Drink without a search. Every other list of types, and the search, shows all types. Without a profile the defaults apply.

All `UserProfile` / `ConsumptionEvent` / `DrinkTemplate` attributes carry an
**inline default** (CloudKit materializes records without running `init`).

Guideline thresholds are **not** stored in SwiftData — they are computed
on the fly by `GuidelineChoice.limits(for: BiologicalSex)` in
`Domain/GuidelineChoice+Limits.swift`.

## Drink categories

`DrinkCategory` is a `String`-backed `Codable` enum stored on
`ConsumptionEvent`. Adding new cases is always backward-compatible
(existing records decode the stored raw string; unknown cases would
fall back — add a `custom` fallback if decoding unknown raw values
becomes a concern).

Current cases: `beer`, `wine`, `champagne`, `cider`, `alcopop`,
`spirits`, `brandy`, `cognac`, `vodka`, `whiskey`, `tequila`, `shot`,
`liqueur`, `cocktail`, `fortifiedWine`, `hotDrink`, `custom`.

The Add Drink type list shows one "Brandy & Cognac" row (the `.brandy` preset). `.cognac`
stays a case and keeps its preset so existing events still resolve; in Edit's type list a
Cognac event shows the Brandy & Cognac row as current and tapping it keeps `.cognac`
(plan 0047, D0047-2). Display names of logged drinks come from the serving or custom name,
not the preset name.

## Risk level

`RiskLevel` (`Domain/RiskLevel.swift`) is the single source of truth for
categorising any percentage-of-limit value. Use `RiskLevel.from(pct:)` (or
`RiskLevel.isOverLimit(pct:)` for a yes/no "over the limit" decision) everywhere
— never write inline threshold comparisons.

| Case | Condition | `tone` (asset colour) | `statusSymbol` |
|------|-----------|-----------------------|----------------|
| `.safe` | pct < 0.5 | `RiskLow` | `checkmark.circle.fill` |
| `.caution` | 0.5 ≤ pct ≤ 1.0 + tolerance (1.0005) | `RiskModerate` | `exclamationmark.circle.fill` |
| `.exceeded` | pct > 1.0 + tolerance (1.0005) | `RiskHigh` | `exclamationmark.triangle.fill` |

The boundary rule: **100% is `.caution`, not `.exceeded`** — the user is at the
limit, not over it — and so is anything up to 0.05% above it (the limit tolerance
below); the shown percent is rounded and guarded so it never contradicts the tier (see
"Displayed percent of limit"; the 50% boundary has no such guard). Presentation extensions live in `DesignSystem/`:
`RiskLevel+Tone.swift` holds `tone`, the one risk colour for every risk mark and risk
text (arcs, gauges, chart bars, status text; plan 0042, D0042-1), and
`RiskLevel+Status.swift` holds `statusTitle` and `statusSymbol` (plan 0046). Risk is
never colour alone: the status title, symbol and percent carry it too.

### Limit tolerance (owner decision 2026-12-05)

`RiskLevel.limitTolerance = 0.0005` is a **relative** tolerance on the **upper**
threshold only: `RiskLevel.isOverLimit(pct:)` is true when `pct > 1.0 + 0.0005`. The
0.5 safe/caution threshold has no tolerance. In grams the tolerance is limit × 0.0005:
0.007 g at the US female daily 14 g, 0.014 g at 28 g, 0.05 g at a 100 g weekly limit,
0.098 g at the US male weekly 196 g.

Why: US and CA standard drinks run at density 0.789, so one nominal drink is not
exactly its limit — US 355 ml × 5% = 14.00475 g = 100.034% of 14 g; CA 341 ml × 5% =
13.45245 g = 100.018% of 13.45 g. Without a tolerance, one US drink at a one-drink limit
read "over the limit". The tolerance changes **classification only**; displayed grams and
percent figures are never adjusted.

One shared rule, three consumers: `RiskLevel.from(pct:)` (and everything classified through
it), the `LimitGaugeRow` "over the limit" line, and the `LogFeedback` warning haptic.

Accepted compromises (a real extra millilitre on a large weekly total hides inside the
tolerance and reads as at the limit): WHO male weekly 5 beers plus 1 ml (100.04%) and CA
male weekly 15 beers plus 1 ml (100.038%). Known exception: CA 2 × 43 ml spirit at 40%
is 100.898% and reads exceeded; the owner keeps the official 43 ml serving — documented,
not fixed. The hand-verified 34-case table is executable in
`drinkpulseTests/Domain/RiskLevelLimitToleranceTests.swift`.

## Alcohol-free and heavy days (domain rule, plan 0050)

`AlcoholFreeDayRule` (`Domain/AlcoholFreeDayRule.swift`) is the single rule behind every
alcohol-free and heavy-day number: Insights "Alcohol-Free Days", "Longest Alcohol-Free
Streak" and "Heavy Days"; Today "Alcohol-Free Streak" and "Alcohol-Free This Month". No
screen keeps its own copy. Owner decisions 2026-11-26 (spec
`docs/superpowers/specs/2026-11-26-alcohol-free-day-rule-design.md`).

A day is a calendar day, and a drink counts on its own day ("The day of a drink" above); there is no
session-across-midnight handling. Day lists come from `Calendar.days(in:)` (`Domain/Calendar+Days.swift`), which
returns one start of day per calendar day, both ends inclusive. Where DST skips midnight
(for example America/Santiago on 2026-09-06) that day starts at 01:00, and that first moment
is the element, never a later time. Each day has one `AlcoholFreeDayStatus`:

| Day | Status |
|-----|--------|
| No events at all | `.notCounted` (every day) |
| Before the calendar day of the first logged event (any kind, 0 % ABV included) | `.notCounted` |
| Future day, also with a drink dated tomorrow | `.notCounted` |
| Today with 0 g | `.notCounted` (counts once it is over) |
| Today with > 0 g | `.drinking` |
| Finished day (start day … yesterday) with 0 g | `.alcoholFree` |
| Finished day with > 0 g | `.drinking` |

- **Alcohol-Free Days (x/y)**: y = counted days in the period, x = alcohol-free ones. A
  period with no counted day shows "–" for both alcohol-free values, no percent.
- **Longest Alcohol-Free Streak**: longest run of `.alcoholFree` days in the period; a
  `.notCounted` or `.drinking` day ends the run.
- **Today Alcohol-Free Streak**: 0 when today has alcohol; otherwise alcohol-free days in a
  row walking back from yesterday, ending at the first other day. The first log day bounds
  it (no fixed cap).
  At 0 the tile says why: "Start one tomorrow" once today has alcohol, otherwise "Today counts
  once it's over", because today can still become the first day.
- **Alcohol-Free This Month**: `.alcoholFree` days of the current calendar month.
- **Heavy day**: **≥ 60 g** of pure alcohol in the day — WHO "heavy episodic drinking"
  (60 g or more on at least one occasion). One threshold for everyone, not per guideline or
  sex (`AlcoholFreeDayRule.heavyDayThresholdGrams`). Today counts as heavy as soon as it
  reaches 60 g.

Grams are display-unit grams, the same convention as the guideline-limit comparison (see
"Resolving limits for a profile"): 0.789 g/ml in grams mode and for US/CA standard drinks,
0.8 g/ml for WHO/DE/AU/UK/custom standard drinks. So 1500 ml × 5 % is 59.175 g (not heavy)
in grams mode and 60.0 g (heavy) in UK-units mode.

## Guideline thresholds (reference values)

Thresholds are sex-differentiated where the guideline specifies it.
Source of truth: `GuidelineChoice.limits(for:)` in `GuidelineChoice+Limits.swift`.

| Guideline | Sex | Daily (g) | Weekly (g) | Std drink (g) | Weekly basis |
|-----------|-----|-----------|------------|---------------|--------------|
| WHO       | male | 20       | 100        | 10            | daily × 5 (2 free days) |
| WHO       | female | 10     | 50         | 10            | daily × 5 (2 free days) |
| DE (DHS)  | male | 24       | 120        | 10            | daily × 5 (2 free days) |
| DE (DHS)  | female | 12     | 60         | 10            | daily × 5 (2 free days) |
| UK (NHS)  | both | 0 *     | 112        | 8.0           | independent published value |
| US (NIAAA)| male | 28      | 196        | 14            | daily × 7 (no free days) |
| US (NIAAA)| female | 14    | 98         | 14            | daily × 7 (no free days) |
| AU (NHMRC 2020) | both | 40 | 100       | 10            | independent published value |
| CA (Health Canada) | male | 40.35 | 201.75 | 13.45      | 3/15 std drinks, daily × 5 |
| CA (Health Canada) | female | 26.9 | 134.5 | 13.45     | 2/10 std drinks, daily × 5 |

\* UK states no safe daily limit; weekly is the primary metric.
UK weekly = 14 units × 8.0 g (10 ml ethanol × 0.8 display density) = 112 g
(plan-0025 / ADR-0005).

AU: NHMRC 2020 "≤4 standard drinks on any day, ≤10/week". 1 AU std drink = 10 g.
Daily and weekly are independent published caps (4 × 10 ≠ 10 × anything; weekly is
not derivable from daily × n — this is why all guidelines store daily+weekly as
independent constants rather than using a formula).

CA: Health Canada LRDG-2011 (page updated 2025-03-25; still LRDG-2011, not the
stricter CCSA-2023 guidance). 1 CA std drink = 13.45 g nominal (341 ml × 5% × 0.789 = 13.45245 g).
Men 3/day × 13.45 = 40.35 g/day; 15/week × 13.45 = 201.75 g/week.
Women 2/day × 13.45 = 26.9 g/day; 10/week × 13.45 = 134.5 g/week.

### Resolving limits for a profile

`limits(for:)` returns the raw guideline thresholds and uses **sentinel zeros**:
`.custom` returns `(0, 0)` (it has no built-in thresholds) and UK returns
`(0, weekly)` (no daily limit). Call sites must never consume these directly.
Instead use the three resolvers, which centralise the fallbacks:

- `GuidelineChoice.effectiveLimits(weeklyGoalGrams:for:)` — for `.custom`,
  derives limits from the user's weekly goal (clamped to ≥1 g so it can't
  produce a zero denominator); otherwise returns the raw thresholds.
- `GuidelineLimits.effectiveDailyGrams` — the daily figure to compare a single
  day against: `dailyGrams` when set, else `weeklyGrams / 7` (UK fallback only —
  AU and CA supply a real daily limit and bypass this fallback).

- `GuidelineLimits.periodLimitGrams(days:)` — the limit for a whole period, used by the Insights
  Guideline Comparison (WHO, UK, DE, US, AU, CA): `weeklyGrams / 7 × days` (owner decision
  2026-12-18, plan 0053). It is not the daily limit times the days: seven AU daily limits are
  280 g, but the AU weekly limit is 100 g. Example: 100 g in a week is 100 % of the WHO limit.

Dashboard, Insights, and the History calendar all go through these, so the
custom-guideline and UK-no-daily handling lives in exactly one place.

Density used to convert volume → mass depends on the display mode and guideline
(`.grams` → 0.789 always; `.standardDrinks` → 0.789 for US/CA, 0.8 for
WHO/DE/AU/UK/custom); physical mass (calories, future BAC) always uses **0.789 g/ml**
(scientific ethanol density at 20 °C). See the Calculations section and ADR-0006.

### Without a profile

A profile may be absent while drinks exist, for example after a store recovery. After Delete Drinks and Profile there is none
either (Delete Drinks Only keeps it), until the user finishes the setup that follows. This is a complete state, not
loading and not an error (15 D-15 to D-18, REC-12 and REC-13):

- Amounts are grams of pure alcohol at density 0.789 with one decimal. Every other unit depends on a guideline the
  user has not chosen. Example: 500 ml × 5 % = 19.725 g, shown as 19.7 g. Calories do not change: they always use 0.789.
- There is no limit, no percentage and no risk level. An absent limit is `nil`, never 0 and never a default guideline.
- A default profile is never created. Sex and guideline decide health limits, so only the user can choose them.
- Drinks can still be logged, edited and exported. Today and Insights show a prompt where the comparison would be,
  and Settings shows the same prompt in place of the profile rows.

The rule lives in one place, `AlcoholDisplay` (`Domain/AlcoholDisplay.swift`).

## Your Drinks statistics (domain rule, plan 0053)

Types in `Domain/DrinkStatistics/`. Nothing is stored; every figure is computed from the logged drinks of the Insights
period. The window runs from the day of the first log of any kind to the last shown day ("The day of a drink"): a drink dated
tomorrow counts, a wrong date further ahead does not. Drinks without alcohol
(0 %) count only in Alcohol-Free Drinks (plan 0054), never in another figure. Amounts use the display density; calories (the walk) always use 0.789.

| Figure | Rule | Hidden |
|--------|------|--------|
| Most Logged | Same category, name (ignoring case and outer spaces) and strength are one row; the name of the own category ("beer" on a beer) counts as no name, whatever the volume. Counts portions; ties: latest log. The card adds the strength to names that repeat on it | never |
| By Type | Beer (with cider), wine, mixed, spirits. Whole percentages by largest remainder, always 100 in total | never |
| Types by Month | Year: the twelve months. All Time: the real months until every calendar month has one full month, then the average per calendar month over full months | Week, Month; fewer than 2 months; no drink in a full month when averaged |
| Typical Day | Mean drinks and grams per day with alcohol | Week |
| Typical Break | Median of the breaks between days with alcohol, half up; alcohol every day = 0 days | Week; 1 day with alcohol |
| One or Several | Days with 1, 2, 3 and 4 or more drinks | Week |
| Weekend or Week | Share of grams on Friday to Sunday; the line is the share of those days in the window | Week; window without both kinds of day |
| What Changed | Grams minus the whole previous period, in total and per type; within 1 % = "About the same" (the same band as the Insights trend) | All Time; 0 g on both sides |
| Alcohol-Free Time | `AlcoholFreeDayRule`; Year and All Time also as months of 30.4375 days | no counted day |
| Alcohol-Free Drinks | 0 % drinks only: portions, different days (a day with alcohol too still counts), and the first one by the Most Logged rule | no 0 % drink |
| Lightest and Heaviest Month | Grams of finished months that started on or after the first log; ties: the newer one | Week, Month; fewer than 2 months; all equal |
| A Long Walk | kcal / (3.8 MET × 70 kg); 5 minutes, half hours or hours; an estimate, so the weight is named | 0 g |
| In Your Glass | Volume × quantity; pure alcohol = volume × quantity × ABV | never |

Source of the 3.8 MET: 2024 Adult Compendium of Physical Activities, code 17190. Example: 1289.6 kcal / 266 = 4.85 h,
shown as "About 5 h". Worked examples for every figure are in the plan.

## Drinks by Day widget (domain rule, plan 0059)

The widget counts the logged drinks itself, by the rules of Your Drinks (`DrinksByDayTally`, `DrinksByDayChoice` in `Domain/Widget/`). Nothing is stored.

- **Drinks** are portions (`countedQuantity`), not logs. A drink with 0 % or without a volume does not count.
- **Days** are the days with at least one of these drinks. Each drink counts on its own day ("The day of a drink").
- **Type:** Beer (with cider), Wine, Spirits or Mixed, as in By Type.
- **Weekends** are Friday to Sunday, as in Weekend or Week; the other choice is Monday to Thursday.
- **Period:** whole days in the calendar of the iPhone. Last 30 and Last 90 Days are today and the 29 or 89 days before it. This Month and This Year start on their first day.
- **The end** is the last shown day: a drink dated tomorrow counts, a wrong date further ahead does not. It never lies after the month or the year. Last 30 and Last 90 Days keep their first day then.

## Backup / restore format

The JSON backup is a versioned `ExportBundle`. The current version is **2**.

```
ExportBundle {
  version: Int          // 1 = events only; 2 = events, templates and profile
  exportedAt: Date      // ISO 8601
  events: [ExportRecord]
  templates: [TemplateRecord]?  // left out when there are none
  profile: ProfileRecord?  // nil in v1; present in v2
}
```

### Version compatibility

| Imported file version | Behaviour |
|-----------------------|-----------|
| 1 | Imports events; no profile update. |
| 2 | Imports events and templates; upserts profile (overwrite-in-place if one exists). |
| ≥ 3 (future) | Throws `ImportError.unsupportedVersion` — user must update app. |

Per-event `quantity` was added in plan-0025 as an **optional** field (the bundle is
still version 2). Files written before it decode `quantity = 1`; older folded
multi-drink rows keep their grams but show as a single large portion until corrected.

The drink list settings of the profile (`hiddenTypes`, `templateLayout`, `showsRecent`) and `price`, `priceCurrency` and `notes` of a template (plan 0057) are **optional** in
version 2 too. A missing profile field leaves the current setting; a template without a price or notes has none. `isFavorite` and `colorHex` of older
files are ignored. A build from before `SchemaV7` cannot import a new file that holds templates, because it requires `colorHex`.

Per-event `timeZone` (plan 0055) is the zone of the drink, also **optional** in version 2; older builds ignore it.

| Import | Zone that is stored |
|--------|---------------------|
| New drink, record with a zone | the one of the record; an unknown identifier is kept and read as the phone's zone |
| New drink, record without one (old backup) | the zone of the phone |
| Newer record without one, drink already in the app | unchanged, so an old backup cannot move a drink to another day |
| DrinkControl CSV | the zone of the phone, which also reads the times of the file |

### Import limits

Both importers (DrinkPulse JSON and DrinkControl CSV) check values against `ImportValidation` before storing them.
The limits are far wider than what the forms offer; they keep out what would crash or distort the app.
Edit Drink adds a stored volume, strength or count that its wheels do not have (the count wheel offers 1 to 20) as an extra option, so it is shown and kept as it is.

| Value | Accepted | Otherwise |
|-------|----------|-----------|
| Drink date | from 1900 to one day after now | the drink is not stored and counts as failed |
| Drink volume | above 0, at most 100 000 ml | the drink is not stored and counts as failed |
| Drink strength (fraction) | 0...1 | the drink is not stored and counts as failed |
| Drink quantity | 1...1000 | the drink is not stored and counts as failed |
| Drink price | 0 to 1 000 000 000 (`PriceLimits`) | the drink is stored without price and currency; a newer record keeps the stored ones |
| Template type, volume and strength | a known type; volume and strength as for a drink | the template is not stored and counts as failed, apart from drinks |
| Template price | as for a drink | the template is stored without price and currency; a newer record keeps the stored ones |
| Body weight / weekly goal | 0...1000 kg / 0...10 000 g | the profile keeps its current value |
| ABV precision | 1 or 5 permille | the profile keeps its current value |

A value stored by an import before these limits existed (2026-12-22) stays in the store, and the app must open with it:
- Grams that are not finite count as 0 (`ConsumptionEvent.alcoholGrams(density:)`).
- Amounts become whole numbers through `Int(saturating:)`: not finite is 0, too large is the largest `Int`.
- A backup leaves out a drink or template whose volume or strength is not finite, because JSON cannot hold it, and the success alert says how
  many (`BackupExport.leftOutCount`). A price that is not finite is left out alone.
- An ABV precision other than 1 or 5 permille works as 5 (`UserProfile.abvStepPermille`), also in Settings and in a backup.
- Totals count at most 1000 portions per log (`ConsumptionEvent.countedQuantity`).
- Edit shows an unusable price as an empty field and Save removes it; Log Again does not copy it. Until then it still counts
  in the spend total.

### Profile upsert rule

Single-user app: there is always at most one `UserProfile`. On import:
- If a profile exists → overwrite all fields from `ProfileRecord` (silent, restore intent), except
  values outside the import limits above and drink list settings that the file does not have.
- If no profile exists → insert a new one from the record.

### Restore rule (recovered data)

A restore brings back a copy of the user's own data that an older version of the app set aside
([ADR-0018](decisions/0018-restore-policy-and-missing-profile.md)). It is not an import:

| | JSON import | Restore |
|---|---|---|
| Record with a `uuid` that is in the app | the newer `modifiedDate` wins | the record in the app stays, also when the copy is newer |
| Record that is not in the app | added | added |
| Profile | overwrites the one in the app | added only when the app has none |

- A drink or template with a stored `uuid` is matched by the `uuid` only.
- A store of the first schema has no `uuid`s, so its rows get one that is derived from their content.
  Only for these rows a restore also compares the content. Drinks: date within one second, same volume
  and quantity, strength within 0.001; one drink in the app matches at most one row. Templates: same
  name, category, volume and strength.
- The import limits above apply. A drink outside of them is not restored and is counted ("Can't Be
  Restored"); an unusable price is dropped and the drink is restored.
- New + already in the app + can't be restored = all drinks of the copy, in the preview and in the
  summary. The summary shows the numbers of the saved restore. Templates that can't be restored have their own line, shown only above zero.
- A drink the user deleted earlier is not in the app, so it counts as new.
- A restored drink has no link to a template and no Apple Health sample.
- A restored drink keeps the zone of the copy; a record without one gets the zone of the phone. A copy with an older store is
  migrated for reading, so its drinks have `Europe/Berlin`. The zone is no part of the identity of a drink (ADR-0018, ADR-0022).
- A second restore of the same copy adds nothing, with one exception. In a copy of the first schema a
  drink or template that matched only by its content has another `uuid` than the one in the app. When
  the user then changes the compared values in the app, it no longer matches and counts as new in
  the next restore (accepted by the owner, 2026-12-23). What a restore added itself is matched by its
  `uuid`, also after a change.
- A copy can also be saved as a backup file (`drinkpulse-recovered-yyyy-MM-dd_HH-mm-ss.json`) with the format
  of the normal backup. A drink or template with an amount that JSON cannot hold is left out and
  counted.

### Fresh export

The export reads the store at the moment the user asks for it, so the file always holds the current drinks, templates and profile.
